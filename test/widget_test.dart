import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/app.dart';

void main() {
  testWidgets('App boots onto the Home tab with the 4-tab navigation',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PawPalApp());
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Schedule'), findsOneWidget);
    expect(find.text('Service'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
