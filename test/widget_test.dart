import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/app.dart';
import 'package:pawpal/core/offline/offline_providers.dart';

void main() {
  testWidgets('App boots in dev mode onto the shell with the 4-tab navigation',
      (WidgetTester tester) async {
    // No --dart-define in tests → dev mode: no auth gate, no backend needed.
    // connectivity_plus has no plugin in tests, so feed a fake online state.
    await tester.pumpWidget(ProviderScope(
      overrides: [
        connectivityProvider
            .overrideWith((ref) => Stream.value(ConnectivityResult.wifi)),
      ],
      child: const PawPalApp(),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Scheduler'), findsOneWidget);
    expect(find.text('Services'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
