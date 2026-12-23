import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../models/declic_report.dart';
import '../models/report_attachment.dart';

class PrototypeEnvelopeCipher {
  static const prototypeScheme = 'prototype-base64-opaque-envelope';
  static const _demoCorrelationKey = 'declic-demo-school-correlation-key';

  SealedEnvelope sealReport({
    required String narrative,
    required String targetAlias,
    required String recipient,
    required EngagementMode mode,
    required ReportUrgency urgency,
    required DateTime createdAt,
    List<ReportAttachment> attachments = const [],
  }) {
    final canonicalPayload = jsonEncode({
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

    return SealedEnvelope(
      scheme: prototypeScheme,
      sealedPayload: base64Encode(utf8.encode(canonicalPayload)),
      contentCommitment: sha256
          .convert(utf8.encode(canonicalPayload))
          .toString(),
      correlationFingerprint: correlationFingerprintFor(targetAlias),
    );
  }

  String correlationFingerprintFor(String targetAlias) {
    final normalized = targetAlias.trim().toLowerCase().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );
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
