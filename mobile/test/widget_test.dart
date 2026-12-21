import 'package:echo_mobile/app.dart';
import 'package:echo_mobile/core/models/echo_report.dart';
import 'package:echo_mobile/core/services/report_vault_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the application opens on the plausible school agenda cover', (
    tester,
  ) async {
    await tester.pumpWidget(const EchoApp());

    expect(find.text('Agenda scolaire'), findsOneWidget);
    expect(find.text('Mathématiques'), findsOneWidget);
  });

  testWidgets(
    'a long press reveals the secure space and quick exit returns to the cover',
    (tester) async {
      await tester.pumpWidget(const EchoApp());

      await tester.longPress(find.text('Agenda scolaire'));
      await tester.pumpAndSettle();

      expect(find.text('Votre voix peut rester protégée.'), findsOneWidget);

      await tester.tap(find.byTooltip('Sortie rapide'));
      await tester.pumpAndSettle();

      expect(find.text('Mathématiques'), findsOneWidget);
      expect(find.text('Votre voix peut rester protégée.'), findsNothing);
    },
  );
  testWidgets(
    'going online asks for the anonymous enrollment code before syncing',
    (tester) async {
      final controller = ReportVaultController(
        schoolId: '11111111-1111-4111-8111-111111111111',
      );
      addTearDown(controller.dispose);
      controller.createReport(
        mode: EngagementMode.report,
        urgency: ReportUrgency.standard,
        targetAlias: 'élève x',
        recipient: 'Référent scolaire',
        narrative: 'Un signalement de test en attente de synchronisation.',
      );
      await tester.pumpWidget(EchoApp(vaultController: controller));

      await tester.longPress(find.text('Agenda scolaire'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.cloud_off_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Code d’inscription anonyme'), findsOneWidget);
      expect(find.text('ECHO-XXXX-…'), findsOneWidget);
    },
  );

  testWidgets('going online without a pending report does not ask for a code', (
    tester,
  ) async {
    await tester.pumpWidget(const EchoApp());

    await tester.longPress(find.text('Agenda scolaire'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.cloud_off_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Code d’inscription anonyme'), findsNothing);
    expect(
      find.text('Aucun signalement n’attendait de synchronisation.'),
      findsOneWidget,
    );
  });
}
