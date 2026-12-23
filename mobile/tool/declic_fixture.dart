import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:declic_mobile/core/models/declic_report.dart';
import 'package:declic_mobile/core/security/hybrid_envelope_cipher.dart';

/// Génère une enveloppe réelle avec le code de production mobile, pour
/// valider que le déchiffrement JavaScript du dashboard la lit correctement.
Future<void> main() async {
  final keyPair = await X25519().newKeyPair();
  final publicKey = await keyPair.extractPublicKey();
  final simpleKeyPair = await keyPair.extract();
  final privateKeyBytes = simpleKeyPair.bytes;

  const recipientKeyId = '44444444-4444-4444-8444-444444444444';
  final cipher = HybridEnvelopeCipher();
  final encrypted = await cipher.encryptReport(
    narrative: 'Mon professeur me fait du chantage pour mon examen.',
    targetAlias: 'professeur x',
    recipient: 'Référent scolaire',
    mode: EngagementMode.report,
    urgency: ReportUrgency.serious,
    createdAt: DateTime.utc(2026, 12, 23, 15, 42),
    recipients: [
      EncryptionRecipientPublicKey(
        recipientKeyId: recipientKeyId,
        publicKeyBase64: base64Encode(publicKey.bytes),
        algorithm: 'X25519',
      ),
    ],
  );

  final fixture = {
    'recipient_key_id': recipientKeyId,
    'recipient_private_key': base64Encode(privateKeyBytes),
    'recipient_public_key': base64Encode(publicKey.bytes),
    'encrypted_payload': encrypted.encryptedPayload,
    'content_commitment': encrypted.contentCommitment,
    'wrapped_keys': encrypted.wrappedKeys
        .map(
          (key) => {
            'recipient_key_id': key.recipientKeyId,
            'wrapped_key': key.wrappedKey,
            'algorithm': key.algorithm,
          },
        )
        .toList(),
    'expected_narrative': 'Mon professeur me fait du chantage pour mon examen.',
  };

  File('/tmp/declic-fixture.json').writeAsStringSync(jsonEncode(fixture));
  stdout.writeln('fixture written');
}
