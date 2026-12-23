import 'package:declic_mobile/features/guidance/guidance_content.dart';
import 'package:declic_mobile/features/guidance/guidance_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('le centre de conseils affiche les situations et adapte les conseils', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: GuidanceScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Conseils pour votre situation'), findsOneWidget);
    expect(find.text('Je suis en danger maintenant'), findsWidgets);

    // La situation initiale est le danger immédiat.
    expect(find.textContaining('police 117'), findsOneWidget);

    // Choisir la situation « chantage » affiche les conseils adaptés.
    await tester.tap(find.text('Un adulte me fait du chantage').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Ce n’est pas votre faute'), findsOneWidget);
    expect(find.textContaining('police 117'), findsNothing);

    // La section « après un signalement » reste visible en bas de page.
    await tester.scrollUntilVisible(
      find.text('Après un signalement'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Après un signalement'), findsOneWidget);
    expect(find.text('Parler n’est pas dénoncer : c’est se protéger.'), findsOneWidget);
  });

  testWidgets('la situation initiale peut être présélectionnée', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: GuidanceScreen(initialSituationId: 'witness')),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('signalement de témoin'), findsOneWidget);
  });

  test('le conseil contextuel du formulaire dépend du mode et du danger', () {
    final danger = composerAdviceFor(dangerImmediate: true, mode: 'report');
    expect(danger, contains('117'));

    final speak = composerAdviceFor(dangerImmediate: false, mode: 'speak');
    expect(speak, contains('librement'));

    final document = composerAdviceFor(dangerImmediate: false, mode: 'document');
    expect(document, contains('dates'));

    final report = composerAdviceFor(dangerImmediate: false, mode: 'report');
    expect(report, contains('alias'));

    expect(guidanceSituations.length, greaterThanOrEqualTo(5));
    for (final situation in guidanceSituations) {
      expect(situation.tips.length, greaterThanOrEqualTo(4));
    }
  });
}
