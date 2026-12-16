import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/home/presentation/home_screen.dart';
import 'package:pawpal/features/home/view_model/home_controller.dart';
import 'package:pawpal/features/home/presentation/widgets/week_strip.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/schedule/data/schedule_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';

class FakeScheduleRepository extends ScheduleRepository {
  FakeScheduleRepository() : super.dummy();

  List<CareActivity> activities = const [];
  List<CareOccurrence> occurrences = const [];
  List<CareActivity> cachedActivities = const [];
  List<CareOccurrence> cachedOccurrences = const [];
  var failWithNetwork = false;

  @override
  Future<List<CareActivity>> fetchActivities({String? petId}) async {
    if (failWithNetwork) throw const SocketException('Failed host lookup');
    return activities;
  }

  @override
  Future<List<CareOccurrence>> fetchOccurrences({
    required DateTime from,
    required DateTime to,
    String? petId,
  }) async {
    if (failWithNetwork) throw const SocketException('Failed host lookup');
    return occurrences;
  }

  @override
  Future<List<CareActivity>> fetchCachedActivities({String? petId}) async =>
      cachedActivities;

  @override
  Future<List<CareOccurrence>> fetchCachedOccurrences({
    required DateTime from,
    required DateTime to,
    String? petId,
  }) async =>
      cachedOccurrences;
}

class FakeRecordsRepository extends RecordsRepository {
  FakeRecordsRepository() : super(null);

  List<Appointment> appointments = const [];
  List<Appointment> cachedAppointments = const [];
  var failWithNetwork = false;

  @override
  Future<List<Appointment>> fetchAppointmentsBetween({
    required DateTime from,
    required DateTime to,
  }) async {
    if (failWithNetwork) throw const SocketException('Failed host lookup');
    return appointments;
  }

  @override
  Future<List<Appointment>> fetchCachedAppointmentsBetween({
    required DateTime from,
    required DateTime to,
  }) async =>
      cachedAppointments;
}

CareOccurrence occurrence(String id, DateTime dueAt) => CareOccurrence(
      id: id,
      activityId: 'a1',
      ownerId: 'u1',
      petId: 'p1',
      dueAt: dueAt,
      status: OccurrenceStatus.pending,
      isExcluded: false,
    );

void main() {
  test('loads today\'s entries into state (FR-DASH-01)', () async {
    final fake = FakeScheduleRepository()
      ..activities = [
        CareActivity(
          id: 'a1',
          ownerId: 'u1',
          petId: 'p1',
          type: CareActivityType.feeding,
          title: 'Feeding',
          recurrence: Recurrence.daily,
          startsAt: DateTime(2026, 12, 1, 8),
          reminderMinutes: ReminderMinutes.tenBefore,
        ),
      ]
      ..occurrences = [occurrence('o1', DateTime(2026, 12, 16, 8))];
    final fakeRecords = FakeRecordsRepository();

    final container = ProviderContainer(overrides: [
      scheduleRepositoryProvider.overrideWithValue(fake),
      recordsRepositoryProvider.overrideWithValue(fakeRecords),
    ]);
    addTearDown(container.dispose);

    final state = await container.read(homeControllerProvider.future);
    expect(state.fromCache, isFalse);

    final today = DateTime(2026, 12, 16);
    expect(state.entriesFor(today), hasLength(1));
    expect(state.entriesFor(today).single.activity.title, 'Feeding');
    expect(state.entriesFor(DateTime(2026, 12, 17)), isEmpty);
  });

  test('falls back to the cache and flags fromCache when the backend is '
      'unreachable (FR-OFF-01 / FR-DASH-06)', () async {
    final fake = FakeScheduleRepository()
      ..failWithNetwork = true
      ..cachedActivities = [
        CareActivity(
          id: 'a1',
          ownerId: 'u1',
          petId: 'p1',
          type: CareActivityType.exerciseWalking,
          title: 'Walk',
          recurrence: Recurrence.daily,
          startsAt: DateTime(2026, 12, 1, 8),
          reminderMinutes: ReminderMinutes.atTime,
        ),
      ]
      ..cachedOccurrences = [occurrence('o1', DateTime(2026, 12, 16, 18))];
    final fakeRecords = FakeRecordsRepository()..failWithNetwork = true;

    final container = ProviderContainer(overrides: [
      scheduleRepositoryProvider.overrideWithValue(fake),
      recordsRepositoryProvider.overrideWithValue(fakeRecords),
    ]);
    addTearDown(container.dispose);

    final state = await container.read(homeControllerProvider.future);
    expect(state.fromCache, isTrue);
    expect(state.entriesFor(DateTime(2026, 12, 16)), hasLength(1));

    fake.failWithNetwork = false;
    fakeRecords.failWithNetwork = false;
    await container.read(homeControllerProvider.notifier).refresh();
    final refreshed = await container.read(homeControllerProvider.future);
    expect(refreshed.fromCache, isFalse);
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
      ..occurrences = [occurrence('o1', DateTime(2026, 12, 16, 8))];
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
}
