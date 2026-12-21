import 'package:echo_mobile/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the application opens on the plausible school agenda cover', (tester) async {
    await tester.pumpWidget(const EchoApp());

    expect(find.text('Agenda scolaire'), findsOneWidget);
    expect(find.text('Mathématiques'), findsOneWidget);
  });

  testWidgets('a long press reveals the secure space and quick exit returns to the cover', (tester) async {
    await tester.pumpWidget(const EchoApp());

    await tester.longPress(find.text('Agenda scolaire'));
    await tester.pumpAndSettle();

    expect(find.text('Votre voix peut rester protégée.'), findsOneWidget);

    await tester.tap(find.byTooltip('Sortie rapide'));
    await tester.pumpAndSettle();

    expect(find.text('Mathématiques'), findsOneWidget);
    expect(find.text('Votre voix peut rester protégée.'), findsNothing);
  });
}
