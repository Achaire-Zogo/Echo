/**
 * Déclic — déchiffrement local d'enveloppes (prototype, non audité).
 *
 * Tout se passe dans le navigateur du référent : la clé privée n'est ni
 * transmise ni stockée. L'arithmétique X25519 utilise BigInt et n'est pas
 * à temps constant : acceptable pour le prototype, à remplacer par une
 * implémentation auditée avant tout pilote réel.
 */
(function (root, factory) {
  if (typeof module !== 'undefined' && module.exports) {
    module.exports = factory();
  } else {
    root.DeclicDecryptor = factory();
  }
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  // ---- X25519 (RFC 7748), vérifié contre les vecteurs officiels ----
  const P = (1n << 255n) - 19n;
  const A24 = 121665n;

  function mod(a) {
    const r = a % P;
    return r < 0n ? r + P : r;
  }
  function modPow(base, exp) {
    let result = 1n;
    let b = mod(base);
    for (let i = 0n; i < 255n; i++) {
      if ((exp >> i) & 1n) result = mod(result * b);
      b = mod(b * b);
    }
    return result;
  }
  function bytesToBigIntLE(bytes) {
    let r = 0n;
    for (let i = bytes.length - 1; i >= 0; i--) {
      r = (r << 8n) | BigInt(bytes[i]);
    }
    return r;
  }
  function bigIntToBytesLE(x, length) {
    const out = new Uint8Array(length || 32);
    for (let i = 0; i < out.length; i++) {
      out[i] = Number((x >> BigInt(8 * i)) & 0xffn);
    }
    return out;
  }
  function x25519(scalarBytes, uBytes) {
    const scalar = Uint8Array.from(scalarBytes);
    scalar[0] &= 248;
    scalar[31] &= 127;
    scalar[31] |= 64;
    const uClamped = Uint8Array.from(uBytes);
    uClamped[31] &= 127;

    const k = bytesToBigIntLE(scalar);
    const x1 = bytesToBigIntLE(uClamped);
    let x2 = 1n, z2 = 0n, x3 = x1, z3 = 1n, swap = 0;

    for (let t = 254; t >= 0; t--) {
      const kt = Number((k >> BigInt(t)) & 1n);
      swap ^= kt;
      if (swap) { const tx = x2; x2 = x3; x3 = tx; const tz = z2; z2 = z3; z3 = tz; }
      swap = kt;
      const A = mod(x2 + z2), AA = mod(A * A), B = mod(x2 - z2), BB = mod(B * B);
      const E = mod(AA - BB), C = mod(x3 + z3), D = mod(x3 - z3);
      const DA = mod(D * A), CB = mod(C * B);
      const dac = mod(DA + CB), das = mod(DA - CB);
      x3 = mod(dac * dac);
      z3 = mod(x1 * mod(das * das));
      x2 = mod(AA * BB);
      z2 = mod(E * mod(AA + mod(A24 * E)));
    }
    if (swap) { const tx = x2; x2 = x3; x3 = tx; const tz = z2; z2 = z3; z3 = tz; }

    return bigIntToBytesLE(mod(x2 * modPow(z2, P - 2n)));
  }

  // ---- Helpers encodage ----
  function b64ToBytes(b64) {
    if (typeof atob === 'function') {
      const bin = atob(b64);
      const out = new Uint8Array(bin.length);
      for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
      return out;
    }
    return Uint8Array.from(Buffer.from(b64, 'base64'));
  }
  function bytesToHex(bytes) {
    return Array.from(bytes).map(function (b) { return b.toString(16).padStart(2, '0'); }).join('');
  }
  function utf8Bytes(text) {
    return new TextEncoder().encode(text);
  }
  function utf8Text(bytes) {
    return new TextDecoder('utf-8').decode(bytes);
  }
  function concatBytes(a, b) {
    const out = new Uint8Array(a.length + b.length);
    out.set(a, 0);
    out.set(b, a.length);
    return out;
  }
  function parseB64Json(b64) {
    return JSON.parse(utf8Text(b64ToBytes(b64)));
  }
  async function sha256Hex(bytes) {
    const digest = await crypto.subtle.digest('SHA-256', bytes);
    return bytesToHex(new Uint8Array(digest));
  }

  // ---- Déchiffrement de l'enveloppe hybride declic-hybrid-envelope-v1 ----
  async function unwrapContentKey(wrapDoc, recipientKeyId, privateKeyBytes) {
    const ephemeralPublic = b64ToBytes(wrapDoc.ephemeral_public_key);
    const sharedSecret = x25519(privateKeyBytes, ephemeralPublic);

    const hkdfKey = await crypto.subtle.importKey('raw', sharedSecret, 'HKDF', false, ['deriveBits']);
    const wrappingKeyBytes = await crypto.subtle.deriveBits(
      {
        name: 'HKDF',
        hash: 'SHA-256',
        salt: ephemeralPublic,
        info: utf8Bytes('declic-key-wrap-v1|' + recipientKeyId),
      },
      hkdfKey,
      256
    );

    const wrappingKey = await crypto.subtle.importKey('raw', wrappingKeyBytes, { name: 'AES-GCM' }, false, ['decrypt']);
    const ciphertextAndTag = concatBytes(b64ToBytes(wrapDoc.ciphertext), b64ToBytes(wrapDoc.tag));

    const contentKeyBytes = await crypto.subtle.decrypt(
      { name: 'AES-GCM', iv: b64ToBytes(wrapDoc.nonce), additionalData: utf8Bytes('declic-report-key-wrap-v1') },
      wrappingKey,
      ciphertextAndTag
    );

    return new Uint8Array(contentKeyBytes);
  }

  async function decryptReport(report, privateKeyBase64) {
    const privateKeyBytes = b64ToBytes(privateKeyBase64.trim());
    if (privateKeyBytes.length !== 32) {
      throw new Error('La clé privée X25519 doit contenir 32 octets en base64.');
    }

    const envelope = parseB64Json(report.encrypted_payload);
    if (envelope.scheme !== 'declic-hybrid-envelope-v1') {
      throw new Error('Schéma d’enveloppe inconnu.');
    }

    let contentKeyBytes = null;
    let lastError = null;
    for (const wrapped of report.wrapped_keys || []) {
      try {
        const wrapDoc = parseB64Json(wrapped.wrapped_key);
        contentKeyBytes = await unwrapContentKey(wrapDoc, wrapped.recipient_key_id, privateKeyBytes);
        break;
      } catch (error) {
        lastError = error;
      }
    }
    if (!contentKeyBytes) {
      throw new Error('Aucune clé enveloppée ne correspond à cette clé privée.' + (lastError ? ' (' + lastError.message + ')' : ''));
    }

    const contentKey = await crypto.subtle.importKey('raw', contentKeyBytes, { name: 'AES-GCM' }, false, ['decrypt']);
    const contentCiphertextAndTag = concatBytes(b64ToBytes(envelope.ciphertext), b64ToBytes(envelope.tag));

    const plainBytes = await crypto.subtle.decrypt(
      { name: 'AES-GCM', iv: b64ToBytes(envelope.nonce), additionalData: utf8Bytes('declic-report-content-v1') },
      contentKey,
      contentCiphertextAndTag
    );

    const canonicalPayload = utf8Text(new Uint8Array(plainBytes));
    const commitment = await sha256Hex(utf8Bytes(canonicalPayload));

    return {
      payload: JSON.parse(canonicalPayload),
      commitmentValid: commitment === report.content_commitment,
    };
  }

  return {
    x25519: x25519,
    decryptReport: decryptReport,
    b64ToBytes: b64ToBytes,
    utf8Bytes: utf8Bytes,
  };
});
