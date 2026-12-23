import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/declic_report.dart';

enum EvidenceMediaType { audio, video, image, document }

class DeclicApiException implements Exception {
  const DeclicApiException({required this.statusCode, required this.message});

  final int statusCode;
  final String message;

  @override
  String toString() => 'DeclicApiException($statusCode): $message';
}

class AnonymousSessionCredentials {
  const AnonymousSessionCredentials({
    required this.token,
    required this.expiresAt,
  });

  factory AnonymousSessionCredentials.fromJson(Map<String, dynamic> json) {
    return AnonymousSessionCredentials(
      token: json['anonymous_token'] as String,
      expiresAt: DateTime.parse(json['expires_at'] as String),
    );
  }

  final String token;
  final DateTime expiresAt;
}

class ReferentEncryptionKey {
  const ReferentEncryptionKey({
    required this.recipientKeyId,
    required this.recipientType,
    required this.recipientLabel,
    required this.algorithm,
    required this.publicKey,
    required this.keyVersion,
    this.validFrom,
    this.validUntil,
  });

  factory ReferentEncryptionKey.fromJson(Map<String, dynamic> json) {
    return ReferentEncryptionKey(
      recipientKeyId: json['recipient_key_id'] as String,
      recipientType: json['recipient_type'] as String,
      recipientLabel: json['recipient_label'] as String,
      algorithm: json['algorithm'] as String,
      publicKey: json['public_key'] as String,
      keyVersion: json['key_version'] as int,
      validFrom: _optionalDateTime(json['valid_from']),
      validUntil: _optionalDateTime(json['valid_until']),
    );
  }

  final String recipientKeyId;
  final String recipientType;
  final String recipientLabel;
  final String algorithm;
  final String publicKey;
  final int keyVersion;
  final DateTime? validFrom;
  final DateTime? validUntil;
}

class WrappedRecipientKey {
  const WrappedRecipientKey({
    required this.recipientKeyId,
    required this.wrappedKey,
    required this.algorithm,
  });

  final String recipientKeyId;
  final String wrappedKey;
  final String algorithm;

  Map<String, String> toJson() {
    return {
      'recipient_key_id': recipientKeyId,
      'wrapped_key': wrappedKey,
      'algorithm': algorithm,
    };
  }
}

class EncryptedReportReceipt {
  const EncryptedReportReceipt({
    required this.id,
    required this.clientReportId,
    required this.status,
    required this.urgencyLevel,
    required this.contentCommitment,
    this.receivedAt,
    this.thresholdReachedAt,
  });

  factory EncryptedReportReceipt.fromJson(Map<String, dynamic> json) {
    return EncryptedReportReceipt(
      id: json['id'] as String,
      clientReportId: json['client_report_id'] as String,
      status: json['status'] as String,
      urgencyLevel: json['urgency_level'] as String,
      contentCommitment: json['content_commitment'] as String,
      receivedAt: _optionalDateTime(json['received_at']),
      thresholdReachedAt: _optionalDateTime(json['threshold_reached_at']),
    );
  }

  final String id;
  final String clientReportId;
  final String status;
  final String urgencyLevel;
  final String contentCommitment;
  final DateTime? receivedAt;
  final DateTime? thresholdReachedAt;
}

class EvidenceReceipt {
  const EvidenceReceipt({
    required this.id,
    required this.clientEvidenceId,
    required this.mediaType,
    required this.evidenceCommitment,
    required this.sizeBytes,
    required this.chunkCount,
    this.createdAt,
  });

  factory EvidenceReceipt.fromJson(Map<String, dynamic> json) {
    return EvidenceReceipt(
      id: json['id'] as String,
      clientEvidenceId: json['client_evidence_id'] as String,
      mediaType: json['media_type'] as String,
      evidenceCommitment: json['evidence_commitment'] as String,
      sizeBytes: json['size_bytes'] as int,
      chunkCount: json['chunk_count'] as int,
      createdAt: _optionalDateTime(json['created_at']),
    );
  }

  final String id;
  final String clientEvidenceId;
  final String mediaType;
  final String evidenceCommitment;
  final int sizeBytes;
  final int chunkCount;
  final DateTime? createdAt;
}

