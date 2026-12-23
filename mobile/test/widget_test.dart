import 'dart:convert';

import 'package:declic_mobile/app.dart';
import 'package:declic_mobile/core/api/declic_api_client.dart';
import 'package:declic_mobile/core/models/declic_report.dart';
import 'package:declic_mobile/core/services/report_vault_controller.dart';
import 'package:declic_mobile/features/cover/cover_access_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const schoolId = '11111111-1111-4111-8111-111111111111';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('the application opens on the plausible school agenda cover', (
    tester,
  ) async {
    await tester.pumpWidget(const DeclicApp(showSplash: false));
    await tester.pumpAndSettle();

    expect(find.text('Agenda scolaire'), findsOneWidget);
    expect(find.text('Votre agenda est vide'), findsOneWidget);
    expect(find.byTooltip('Ajouter'), findsOneWidget);
  });

  testWidgets('the animated splash yields to the agenda cover', (tester) async {
    await tester.pumpWidget(const DeclicApp());

    expect(find.text('Agenda scolaire'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Votre agenda est vide'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();

    expect(find.text('Votre agenda est vide'), findsOneWidget);
    expect(find.byTooltip('Ajouter'), findsOneWidget);
  });

  testWidgets(
    'the configured code typed as an agenda title is verified and reveals the secure space',
    (tester) async {
      final coverController = await createCoverController();
      addTearDown(coverController.dispose);
      await tester.pumpWidget(
        DeclicApp(showSplash: false, coverAccessController: coverController),
      );
      await tester.pumpAndSettle();

      await revealSecureSpaceThroughCoverCode(tester);

      expect(find.text('Votre voix peut rester protégée.'), findsOneWidget);

      await tester.tap(find.byTooltip('Sortie rapide'));
      await tester.pumpAndSettle();

      expect(find.text('Votre agenda est vide'), findsOneWidget);
      expect(find.text('Votre voix peut rester protégée.'), findsNothing);
    },
  );

  testWidgets('the agenda form saves a normal entry after code setup', (
    tester,
  ) async {
    final coverController = await createCoverController();
    addTearDown(coverController.dispose);
    await tester.pumpWidget(
      DeclicApp(showSplash: false, coverAccessController: coverController),
    );
    await tester.pumpAndSettle();

    await configureCoverCode(tester);
    await tester.enterText(
      find.byType(TextFormField).first,
      'Réviser les verbes irréguliers',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'Pages 12 à 15');
    await tester.tap(find.text('Valider'));
    await tester.pumpAndSettle();

    expect(find.text('Réviser les verbes irréguliers'), findsOneWidget);
    expect(find.textContaining('Pages 12 à 15'), findsOneWidget);
  });

  testWidgets('secure settings can change the PIN and save a recovery email', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final coverController = await createCoverController();
    addTearDown(coverController.dispose);
    await tester.pumpWidget(
      DeclicApp(showSplash: false, coverAccessController: coverController),
    );
    await tester.pumpAndSettle();
    await revealSecureSpaceThroughCoverCode(tester);

    await tester.tap(find.byTooltip('Code et récupération'));
    await tester.pumpAndSettle();

    expect(find.text('Changer le code PIN'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), '5317');
    await tester.enterText(find.byType(TextFormField).at(1), '9426');
    await tester.enterText(find.byType(TextFormField).at(2), '9426');
    await tester.tap(find.text('Changer le code'));
    await tester.pumpAndSettle();

    expect(find.text('Le code a été changé.'), findsOneWidget);
    expect(coverController.matchesConfiguredCode('9426'), isTrue);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(3), '9426');
    await tester.enterText(
      find.byType(TextFormField).at(4),
      'eleve@example.test',
    );
    await tester.tap(find.text('Enregistrer l’adresse'));
    await tester.pumpAndSettle();

    expect(find.text('Adresse de récupération enregistrée.'), findsOneWidget);
    expect(coverController.recoveryEmailConfigured, isTrue);
  });

  testWidgets(
    'going online asks for the anonymous enrollment code before syncing',
    (tester) async {
      final controller = ReportVaultController(schoolId: schoolId);
      addTearDown(controller.dispose);
      controller.createReport(
        mode: EngagementMode.report,
        urgency: ReportUrgency.standard,
        targetAlias: 'élève x',
        recipient: 'Référent scolaire',
        narrative: 'Un signalement de test en attente de synchronisation.',
      );
      final coverController = await createCoverController();
      addTearDown(coverController.dispose);
      await tester.pumpWidget(
        DeclicApp(
          showSplash: false,
          vaultController: controller,
          coverAccessController: coverController,
        ),
      );
      await tester.pumpAndSettle();
      await revealSecureSpaceThroughCoverCode(tester);

      await tester.tap(find.byIcon(Icons.cloud_off_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Code d’inscription anonyme'), findsOneWidget);
      expect(find.text('DECLIC-XXXX-…'), findsOneWidget);
    },
  );

  testWidgets('going online without a pending report does not ask for a code', (
    tester,
  ) async {
    final coverController = await createCoverController();
    addTearDown(coverController.dispose);
    await tester.pumpWidget(
      DeclicApp(showSplash: false, coverAccessController: coverController),
    );
    await tester.pumpAndSettle();
    await revealSecureSpaceThroughCoverCode(tester);

    await tester.tap(find.byIcon(Icons.cloud_off_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Code d’inscription anonyme'), findsNothing);
    expect(
      find.text('Aucun signalement n’attendait de synchronisation.'),
      findsOneWidget,
    );
  });
}

Future<CoverAccessController> createCoverController() async {
  final client = MockClient((request) async {
    if (request.url.path.endsWith('/cover-access/register')) {
      return http.Response(
        jsonEncode({
          'data': {'registered': true},
        }),
        201,
      );
    }
    if (request.url.path.endsWith('/cover-access/verify')) {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'data': {
            'verified':
                body['access_code'] == '5317' || body['access_code'] == '9426',
          },
        }),
        200,
      );
    }
    if (request.url.path.endsWith('/cover-access/recovery-email')) {
      return http.Response(
        jsonEncode({
          'data': {'recovery_email_configured': true},
        }),
        200,
      );
    }
    return http.Response(jsonEncode({'message': 'unexpected'}), 404);
  });
  final controller = CoverAccessController(
    schoolId: schoolId,
    apiClient: DeclicApiClient(
      httpClient: client,
      baseUrl: 'https://api.example.test/api/v1',
    ),
  );
  await controller.load();
  return controller;
}

Future<void> configureCoverCode(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Ajouter'));
  await tester.pumpAndSettle();

  expect(find.text('Configurer votre code'), findsOneWidget);
  await tester.enterText(find.byType(TextFormField).first, '5317');
  await tester.enterText(find.byType(TextFormField).last, '5317');
  await tester.tap(find.text('Enregistrer'));
  await tester.pumpAndSettle();

  expect(find.text('Nouvel élément'), findsOneWidget);
}

Future<void> revealSecureSpaceThroughCoverCode(WidgetTester tester) async {
  await configureCoverCode(tester);
  await tester.enterText(find.byType(TextFormField).first, '5317');
  await tester.tap(find.text('Valider'));
  await tester.pumpAndSettle();
}
