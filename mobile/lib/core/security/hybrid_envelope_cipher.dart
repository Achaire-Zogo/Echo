import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';

import '../models/declic_report.dart';
import '../models/report_attachment.dart';

class EncryptionRecipientPublicKey {
  const EncryptionRecipientPublicKey({
    required this.recipientKeyId,
    required this.publicKeyBase64,
    required this.algorithm,
  });

  final String recipientKeyId;
  final String publicKeyBase64;
  final String algorithm;
}

class HybridWrappedKey {
  const HybridWrappedKey({
    required this.recipientKeyId,
    required this.wrappedKey,
    required this.algorithm,
  });

  final String recipientKeyId;
  final String wrappedKey;
  final String algorithm;
}

class HybridEncryptedReport {
  const HybridEncryptedReport({
    required this.encryptedPayload,
    required this.payloadNonce,
    required this.wrappedKeys,
    required this.contentCommitment,
  });

  final String encryptedPayload;
  final String payloadNonce;
  final List<HybridWrappedKey> wrappedKeys;
  final String contentCommitment;
}

class HybridEnvelopeCipher {
  static const contentAlgorithm = 'AES-256-GCM';
  static const wrappingAlgorithm = 'X25519-HKDF-SHA256-AES256GCM';
  static const scheme = 'declic-hybrid-envelope-v1';
  static final _contentAad = utf8.encode('declic-report-content-v1');
  static final _wrappingAad = utf8.encode('declic-report-key-wrap-v1');

  final _aes = AesGcm.with256bits();
  final _x25519 = X25519();
  final _hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);

  Future<HybridEncryptedReport> encryptReport({
    required String narrative,
    required String targetAlias,
    required String recipient,
    required EngagementMode mode,
    required ReportUrgency urgency,
    required DateTime createdAt,
    required List<EncryptionRecipientPublicKey> recipients,
    List<ReportAttachment> attachments = const [],
  }) {
    if (recipients.isEmpty) {
      throw ArgumentError.value(
        recipients,
        'recipients',
        'Au moins une clé publique de référent est nécessaire.',
      );
    }

    final canonicalPayload = canonicalReportPayload(
      narrative: narrative,
      targetAlias: targetAlias,
      recipient: recipient,
      mode: mode,
      urgency: urgency,
      createdAt: createdAt,
      attachments: attachments,
    );

    return _encryptCanonicalPayload(
      canonicalPayload: canonicalPayload,
      recipients: recipients,
    );
  }

  Future<HybridEncryptedReport> _encryptCanonicalPayload({
    required String canonicalPayload,
    required List<EncryptionRecipientPublicKey> recipients,
  }) async {
    final contentKey = await _aes.newSecretKey();
    final contentKeyBytes = await contentKey.extractBytes();
    final contentNonce = _aes.newNonce();
    final contentBox = await _aes.encrypt(
      utf8.encode(canonicalPayload),
      secretKey: contentKey,
      nonce: contentNonce,
      aad: _contentAad,
    );

    final wrappedKeys = <HybridWrappedKey>[];
    for (final recipient in recipients) {
      wrappedKeys.add(await _wrapContentKey(contentKeyBytes, recipient));
    }

    final envelope = jsonEncode({
      'v': 1,
      'scheme': scheme,
      'alg': contentAlgorithm,
      'nonce': base64Encode(contentBox.nonce),
      'ciphertext': base64Encode(contentBox.cipherText),
      'tag': base64Encode(contentBox.mac.bytes),
    });

    return HybridEncryptedReport(
      encryptedPayload: base64Encode(utf8.encode(envelope)),
      payloadNonce: base64Encode(contentBox.nonce),
      wrappedKeys: wrappedKeys,
      contentCommitment: contentCommitmentFor(canonicalPayload),
    );
  }

  Future<HybridWrappedKey> _wrapContentKey(
    List<int> contentKeyBytes,
    EncryptionRecipientPublicKey recipient,
  ) async {
    if (recipient.algorithm.toUpperCase() != 'X25519') {
      throw ArgumentError.value(
        recipient.algorithm,
        'recipient.algorithm',
        'Seules les clés X25519 sont prises en charge.',
      );
    }

    final recipientPublicBytes = base64Decode(recipient.publicKeyBase64);
    if (recipientPublicBytes.length != 32) {
      throw ArgumentError.value(
        recipient.publicKeyBase64,
        'recipient.publicKeyBase64',
        'La clé publique X25519 doit contenir 32 octets.',
      );
    }

    final ephemeralKeyPair = await _x25519.newKeyPair();
    final ephemeralPublicKey = await ephemeralKeyPair.extractPublicKey();
    final sharedSecret = await _x25519.sharedSecretKey(
      keyPair: ephemeralKeyPair,
      remotePublicKey: SimplePublicKey(
        recipientPublicBytes,
        type: KeyPairType.x25519,
      ),
    );
    final wrappingKey = await _hkdf.deriveKey(
      secretKey: sharedSecret,
      nonce: ephemeralPublicKey.bytes,
      info: utf8.encode('declic-key-wrap-v1|${recipient.recipientKeyId}'),
    );
    final wrappingNonce = _aes.newNonce();
    final wrappedKeyBox = await _aes.encrypt(
      contentKeyBytes,
      secretKey: wrappingKey,
      nonce: wrappingNonce,
      aad: _wrappingAad,
    );

    final wrappedKeyDocument = jsonEncode({
      'v': 1,
      'alg': wrappingAlgorithm,
      'ephemeral_public_key': base64Encode(ephemeralPublicKey.bytes),
      'nonce': base64Encode(wrappedKeyBox.nonce),
      'ciphertext': base64Encode(wrappedKeyBox.cipherText),
      'tag': base64Encode(wrappedKeyBox.mac.bytes),
    });

    return HybridWrappedKey(
      recipientKeyId: recipient.recipientKeyId,
      wrappedKey: base64Encode(utf8.encode(wrappedKeyDocument)),
      algorithm: wrappingAlgorithm,
    );
  }

  static String canonicalReportPayload({
    required String narrative,
    required String targetAlias,
    required String recipient,
    required EngagementMode mode,
    required ReportUrgency urgency,
    required DateTime createdAt,
    List<ReportAttachment> attachments = const [],
  }) {
    return jsonEncode({
      'narrative': narrative,
      'target_alias': targetAlias,
      'recipient': recipient,
      'mode': mode.name,
      'urgency': urgency.name,
      'created_at': createdAt.toUtc().toIso8601String(),
      'attachments': attachments
          .map((attachment) => attachment.metadataJson())
          .toList(growable: false),
    });
  }

  static String contentCommitmentFor(String canonicalPayload) {
    return sha256Hex(utf8.encode(canonicalPayload));
  }

  static String sha256Hex(List<int> bytes) {
    return crypto.sha256.convert(bytes).toString();
  }
}
