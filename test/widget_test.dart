import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/app.dart';

void main() {
  testWidgets('App boots in dev mode onto the shell with the 4-tab navigation',
      (WidgetTester tester) async {
    // No --dart-define in tests → dev mode: no auth gate, no backend needed.
    await tester.pumpWidget(const PawPalApp());
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Scheduler'), findsOneWidget);
    expect(find.text('Services'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
