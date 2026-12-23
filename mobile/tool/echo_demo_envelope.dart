import 'dart:convert';
import 'dart:io';

import 'package:echo_mobile/core/models/echo_report.dart';
import 'package:echo_mobile/core/security/hybrid_envelope_cipher.dart';

/// Produit une enveloppe réelle chiffrée pour la clé publique v2 du référent
/// seedé, afin de vérifier le déchiffrement navigateur de bout en bout.
Future<void> main() async {
  const recipientKeyId = '01a2a2db-857d-799d-9222-f2ecba6d834a';
  const recipientPublicKey = 'D/eYyO6GQ609MAazIgY2wfFdopNbXHc2VTWfBUpwukk=';

  final cipher = HybridEnvelopeCipher();
  final encrypted = await cipher.encryptReport(
    narrative:
        'Mon professeur de mathématiques me retient après les cours. Il me dit que si je ne cède pas, je raterai mon examen. Ma mère vend des beignets pour payer mes études, je ne peux pas échouer. Je ne sais plus quoi faire.',
    targetAlias: 'professeur de mathématiques',
    recipient: 'Référent scolaire',
    mode: EngagementMode.report,
    urgency: ReportUrgency.serious,
    createdAt: DateTime.utc(2026, 12, 23, 15, 42),
    recipients: const [
      EncryptionRecipientPublicKey(
        recipientKeyId: recipientKeyId,
        publicKeyBase64: recipientPublicKey,
        algorithm: 'X25519',
      ),
    ],
  );

  File('/tmp/echo-demo-envelope.json').writeAsStringSync(jsonEncode({
    'encrypted_payload': encrypted.encryptedPayload,
    'payload_nonce': encrypted.payloadNonce,
    'wrapped_keys': encrypted.wrappedKeys
        .map((key) => {
              'recipient_key_id': key.recipientKeyId,
              'wrapped_key': key.wrappedKey,
              'algorithm': key.algorithm,
            })
        .toList(),
    'content_commitment': encrypted.contentCommitment,
  }));
  stdout.writeln('demo envelope written');
}
