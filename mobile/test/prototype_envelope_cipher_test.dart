import 'package:declic_mobile/core/models/declic_report.dart';
import 'package:declic_mobile/core/security/prototype_envelope_cipher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('correlation fingerprints are stable after normalization', () {
    final cipher = PrototypeEnvelopeCipher();

    final first = cipher.correlationFingerprintFor('  Élève   X  ');
    final second = cipher.correlationFingerprintFor('élève x');

    expect(first, second);
  });

  test('sealing produces a commitment and opaque prototype envelope', () {
    final cipher = PrototypeEnvelopeCipher();

    final envelope = cipher.sealReport(
      narrative: 'Un incident répété après les cours.',
      targetAlias: 'élève x',
      recipient: 'ONG partenaire',
      mode: EngagementMode.report,
      urgency: ReportUrgency.standard,
      createdAt: DateTime.utc(2026),
    );

    expect(envelope.contentCommitment, hasLength(64));
    expect(envelope.correlationFingerprint, hasLength(64));
    expect(envelope.sealedPayload, isNot(contains('Un incident répété')));
  });
}
