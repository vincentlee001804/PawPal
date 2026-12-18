import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/app.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/schedule/data/schedule_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CountingScheduleRepository extends ScheduleRepository {
  _CountingScheduleRepository() : super.dummy();

  var fetchCount = 0;

  @override
  Future<List<CareActivity>> fetchActivities({String? petId}) async =>
      const [];

  @override
  Future<List<CareOccurrence>> fetchOccurrences({
    required DateTime from,
    required DateTime to,
    String? petId,
  }) async {
    fetchCount++;
    return const [];
  }
}

class _EmptyRecordsRepository extends RecordsRepository {
  _EmptyRecordsRepository() : super(null);

  @override
  Future<List<Appointment>> fetchAppointmentsBetween({
    required DateTime from,
    required DateTime to,
  }) async =>
      const [];
}

void main() {
  testWidgets('App boots in dev mode onto the shell with the 4-tab navigation',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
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
    expect(find.text('Schedule'), findsOneWidget);
    expect(find.text('Service'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('tapping the Schedule tab refreshes its data (FR-OFF-06)',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final counting = _CountingScheduleRepository();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        connectivityProvider
            .overrideWith((ref) => Stream.value(ConnectivityResult.wifi)),
        scheduleRepositoryProvider.overrideWithValue(counting),
        recordsRepositoryProvider.overrideWithValue(_EmptyRecordsRepository()),
      ],
      child: const PawPalApp(),
    ));
    await tester.pumpAndSettle();
    final initialFetches = counting.fetchCount;
    expect(initialFetches, greaterThan(0)); // loaded at boot

    // Switch away and back: the tab entry must invalidate the provider,
    // causing a fresh fetch without a manual pull-to-refresh.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Schedule'));
    await tester.pumpAndSettle();

    expect(counting.fetchCount, greaterThan(initialFetches));
  });
}
