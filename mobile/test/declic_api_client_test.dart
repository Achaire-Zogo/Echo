import 'dart:convert';

import 'package:declic_mobile/core/api/declic_api_client.dart';
import 'package:declic_mobile/core/config/api_config.dart';
import 'package:declic_mobile/core/models/declic_report.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const schoolId = '11111111-1111-4111-8111-111111111111';
  const reportId = '22222222-2222-4222-8222-222222222222';

  test('endpoint resolves paths below the configured API prefix', () {
    final uri = ApiConfig.endpoint(
      '/reports',
      overrideBaseUrl: 'https://example.test/api/v1/',
    );

    expect(uri.toString(), 'https://example.test/api/v1/reports');
  });

  test(
    'enrollment exchange posts the code and parses the anonymous session',
    () async {
      late http.Request capturedRequest;
      final httpClient = MockClient((request) async {
        capturedRequest = request;

        return http.Response(
          jsonEncode({
            'anonymous_token': 'a' * 64,
            'expires_at': '2026-12-22T10:00:00.000000Z',
          }),
          201,
        );
      });
      final api = DeclicApiClient(
        httpClient: httpClient,
        baseUrl: 'https://api.example.test/api/v1',
      );

      final session = await api.exchangeEnrollmentCode(
        schoolId: schoolId,
        enrollmentCode: 'code-secret-de-test',
      );

      expect(
        capturedRequest.url.toString(),
        'https://api.example.test/api/v1/enrollment/exchange',
      );
      expect(capturedRequest.headers['Content-Type'], 'application/json');
      expect(jsonDecode(capturedRequest.body), {
        'school_id': schoolId,
        'enrollment_code': 'code-secret-de-test',
      });
      expect(session.token, 'a' * 64);
      expect(session.expiresAt.toUtc(), DateTime.utc(2026, 12, 22, 10));
    },
  );

  test(
    'cover access registration and verification use the dedicated endpoints',
    () async {
      final paths = <String>[];
      final api = DeclicApiClient(
        baseUrl: 'https://api.example.test/api/v1',
        httpClient: MockClient((request) async {
          paths.add(request.url.path);
          if (request.url.path.endsWith('/cover-access/register')) {
            return http.Response(
              jsonEncode({
                'data': {'registered': true},
              }),
              201,
            );
          }

          return http.Response(
            jsonEncode({
              'data': {'verified': true},
            }),
            200,
          );
        }),
      );

      await api.registerCoverAccess(
        schoolId: schoolId,
        installationId: reportId,
        accessCode: '5317',
      );
      final verified = await api.verifyCoverAccess(
        schoolId: schoolId,
        installationId: reportId,
        accessCode: '5317',
      );

      expect(paths, [
        '/api/v1/cover-access/register',
        '/api/v1/cover-access/verify',
      ]);
      expect(verified, isTrue);
    },
  );

  test(
    'cover recovery endpoints send reset payloads and parse responses',
    () async {
      final paths = <String>[];
      final bodies = <Map<String, dynamic>>[];
      final api = DeclicApiClient(
        baseUrl: 'https://api.example.test/api/v1',
        httpClient: MockClient((request) async {
          paths.add(request.url.path);
          bodies.add(jsonDecode(request.body) as Map<String, dynamic>);

          if (request.url.path.endsWith('/recovery-email')) {
            return http.Response(
              jsonEncode({
                'data': {'recovery_email_configured': true},
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/recovery/request')) {
            return http.Response(
              jsonEncode({
                'data': {'accepted': true},
              }),
              202,
            );
          }

          return http.Response(
            jsonEncode({
              'data': {'reset': true},
            }),
            200,
          );
        }),
      );

      final configured = await api.updateCoverRecoveryEmail(
        schoolId: schoolId,
        installationId: reportId,
        accessCode: '5317',
        recoveryEmail: 'eleve@example.test',
      );
      await api.requestCoverResetCode(
        schoolId: schoolId,
        installationId: reportId,
      );
      final reset = await api.consumeCoverResetCode(
        schoolId: schoolId,
        installationId: reportId,
        resetCode: '123456',
        newAccessCode: '9426',
      );

      expect(configured, isTrue);
      expect(reset, isTrue);
      expect(paths, [
        '/api/v1/cover-access/recovery-email',
        '/api/v1/cover-access/recovery/request',
        '/api/v1/cover-access/recovery/consume',
      ]);
      expect(bodies[0]['access_code'], '5317');
      expect(bodies[0]['recovery_email'], 'eleve@example.test');
      expect(bodies[2], {
        'school_id': schoolId,
        'installation_id': reportId,
        'reset_code': '123456',
        'access_code': '9426',
      });
    },
  );

  test(
    'report submission sends the bearer token and opaque envelope fields',
    () async {
      late http.Request capturedRequest;
      final httpClient = MockClient((request) async {
        capturedRequest = request;

        return http.Response(
          jsonEncode({
            'data': {
              'id': reportId,
              'client_report_id': '33333333-3333-4333-8333-333333333333',
              'status': 'sealed',
              'urgency_level': 'standard',
              'content_commitment': 'b' * 64,
              'received_at': '2026-12-21T10:00:00.000000Z',
              'threshold_reached_at': null,
            },
          }),
          201,
        );
      });
      final api = DeclicApiClient(
        httpClient: httpClient,
        baseUrl: 'https://api.example.test/api/v1',
      );

      final receipt = await api.submitEncryptedReport(
        anonymousToken: 'anonymous-token',
        schoolId: schoolId,
        clientReportId: '33333333-3333-4333-8333-333333333333',
        encryptedPayload: 'enveloppe-opaque',
        wrappedKeys: const [
          WrappedRecipientKey(
            recipientKeyId: '44444444-4444-4444-8444-444444444444',
            wrappedKey: 'cle-enveloppee',
            algorithm: 'prototype',
          ),
        ],
        correlationFingerprint: 'c' * 64,
        contentCommitment: 'b' * 64,
        urgency: ReportUrgency.standard,
        clientCreatedAt: DateTime.utc(2026, 12, 21, 9, 30),
      );

      expect(
        capturedRequest.url.toString(),
        'https://api.example.test/api/v1/reports',
      );
      expect(
        capturedRequest.headers['Authorization'],
        'Bearer anonymous-token',
      );
      expect(jsonDecode(capturedRequest.body), {
        'school_id': schoolId,
        'client_report_id': '33333333-3333-4333-8333-333333333333',
        'encrypted_payload': 'enveloppe-opaque',
        'wrapped_keys': [
          {
            'recipient_key_id': '44444444-4444-4444-8444-444444444444',
            'wrapped_key': 'cle-enveloppee',
            'algorithm': 'prototype',
          },
        ],
        'correlation_fingerprint': 'c' * 64,
        'content_commitment': 'b' * 64,
        'urgency_level': 'standard',
        'client_created_at': '2026-12-21T09:30:00.000Z',
      });
      expect(receipt.id, reportId);
      expect(receipt.status, 'sealed');
    },
  );

  test(
    'encryption keys are read from the resource collection envelope',
    () async {
      final api = DeclicApiClient(
        baseUrl: 'https://api.example.test/api/v1',
        httpClient: MockClient((request) async {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'recipient_key_id': '44444444-4444-4444-8444-444444444444',
                  'recipient_type': 'ngo_partner',
                  'recipient_label': 'ONG partenaire',
                  'algorithm': 'X25519',
                  'public_key': 'cle-publique',
                  'key_version': 1,
                  'valid_from': null,
                  'valid_until': null,
                },
              ],
            }),
            200,
          );
        }),
      );

      final keys = await api.encryptionKeysForSchool(schoolId);

      expect(keys, hasLength(1));
      expect(keys.single.recipientType, 'ngo_partner');
      expect(keys.single.publicKey, 'cle-publique');
    },
  );

  test(
    'evidence submission posts encrypted metadata to the report endpoint',
    () async {
      late http.Request capturedRequest;
      final api = DeclicApiClient(
        baseUrl: 'https://api.example.test/api/v1',
        httpClient: MockClient((request) async {
          capturedRequest = request;

          return http.Response(
            jsonEncode({
              'data': {
                'id': '55555555-5555-4555-8555-555555555555',
                'client_evidence_id': '66666666-6666-4666-8666-666666666666',
                'media_type': 'audio',
                'evidence_commitment': 'd' * 64,
                'size_bytes': 1024,
                'chunk_count': 1,
                'created_at': '2026-12-21T10:05:00.000000Z',
              },
            }),
            201,
          );
        }),
      );

      final receipt = await api.submitEvidence(
        anonymousToken: 'anonymous-token',
        reportId: reportId,
        clientEvidenceId: '66666666-6666-4666-8666-666666666666',
        mediaType: EvidenceMediaType.audio,
        ciphertextReference: 'reference-chiffree',
        evidenceCommitment: 'd' * 64,
        sizeBytes: 1024,
        chunkCount: 1,
        encryptedMetadata: 'metadonnees-chiffrees',
      );

      expect(
        capturedRequest.url.toString(),
        'https://api.example.test/api/v1/reports/$reportId/evidence',
      );
      expect(
        capturedRequest.headers['Authorization'],
        'Bearer anonymous-token',
      );
      expect(jsonDecode(capturedRequest.body), {
        'client_evidence_id': '66666666-6666-4666-8666-666666666666',
        'media_type': 'audio',
        'encrypted_metadata': 'metadonnees-chiffrees',
        'ciphertext_reference': 'reference-chiffree',
        'evidence_commitment': 'd' * 64,
        'size_bytes': 1024,
        'chunk_count': 1,
      });
      expect(receipt.mediaType, 'audio');
    },
  );

  test(
    'API errors expose the server message without declicing the raw body',
    () async {
      final api = DeclicApiClient(
        baseUrl: 'https://api.example.test/api/v1',
        httpClient: MockClient((request) async {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'message': 'Code d’inscription invalide ou expiré.',
                'debug': 'ne-doit-pas-etre-retranscrit',
              }),
            ),
            410,
          );
        }),
      );

      await expectLater(
        api.exchangeEnrollmentCode(
          schoolId: schoolId,
          enrollmentCode: 'code-secret-de-test',
        ),
        throwsA(
          isA<DeclicApiException>()
              .having((error) => error.statusCode, 'statusCode', 410)
              .having(
                (error) => error.message,
                'message',
                'Code d’inscription invalide ou expiré.',
              )
              .having(
                (error) => error.toString(),
                'text',
                isNot(contains('ne-doit-pas-etre-retranscrit')),
              ),
        ),
      );
    },
  );
}