class SchoolSummary {
  const SchoolSummary({
    required this.id,
    required this.code,
    required this.name,
  });

  factory SchoolSummary.fromJson(Map<String, dynamic> json) {
    return SchoolSummary(
      id: json['id'] as String,
      code: json['code'] as String,
      name: json['name'] as String,
    );
  }

  final String id;
  final String code;
  final String name;
}

class DeclicApiClient {
  DeclicApiClient({
    http.Client? httpClient,
    String? baseUrl,
    this.timeout = const Duration(seconds: 10),
  }) : _httpClient = httpClient ?? http.Client(),
       _ownsHttpClient = httpClient == null,
       _baseUrl = baseUrl;

  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final String? _baseUrl;
  final Duration timeout;

  Future<bool> health() async {
    final json = await _sendJson('GET', 'health', expectedStatuses: {200});

    return json['status'] == 'ok';
  }

  Future<List<SchoolSummary>> listSchools() async {
    final json = await _sendJson('GET', 'schools', expectedStatuses: {200});
    final data = json['data'] as List<dynamic>? ?? const [];

    return data
        .cast<Map<String, dynamic>>()
        .map(SchoolSummary.fromJson)
        .toList(growable: false);
  }

  Future<AnonymousSessionCredentials> exchangeEnrollmentCode({
    required String schoolId,
    required String enrollmentCode,
  }) async {
    final json = await _sendJson(
      'POST',
      'enrollment/exchange',
      body: {'school_id': schoolId, 'enrollment_code': enrollmentCode},
      expectedStatuses: {201},
    );

    return AnonymousSessionCredentials.fromJson(json);
  }

  Future<List<ReferentEncryptionKey>> encryptionKeysForSchool(
    String schoolId,
  ) async {
    final json = await _sendJson(
      'GET',
      'schools/$schoolId/encryption-keys',
      expectedStatuses: {200},
    );
    final data = json['data'] as List<dynamic>? ?? const [];

    return data
        .cast<Map<String, dynamic>>()
        .map(ReferentEncryptionKey.fromJson)
        .toList(growable: false);
  }

  Future<void> registerCoverAccess({
    required String schoolId,
    required String installationId,
    required String accessCode,
  }) async {
    await _sendJson(
      'POST',
      'cover-access/register',
      body: {
        'school_id': schoolId,
        'installation_id': installationId,
        'access_code': accessCode,
      },
      expectedStatuses: {201},
    );
  }

  Future<bool> verifyCoverAccess({
    required String schoolId,
    required String installationId,
    required String accessCode,
  }) async {
    final json = await _sendJson(
      'POST',
      'cover-access/verify',
      body: {
        'school_id': schoolId,
        'installation_id': installationId,
        'access_code': accessCode,
      },
      expectedStatuses: {200},
    );

    return _dataObject(json)['verified'] == true;
  }

  Future<bool> updateCoverRecoveryEmail({
    required String schoolId,
    required String installationId,
    required String accessCode,
    String? recoveryEmail,
  }) async {
    final json = await _sendJson(
      'POST',
      'cover-access/recovery-email',
      body: {
        'school_id': schoolId,
        'installation_id': installationId,
        'access_code': accessCode,
        'recovery_email': ?recoveryEmail,
      },
      expectedStatuses: {200},
    );

    return _dataObject(json)['recovery_email_configured'] == true;
  }

  Future<void> requestCoverResetCode({
    required String schoolId,
    required String installationId,
  }) async {
    await _sendJson(
      'POST',
      'cover-access/recovery/request',
      body: {'school_id': schoolId, 'installation_id': installationId},
      expectedStatuses: {202},
    );
  }

  Future<bool> consumeCoverResetCode({
    required String schoolId,
    required String installationId,
    required String resetCode,
    required String newAccessCode,
  }) async {
    final json = await _sendJson(
      'POST',
      'cover-access/recovery/consume',
      body: {
        'school_id': schoolId,
        'installation_id': installationId,
        'reset_code': resetCode,
        'access_code': newAccessCode,
      },
      expectedStatuses: {200},
    );

    return _dataObject(json)['reset'] == true;
  }

