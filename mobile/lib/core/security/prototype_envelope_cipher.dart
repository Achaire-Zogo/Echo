import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../models/echo_report.dart';

/// Cryptographic boundary used only by the first prototype.
///
/// It creates commitments and opaque envelopes for the application flow. The
/// payload encoding is intentionally labeled as a prototype and must be
/// replaced by audited libsodium-based envelope encryption before a pilot.
class PrototypeEnvelopeCipher {
  static const prototypeScheme = 'prototype-base64-opaque-envelope';
  static const _demoCorrelationKey = 'echo-demo-school-correlation-key';

  SealedEnvelope sealReport({
    required String narrative,
    required String targetAlias,
    required String recipient,
    required EngagementMode mode,
    required ReportUrgency urgency,
    required DateTime createdAt,
  }) {
    final canonicalPayload = jsonEncode({
      'narrative': narrative,
      'recipient': recipient,
      'mode': mode.name,
      'urgency': urgency.name,
      'created_at': createdAt.toUtc().toIso8601String(),
    });

    return SealedEnvelope(
      scheme: prototypeScheme,
      sealedPayload: base64Encode(utf8.encode(canonicalPayload)),
      contentCommitment: sha256.convert(utf8.encode(canonicalPayload)).toString(),
      correlationFingerprint: correlationFingerprintFor(targetAlias),
    );
  }

  String correlationFingerprintFor(String targetAlias) {
    final normalized = targetAlias
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ');
    final hmac = Hmac(sha256, utf8.encode(_demoCorrelationKey));
    return hmac.convert(utf8.encode(normalized)).toString();
  }
}

class SealedEnvelope {
  const SealedEnvelope({
    required this.scheme,
    required this.sealedPayload,
    required this.contentCommitment,
    required this.correlationFingerprint,
  });

  final String scheme;
  final String sealedPayload;
  final String contentCommitment;
  final String correlationFingerprint;
}
