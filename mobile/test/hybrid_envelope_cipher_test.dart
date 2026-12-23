import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:declic_mobile/core/models/declic_report.dart';
import 'package:declic_mobile/core/models/report_attachment.dart';
import 'package:declic_mobile/core/security/hybrid_envelope_cipher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'hybrid envelope can be decrypted by the recipient private key',
    () async {
      final x25519 = X25519();
      final recipientKeyPair = await x25519.newKeyPair();
      final recipientPublicKey = await recipientKeyPair.extractPublicKey();
      final cipher = HybridEnvelopeCipher();

      final encrypted = await cipher.encryptReport(
        narrative: 'Un incident répété après les cours.',
        targetAlias: 'élève x',
        recipient: 'ONG partenaire',
        mode: EngagementMode.report,
        urgency: ReportUrgency.standard,
        createdAt: DateTime.utc(2026),
        attachments: [
          ReportAttachment(
            id: 'attachment-1',
            type: AttachmentMediaType.image,
            path: '/private/image.jpg',
            fileName: 'image.jpg',
            sizeBytes: 1200,
            sha256: 'a' * 64,
            createdAt: DateTime.utc(2026),
          ),
        ],
        recipients: [
          EncryptionRecipientPublicKey(
            recipientKeyId: 'recipient-key-1',
            publicKeyBase64: base64Encode(recipientPublicKey.bytes),
            algorithm: 'X25519',
          ),
        ],
      );

      final envelope = _decodeJsonDocument(encrypted.encryptedPayload);
      expect(envelope['scheme'], HybridEnvelopeCipher.scheme);
      expect(encrypted.contentCommitment, hasLength(64));
      expect(jsonEncode(envelope), isNot(contains('Un incident répété')));

      final plaintext = await _decryptForRecipient(
        encrypted: encrypted,
        recipientKeyPair: recipientKeyPair,
      );

      expect(plaintext, contains('Un incident répété après les cours.'));
      expect(plaintext, contains('élève x'));
      expect(plaintext, contains('image.jpg'));
      expect(plaintext, isNot(contains('/private/image.jpg')));
    },
  );

  test('another private key cannot unwrap the content key', () async {
    final x25519 = X25519();
    final recipientKeyPair = await x25519.newKeyPair();
    final recipientPublicKey = await recipientKeyPair.extractPublicKey();
    final wrongKeyPair = await x25519.newKeyPair();
    final cipher = HybridEnvelopeCipher();

    final encrypted = await cipher.encryptReport(
      narrative: 'Témoignage suffisamment long pour le prototype.',
      targetAlias: 'élève x',
      recipient: 'Référent scolaire',
      mode: EngagementMode.report,
      urgency: ReportUrgency.serious,
      createdAt: DateTime.utc(2026),
      recipients: [
        EncryptionRecipientPublicKey(
          recipientKeyId: 'recipient-key-1',
          publicKeyBase64: base64Encode(recipientPublicKey.bytes),
          algorithm: 'X25519',
        ),
      ],
    );

    await expectLater(
      _decryptForRecipient(
        encrypted: encrypted,
        recipientKeyPair: wrongKeyPair,
      ),
      throwsA(isA<SecretBoxAuthenticationError>()),
    );
  });
}

Future<String> _decryptForRecipient({
  required HybridEncryptedReport encrypted,
  required KeyPair recipientKeyPair,
}) async {
  final x25519 = X25519();
  final aes = AesGcm.with256bits();
  final hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
  final wrappedKey = encrypted.wrappedKeys.single;
  final wrappedDocument = _decodeJsonDocument(wrappedKey.wrappedKey);
  final ephemeralPublicBytes = base64Decode(
    wrappedDocument['ephemeral_public_key'] as String,
  );
  final sharedSecret = await x25519.sharedSecretKey(
    keyPair: recipientKeyPair,
    remotePublicKey: SimplePublicKey(
      ephemeralPublicBytes,
      type: KeyPairType.x25519,
    ),
  );
  final wrappingKey = await hkdf.deriveKey(
    secretKey: sharedSecret,
    nonce: ephemeralPublicBytes,
    info: utf8.encode('declic-key-wrap-v1|${wrappedKey.recipientKeyId}'),
  );
  final wrappingBox = SecretBox(
    base64Decode(wrappedDocument['ciphertext'] as String),
    nonce: base64Decode(wrappedDocument['nonce'] as String),
    mac: Mac(base64Decode(wrappedDocument['tag'] as String)),
  );
  final contentKeyBytes = await aes.decrypt(
    wrappingBox,
    secretKey: wrappingKey,
    aad: utf8.encode('declic-report-key-wrap-v1'),
  );
  final envelope = _decodeJsonDocument(encrypted.encryptedPayload);
  final contentBox = SecretBox(
    base64Decode(envelope['ciphertext'] as String),
    nonce: base64Decode(envelope['nonce'] as String),
    mac: Mac(base64Decode(envelope['tag'] as String)),
  );
  final plaintextBytes = await aes.decrypt(
    contentBox,
    secretKey: SecretKey(contentKeyBytes),
    aad: utf8.encode('declic-report-content-v1'),
  );

  return utf8.decode(plaintextBytes);
}

Map<String, dynamic> _decodeJsonDocument(String encodedDocument) {
  return jsonDecode(utf8.decode(base64Decode(encodedDocument)))
      as Map<String, dynamic>;
}