  Future<EncryptedReportReceipt> submitEncryptedReport({
    required String anonymousToken,
    required String schoolId,
    required String clientReportId,
    required String encryptedPayload,
    required List<WrappedRecipientKey> wrappedKeys,
    required String correlationFingerprint,
    required String contentCommitment,
    required ReportUrgency urgency,
    required DateTime clientCreatedAt,
    String? payloadNonce,
  }) async {
    final json = await _sendJson(
      'POST',
      'reports',
      bearerToken: anonymousToken,
      body: {
        'school_id': schoolId,
        'client_report_id': clientReportId,
        'encrypted_payload': encryptedPayload,
        'payload_nonce': ?payloadNonce,
        'wrapped_keys': wrappedKeys
            .map((key) => key.toJson())
            .toList(growable: false),
        'correlation_fingerprint': correlationFingerprint,
        'content_commitment': contentCommitment,
        'urgency_level': urgency.name,
        'client_created_at': clientCreatedAt.toUtc().toIso8601String(),
      },
      expectedStatuses: {201, 202},
    );

    return EncryptedReportReceipt.fromJson(_dataObject(json));
  }

  Future<EvidenceReceipt> submitEvidence({
    required String anonymousToken,
    required String reportId,
    required String clientEvidenceId,
    required EvidenceMediaType mediaType,
    required String ciphertextReference,
    required String evidenceCommitment,
    required int sizeBytes,
    required int chunkCount,
    String? encryptedMetadata,
  }) async {
    final json = await _sendJson(
      'POST',
      'reports/$reportId/evidence',
      bearerToken: anonymousToken,
      body: {
        'client_evidence_id': clientEvidenceId,
        'media_type': mediaType.name,
        'encrypted_metadata': ?encryptedMetadata,
        'ciphertext_reference': ciphertextReference,
        'evidence_commitment': evidenceCommitment,
        'size_bytes': sizeBytes,
        'chunk_count': chunkCount,
      },
      expectedStatuses: {201, 202},
    );

    return EvidenceReceipt.fromJson(_dataObject(json));
  }

  Future<Map<String, dynamic>> _sendJson(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? bearerToken,
    required Set<int> expectedStatuses,
  }) async {
    final uri = ApiConfig.endpoint(path, overrideBaseUrl: _baseUrl);
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (bearerToken != null) 'Authorization': 'Bearer $bearerToken',
    };

    late final Future<http.Response> request;
    switch (method) {
      case 'GET':
        request = _httpClient.get(uri, headers: headers);
      case 'POST':
        request = _httpClient.post(
          uri,
          headers: headers,
          body: jsonEncode(body),
        );
      default:
        throw ArgumentError.value(
          method,
          'method',
          'Méthode HTTP non prise en charge.',
        );
    }

    final http.Response response;
    try {
      response = await request.timeout(timeout);
    } on TimeoutException {
      throw const DeclicApiException(
        statusCode: 0,
        message: 'Le serveur ne répond pas dans le délai prévu.',
      );
    } on http.ClientException {
      throw const DeclicApiException(
        statusCode: 0,
        message: 'Le serveur est actuellement injoignable.',
      );
    }

    final decoded = _decodeObject(response.bodyBytes);
    if (!expectedStatuses.contains(response.statusCode)) {
      throw DeclicApiException(
        statusCode: response.statusCode,
        message:
            decoded['message'] as String? ?? 'Réponse inattendue du serveur.',
      );
    }

    return decoded;
  }

  Map<String, dynamic> _decodeObject(List<int> bodyBytes) {
    if (bodyBytes.isEmpty) {
      return <String, dynamic>{};
    }

    try {
      final decoded = jsonDecode(utf8.decode(bodyBytes));
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } on FormatException {
      // Une réponse non JSON est traitée comme une erreur de protocole ci-dessous.
    }

    return <String, dynamic>{'message': 'Réponse illisible du serveur.'};
  }

  Map<String, dynamic> _dataObject(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }

    throw const DeclicApiException(
      statusCode: 0,
      message: 'Réponse du serveur incomplète.',
    );
  }

  void close() {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
  }
}

DateTime? _optionalDateTime(Object? value) {
  if (value is! String || value.isEmpty) {
    return null;
  }

  return DateTime.tryParse(value);
}
