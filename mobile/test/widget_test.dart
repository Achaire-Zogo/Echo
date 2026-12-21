import 'package:echo_mobile/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the application opens on the plausible school agenda cover', (tester) async {
    await tester.pumpWidget(const EchoApp());

    expect(find.text('Agenda scolaire'), findsOneWidget);
    expect(find.text('Mathématiques'), findsOneWidget);
  });
}
