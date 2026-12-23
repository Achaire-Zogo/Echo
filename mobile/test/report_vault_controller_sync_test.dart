import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:declic_mobile/core/api/declic_api_client.dart';
import 'package:declic_mobile/core/models/declic_report.dart';
import 'package:declic_mobile/core/services/report_vault_controller.dart';
import 'package:declic_mobile/core/services/school_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const schoolId = '11111111-1111-4111-8111-111111111111';

  test('only report-mode testimonies are queued for synchronization', () {
    final controller = ReportVaultController(schoolId: schoolId);
    addTearDown(controller.dispose);

    final privateExpression = controller.createReport(
      mode: EngagementMode.speak,
      urgency: ReportUrgency.standard,
      targetAlias: '',
      recipient: 'Référent scolaire',
      narrative: 'Je veux seulement écrire ce que je vis.',
    );
    final document = controller.createReport(
      mode: EngagementMode.document,
      urgency: ReportUrgency.standard,
      targetAlias: 'élève x',
      recipient: 'Référent scolaire',
      narrative: 'Documentation locale sans envoi.',
    );
    final report = controller.createReport(
      mode: EngagementMode.report,
      urgency: ReportUrgency.standard,
      targetAlias: 'élève x',
      recipient: 'Référent scolaire',
      narrative: 'Signalement prêt à être chiffré puis transmis.',
    );

    expect(privateExpression.syncStatus, ReportSyncStatus.draft);
    expect(document.syncStatus, ReportSyncStatus.draft);
    expect(report.syncStatus, ReportSyncStatus.queued);
  });

  test(
    'synchronization enrolls anonymously and submits an encrypted report',
    () async {
      final recipientKeyPair = await X25519().newKeyPair();
      final recipientPublicKey = await recipientKeyPair.extractPublicKey();
      final requests = <http.Request>[];
      final httpClient = MockClient((request) async {
        requests.add(request);

        if (request.url.path.endsWith('/enrollment/exchange')) {
          return http.Response(
            jsonEncode({
              'anonymous_token': 'a' * 64,
              'expires_at': DateTime.now()
                  .toUtc()
                  .add(const Duration(hours: 1))
                  .toIso8601String(),
            }),
            201,
          );
        }

        if (request.url.path.endsWith('/schools/$schoolId/encryption-keys')) {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'recipient_key_id': '44444444-4444-4444-8444-444444444444',
                  'recipient_type': 'school_referent',
                  'recipient_label': 'Referent',
                  'algorithm': 'X25519',
                  'public_key': base64Encode(recipientPublicKey.bytes),
                  'key_version': 1,
                  'valid_from': null,
                  'valid_until': null,
                },
              ],
            }),
            200,
          );
        }

        if (request.url.path.endsWith('/reports')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'data': {
                'id': '22222222-2222-4222-8222-222222222222',
                'client_report_id': body['client_report_id'],
                'status': 'sealed',
                'urgency_level': body['urgency_level'],
                'content_commitment': body['content_commitment'],
                'received_at': DateTime.now().toUtc().toIso8601String(),
                'threshold_reached_at': null,
              },
            }),
            201,
          );
        }

        return http.Response(jsonEncode({'message': 'unexpected'}), 404);
      });
      final controller = ReportVaultController(
        schoolId: schoolId,
        apiClient: DeclicApiClientForTest.create(httpClient),
      );
      addTearDown(controller.dispose);
      final report = controller.createReport(
        mode: EngagementMode.report,
        urgency: ReportUrgency.standard,
        targetAlias: 'élève x',
        recipient: 'Référent scolaire',
        narrative: 'Un récit sensible qui ne doit pas partir en clair.',
      );
      controller.toggleConnectivity();

      final succeeded = await controller.synchronize(
        enrollmentCode: 'declic-aaaa-bbbb-cccc-dddd-eeee',
      );

      expect(succeeded, isTrue);
      expect(
        controller.reports
            .firstWhere((item) => item.id == report.id)
            .syncStatus,
        ReportSyncStatus.uploaded,
      );
      expect(requests, hasLength(3));

      final reportRequest = requests.last;
      final body = jsonDecode(reportRequest.body) as Map<String, dynamic>;
      expect(reportRequest.headers['Authorization'], 'Bearer ${'a' * 64}');
      expect(body['school_id'], schoolId);
      expect(body['client_report_id'], report.id);
      expect(body['encrypted_payload'], isNot(contains('récit sensible')));
      expect(body['wrapped_keys'], hasLength(1));
      expect(
        body['wrapped_keys'][0]['algorithm'],
        'X25519-HKDF-SHA256-AES256GCM',
      );
      expect(
        controller.lastSyncMessage,
        contains('transmis sous forme chiffrée'),
      );

      final secondReport = controller.createReport(
        mode: EngagementMode.report,
        urgency: ReportUrgency.serious,
        targetAlias: 'élève y',
        recipient: 'Référent scolaire',
        narrative:
            'Un second signalement créé pendant que la session est en ligne.',
      );
      for (var attempt = 0; attempt < 20; attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
        final current = controller.reports.firstWhere(
          (item) => item.id == secondReport.id,
        );
        if (current.syncStatus == ReportSyncStatus.uploaded) {
          break;
        }
      }

      expect(
        controller.reports
            .firstWhere((item) => item.id == secondReport.id)
            .syncStatus,
        ReportSyncStatus.uploaded,
      );
    },
  );

  test('synchronization requires an anonymous enrollment code', () async {
    final controller = ReportVaultController(
      schoolId: schoolId,
      apiClient: DeclicApiClientForTest.create(
        MockClient((request) async => http.Response('{}', 500)),
      ),
    );
    addTearDown(controller.dispose);
    controller.createReport(
      mode: EngagementMode.report,
      urgency: ReportUrgency.standard,
      targetAlias: 'élève x',
      recipient: 'Référent scolaire',
      narrative: 'Un signalement qui nécessite une session anonyme.',
    );
    controller.toggleConnectivity();

    final succeeded = await controller.synchronize();

    expect(succeeded, isFalse);
    expect(controller.lastSyncMessage, contains('code d’inscription anonyme'));
  });

  test(
    'synchronization discovers the school automatically without DECLIC_SCHOOL_ID',
    () async {
      SchoolResolver.reset();
      addTearDown(SchoolResolver.reset);
      final recipientKeyPair = await X25519().newKeyPair();
      final recipientPublicKey = await recipientKeyPair.extractPublicKey();
      final requestedPaths = <String>[];
      final httpClient = MockClient((request) async {
        requestedPaths.add(request.url.path);

        if (request.url.path.endsWith('/schools')) {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'data': [
                  {
                    'id': schoolId,
                    'code': 'LYC-PILOTE',
                    'name': 'Lycée Pilote',
                  },
                ],
              }),
            ),
            200,
          );
        }

        if (request.url.path.endsWith('/enrollment/exchange')) {
          return http.Response(
            jsonEncode({
              'anonymous_token': 'b' * 64,
              'expires_at': DateTime.now()
                  .toUtc()
                  .add(const Duration(hours: 1))
                  .toIso8601String(),
            }),
            201,
          );
        }

        if (request.url.path.endsWith('/schools/$schoolId/encryption-keys')) {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'recipient_key_id': '44444444-4444-4444-8444-444444444444',
                  'recipient_type': 'school_referent',
                  'recipient_label': 'Referent',
                  'algorithm': 'X25519',
                  'public_key': base64Encode(recipientPublicKey.bytes),
                  'key_version': 1,
                  'valid_from': null,
                  'valid_until': null,
                },
              ],
            }),
            200,
          );
        }

        if (request.url.path.endsWith('/reports')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'data': {
                'id': '22222222-2222-4222-8222-222222222222',
                'client_report_id': body['client_report_id'],
                'status': 'sealed',
                'urgency_level': body['urgency_level'],
                'content_commitment': body['content_commitment'],
                'received_at': DateTime.now().toUtc().toIso8601String(),
                'threshold_reached_at': null,
              },
            }),
            201,
          );
        }

        return http.Response(jsonEncode({'message': 'unexpected'}), 404);
      });
      final controller = ReportVaultController(
        apiClient: DeclicApiClientForTest.create(httpClient),
      );
      addTearDown(controller.dispose);
      final report = controller.createReport(
        mode: EngagementMode.report,
        urgency: ReportUrgency.standard,
        targetAlias: 'élève x',
        recipient: 'Référent scolaire',
        narrative: 'Signalement synchronisé sans configuration compilée.',
      );
      controller.toggleConnectivity();

      final succeeded = await controller.synchronize(
        enrollmentCode: 'declic-aaaa-bbbb-cccc-dddd-eeee',
      );

      printOnFailure('sync message: ${controller.lastSyncMessage} paths=$requestedPaths');
      expect(succeeded, isTrue);
      expect(requestedPaths.first, endsWith('/schools'));
      expect(
        controller.reports
            .firstWhere((item) => item.id == report.id)
            .syncStatus,
        ReportSyncStatus.uploaded,
      );
    },
  );
}

class DeclicApiClientForTest {
  static DeclicApiClient create(http.Client client) {
    return DeclicApiClient(
      httpClient: client,
      baseUrl: 'https://api.example.test/api/v1',
    );
  }
}
