import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/home/presentation/home_screen.dart';
import 'package:pawpal/features/home/presentation/widgets/week_strip.dart';
import 'package:pawpal/features/home/view_model/home_controller.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/schedule/data/schedule_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/view_model/schedule_controller.dart';

class FakeScheduleRepository extends ScheduleRepository {
  FakeScheduleRepository() : super.dummy();

  List<CareActivity> activities = const [];
  List<CareOccurrence> occurrences = const [];

  @override
  Future<List<CareActivity>> fetchActivities({String? petId}) async =>
      activities;

  @override
  Future<List<CareOccurrence>> fetchOccurrences({
    required DateTime from,
    required DateTime to,
    String? petId,
  }) async =>
      occurrences;
}

class FakeRecordsRepository extends RecordsRepository {
  FakeRecordsRepository() : super(null);

  @override
  Future<List<Appointment>> fetchAppointmentsBetween({
    required DateTime from,
    required DateTime to,
  }) async =>
      const [];
}

CareOccurrence occurrence(String id, String activityId, DateTime dueAt) =>
    CareOccurrence(
      id: id,
      activityId: activityId,
      ownerId: 'u1',
      petId: 'p1',
      dueAt: dueAt,
      status: OccurrenceStatus.pending,
      isExcluded: false,
    );

void main() {
  test('homeSelectedDay defaults to today and selects another day', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final today = DateTime.now();
    final initial = container.read(homeSelectedDayProvider);
    expect(initial.year, today.year);
    expect(initial.month, today.month);
    expect(initial.day, today.day);

    container
        .read(homeSelectedDayProvider.notifier)
        .select(DateTime(2026, 12, 20, 15, 42));
    final selected = container.read(homeSelectedDayProvider);
    expect(selected, DateTime(2026, 12, 20)); // time normalised to midnight
  });

  testWidgets('renders greeting, week strip and the day\'s entries',
      (tester) async {
    final fake = FakeScheduleRepository()
      ..activities = [
        CareActivity(
          id: 'a1',
          ownerId: 'u1',
          petId: 'p1',
          type: CareActivityType.feeding,
          title: 'Morning feeding',
          recurrence: Recurrence.daily,
          startsAt: DateTime(2026, 12, 1, 8),
          reminderMinutes: ReminderMinutes.tenBefore,
        ),
      ]
      // Today at 08:00 so the default selected day shows the entry
      // regardless of which day the test runs on.
      ..occurrences = [
        occurrence('o1', 'a1',
            DateTime(DateTime.now().year, DateTime.now().month,
            DateTime.now().day, 8)),
      ];
    final fakeRecords = FakeRecordsRepository();

    await tester.pumpWidget(ProviderScope(
      overrides: [
        scheduleRepositoryProvider.overrideWithValue(fake),
        recordsRepositoryProvider.overrideWithValue(fakeRecords),
      ],
      child: const MaterialApp(home: HomeScreen()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Good morning! 🐾'), findsOneWidget);
    expect(find.byType(WeekStrip), findsOneWidget);
    expect(find.text('Morning feeding'), findsOneWidget);
  });

  testWidgets('Home reflects Scheduler edits without a manual refresh',
      (tester) async {
    final feeding = CareActivity(
      id: 'a1',
      ownerId: 'u1',
      petId: 'p1',
      type: CareActivityType.feeding,
      title: 'Morning feeding',
      recurrence: Recurrence.daily,
      startsAt: DateTime(2026, 12, 1, 8),
      reminderMinutes: ReminderMinutes.tenBefore,
    );
    final walk = CareActivity(
      id: 'a2',
      ownerId: 'u1',
      petId: 'p1',
      type: CareActivityType.exerciseWalking,
      title: 'Evening walk',
      recurrence: Recurrence.daily,
      startsAt: DateTime(2026, 12, 1, 18),
      reminderMinutes: ReminderMinutes.atTime,
    );
    final today = DateTime.now();
    final todayAt8 = DateTime(today.year, today.month, today.day, 8);
    final fake = FakeScheduleRepository()
      ..activities = [feeding]
      ..occurrences = [occurrence('o1', 'a1', todayAt8)];
    final fakeRecords = FakeRecordsRepository();

    final container = ProviderContainer(overrides: [
      scheduleRepositoryProvider.overrideWithValue(fake),
      recordsRepositoryProvider.overrideWithValue(fakeRecords),
    ]);
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: HomeScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Morning feeding'), findsOneWidget);
    expect(find.text('Evening walk'), findsNothing);

    // Same edit the Scheduler performs after a save: a new activity +
    // occurrence, then an invalidation of the shared controller.
    fake.activities = [feeding, walk];
    fake.occurrences = [
      ...fake.occurrences,
      occurrence('o2', 'a2', todayAt8.add(const Duration(hours: 10))),
    ];
    container
        .read(scheduleControllerProvider.notifier)
        .refresh();
    await container.read(scheduleControllerProvider.future);
    await tester.pump();
    await tester.pumpAndSettle();

    // The dashboard picked it up without pull-to-refresh.
    expect(find.text('Evening walk'), findsOneWidget);
  });
}
