import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart' as profile;
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/schedule/data/notification_history_repository.dart';
import 'package:pawpal/features/schedule/data/pets_repository.dart';
import 'package:pawpal/features/schedule/data/schedule_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/domain/recurrence_scope_planner.dart';
import 'package:pawpal/features/schedule/view_model/schedule_controller.dart';

class FakeScheduleRepository extends ScheduleRepository {
  FakeScheduleRepository() : super.dummy();

  final List<CareActivity> activities = [];
  final List<CareOccurrence> occurrences = [];
  final List<CareActivity> cachedActivities = [];
  final List<CareOccurrence> cachedOccurrences = [];
  final List<RecurrenceEditPlan> plans = [];
  final marks = <(String, OccurrenceStatus)>[];
  var createdCount = 0;

  /// Simulates an unreachable backend (paused project, DNS failure).
  var failWithNetwork = false;

  /// Simulates a genuine error (schema, RLS, …).
  var failWithStateError = false;

  void _maybeFail() {
    if (failWithNetwork) {
      throw const SocketException('Failed host lookup');
    }
    if (failWithStateError) throw StateError('boom');
  }

  @override
  Future<List<CareActivity>> fetchActivities({String? petId}) async {
    _maybeFail();
    return activities;
  }

  @override
  Future<List<CareActivity>> fetchCachedActivities({String? petId}) async =>
      cachedActivities;

  @override
  Future<List<CareOccurrence>> fetchOccurrences({
    required DateTime from,
    required DateTime to,
    String? petId,
  }) async {
    _maybeFail();
    return occurrences;
  }

  @override
  Future<List<CareOccurrence>> fetchCachedOccurrences({
    required DateTime from,
    required DateTime to,
    String? petId,
  }) async =>
      cachedOccurrences;

  final materializedIds = <String>[];

  @override
  Future<void> materialize(CareActivity activity, DateTime now) async {
    _maybeFail();
    materializedIds.add(activity.id);
  }

  @override
  Future<CareActivity> createActivity({
    required String petId,
    required CareActivityType type,
    required String title,
    required Recurrence recurrence,
    required DateTime startsAt,
    required ReminderMinutes reminderMinutes,
    String? customType,
    String? medicationName,
    String? notes,
  }) async {
    createdCount++;
    return CareActivity(
      id: 'new-$createdCount',
      ownerId: 'u1',
      petId: petId,
      type: type,
      title: title,
      recurrence: recurrence,
      startsAt: startsAt,
      reminderMinutes: reminderMinutes,
    );
  }

  @override
  Future<void> applyPlan(RecurrenceEditPlan plan) async => plans.add(plan);

  @override
  Future<void> markOccurrence({
    required String activityId,
    required DateTime dueAt,
    required OccurrenceStatus status,
  }) async =>
      marks.add((activityId, status));

  @override
  Future<void> clearLocalCache() async {}
}

class FakeRecordsRepository extends RecordsRepository {
  FakeRecordsRepository() : super(null);

  final appointments = <Appointment>[];
  final cachedAppointments = <Appointment>[];

  /// Mirrors the schedule fake's unreachable-backend simulation.
  var failWithNetwork = false;

  @override
  Future<List<Appointment>> fetchAppointmentsBetween({
    required DateTime from,
    required DateTime to,
  }) async {
    if (failWithNetwork) {
      throw const SocketException('Failed host lookup');
    }
    return appointments;
  }

  @override
  Future<List<Appointment>> fetchCachedAppointmentsBetween({
    required DateTime from,
    required DateTime to,
  }) async =>
      cachedAppointments;
}

class FakeProfilePetsRepository extends profile.PetsRepository {
  FakeProfilePetsRepository() : super(null);

  List<Pet> pets = const [];

  @override
  Future<List<Pet>> fetchPets() async => pets;
}

CareOccurrence occurrence(String id, DateTime dueAt, {String petId = 'p1'}) =>
    CareOccurrence(
      id: id,
      activityId: 'a1',
      ownerId: 'u1',
      petId: petId,
      dueAt: dueAt,
      status: OccurrenceStatus.pending,
      isExcluded: false,
    );

void main() {
  late FakeScheduleRepository fake;
  late FakeRecordsRepository fakeRecords;

  ProviderContainer makeContainer() {
    fake = FakeScheduleRepository();
    fakeRecords = FakeRecordsRepository();
    return ProviderContainer(overrides: [
      scheduleRepositoryProvider.overrideWithValue(fake),
      recordsRepositoryProvider.overrideWithValue(fakeRecords),
    ]);
  }

  CareActivity recurring() => CareActivity(
        id: 'a1',
        ownerId: 'u1',
        petId: 'p1',
        type: CareActivityType.feeding,
        title: 'Feeding',
        recurrence: Recurrence.daily,
        startsAt: DateTime(2026, 12, 1, 8),
        reminderMinutes: ReminderMinutes.tenBefore,
      );

  test('loads activities and occurrences into state', () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    fake.activities.add(recurring());
    fake.occurrences.add(CareOccurrence(
      id: 'o1',
      activityId: 'a1',
      ownerId: 'u1',
      petId: 'p1',
      dueAt: DateTime(2026, 12, 2, 8),
      status: OccurrenceStatus.pending,
      isExcluded: false,
    ));

    final state = await container.read(scheduleControllerProvider.future);
    expect(state.activities, hasLength(1));
    expect(state.occurrences, hasLength(1));

    final entries = state.entriesFor(DateTime(2026, 12, 2));
    expect(entries, hasLength(1));
    expect(entries.single.activity.title, 'Feeding');
    expect(entries.single.occurrence.dueAt, DateTime(2026, 12, 2, 8));
  });

  test('selected day survives refresh (no snap back to today)', () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    await container.read(scheduleControllerProvider.future);

    container
        .read(scheduleSelectedDayProvider.notifier)
        .select(DateTime(2026, 12, 31));

    await container.read(scheduleControllerProvider.notifier).refresh();

    expect(container.read(scheduleSelectedDayProvider),
        DateTime(2026, 12, 31));
  });

  test('selected day set during the first load still sticks (cold-start '
      'race: previously the tap was swallowed and the finishing load '
      'reset the day to today)', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    // Kick off the initial load but do NOT await it — the user can tap a
    // date while the data is still in flight.
    final pending = container.read(scheduleControllerProvider.future);
    container
        .read(scheduleSelectedDayProvider.notifier)
        .select(DateTime(2026, 12, 31));
    await pending;

    expect(container.read(scheduleSelectedDayProvider),
        DateTime(2026, 12, 31));
  });

  test('launch maintenance materialises recurring templates, not one-time ones',
      () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    fake.activities.add(recurring());
    fake.activities.add(CareActivity(
      id: 'a-one-time',
      ownerId: 'u1',
      petId: 'p1',
      type: CareActivityType.feeding,
      title: 'Single feeding',
      recurrence: Recurrence.none,
      startsAt: DateTime(2026, 12, 20, 8),
      reminderMinutes: ReminderMinutes.atTime,
    ));

    await container.read(scheduleControllerProvider.notifier).syncAfterLaunch();

    expect(fake.materializedIds, contains('a1'));
    expect(fake.materializedIds, isNot(contains('a-one-time')));
  });

  test('launch maintenance completes without throwing when repositories fail',
      () async {
    final localFake = FakeScheduleRepository()
      ..activities.add(recurring())
      ..failWithNetwork = true;
    final container = ProviderContainer(
      overrides: [
        scheduleRepositoryProvider.overrideWithValue(localFake),
        recordsRepositoryProvider.overrideWithValue(FakeRecordsRepository()),
      ],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(scheduleControllerProvider.notifier).syncAfterLaunch(),
      completes,
    );
    expect(localFake.materializedIds, isEmpty);
  });

  test('loads window appointments into state (FR-REC-02 in Scheduler UI)',
      () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    fakeRecords.appointments.add(Appointment(
      id: 'a1',
      ownerId: 'u1',
      petId: 'p1',
      clinicName: 'Paw Clinic',
      appointmentDate: DateTime(2026, 12, 2),
      appointmentTime: '14:30',
      status: AppointmentStatus.upcoming,
    ));

    final state = await container.read(scheduleControllerProvider.future);
    expect(state.appointments, hasLength(1));

    final forDay = state.appointmentsFor(DateTime(2026, 12, 2));
    expect(forDay.single.clinicName, 'Paw Clinic');
    expect(state.appointmentsFor(DateTime(2026, 12, 3)), isEmpty);
    expect(state.appointmentsFor(DateTime(2026, 12, 2), petId: 'other'),
        isEmpty);
  });

  test('unreachable backend falls back to cache and flags fromCache '
      '(FR-OFF-01; paused-project case)', () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    fake.failWithNetwork = true;
    fakeRecords.failWithNetwork = true;
    fake.cachedActivities.add(recurring());
    fake.cachedOccurrences.add(CareOccurrence(
      id: 'o1',
      activityId: 'a1',
      ownerId: 'u1',
      petId: 'p1',
      dueAt: DateTime(2026, 12, 2, 8),
      status: OccurrenceStatus.pending,
      isExcluded: false,
    ));
    fakeRecords.cachedAppointments.add(Appointment(
      id: 'ap1',
      ownerId: 'u1',
      petId: 'p1',
      clinicName: 'Paw Clinic',
      appointmentDate: DateTime(2026, 12, 2),
      status: AppointmentStatus.upcoming,
    ));

    final state = await container.read(scheduleControllerProvider.future);
    expect(state.fromCache, isTrue);
    expect(state.activities, hasLength(1));
    expect(state.occurrences, hasLength(1));
    expect(state.appointments, hasLength(1));

    // A later successful refresh clears the flag (FR-OFF-06).
    fake.failWithNetwork = false;
    fakeRecords.failWithNetwork = false;
    await container.read(scheduleControllerProvider.notifier).refresh();
    final refreshed = await container.read(scheduleControllerProvider.future);
    expect(refreshed.fromCache, isFalse);
  });

  test('genuine load errors still surface as provider errors', () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    fake.failWithStateError = true;

    await expectLater(
      container.read(scheduleControllerProvider.future),
      throwsStateError,
    );
    expect(container.read(scheduleControllerProvider).hasError, isTrue);
  });

  test('network failure with an empty cache surfaces an error, not an '
      'empty day (cold-start race)', () async {
    // A fresh install has no cache: silently showing "Nothing
    // scheduled" here produced the "missing schedules" bug. The error
    // must surface so Riverpod's retry/backoff and the Retry button
    // can recover once auth/network settle.
    final localFake = FakeScheduleRepository()..failWithNetwork = true;
    final localRecords = FakeRecordsRepository()..failWithNetwork = true;

    final container = ProviderContainer(overrides: [
      scheduleRepositoryProvider.overrideWithValue(localFake),
      recordsRepositoryProvider.overrideWithValue(localRecords),
    ]);
    addTearDown(container.dispose);

    await expectLater(
      _waitForError(container),
      completion(isA<SocketException>()),
    );

    // Recovery: the retry succeeds once the backend responds again.
    localFake.failWithNetwork = false;
    localRecords.failWithNetwork = false;
    localFake.activities.add(recurring());
    await container.read(scheduleControllerProvider.notifier).refresh();
    final recovered = await container.read(scheduleControllerProvider.future);
    expect(recovered.activities, hasLength(1));
    expect(recovered.fromCache, isFalse);
  });

  test('appointmentsFor sorts by booked time, time-less anchors at 09:00',
      () async {    final container = makeContainer();
    addTearDown(container.dispose);
    Appointment appt(String id, String? time) => Appointment(
          id: id,
          ownerId: 'u1',
          petId: 'p1',
          clinicName: id,
          appointmentDate: DateTime(2026, 12, 2),
          appointmentTime: time,
          status: AppointmentStatus.upcoming,
        );
    fakeRecords.appointments.addAll([
      appt('late', '16:00'),
      appt('no-time', null), // anchors at 09:00
      appt('early', '08:15'),
    ]);

    final state = await container.read(scheduleControllerProvider.future);
    final ordered = state
        .appointmentsFor(DateTime(2026, 12, 2))
        .map((a) => a.id)
        .toList();
    expect(ordered, ['early', 'no-time', 'late']);
  });

  test('entriesFor filters by status (FR-SCH-11)', () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    fake.activities.add(recurring());
    final day = DateTime(2026, 12, 16);
    fake.occurrences.addAll([
      occurrence('o1', DateTime(2026, 12, 16, 8)),
      occurrence('o2', DateTime(2026, 12, 16, 9)),
      occurrence('o3', DateTime(2026, 12, 16, 10)),
    ]);
    fake.occurrences[1] =
        fake.occurrences[1].copyWith(status: OccurrenceStatus.completed);
    fake.occurrences[2] =
        fake.occurrences[2].copyWith(status: OccurrenceStatus.missed);

    final state = await container.read(scheduleControllerProvider.future);
    expect(state.entriesFor(day), hasLength(3));
    expect(state.entriesFor(day, status: OccurrenceStatus.pending),
        hasLength(1));
    expect(state.entriesFor(day, status: OccurrenceStatus.completed),
        hasLength(1));
    expect(state.entriesFor(day, status: OccurrenceStatus.missed),
        hasLength(1));
    // Pet filter still composes with the status filter (FR-SCH-10/11).
    expect(
        state.entriesFor(day,
            petId: 'p1', status: OccurrenceStatus.pending),
        hasLength(1));
    expect(
        state.entriesFor(day,
            petId: 'other', status: OccurrenceStatus.pending),
        isEmpty);
  });

  test('history entries parse the FR-NOT-05 deep-link fields', () {
    final entry = NotificationHistoryEntry.fromJson(const {
      'id': 'h1',
      'title': 'Time for Bath',
      'message': 'Mochi · Bath',
      'created_at': '2026-12-16T12:00:00Z',
      'related_type': 'care_occurrence',
      'related_id': 'o1',
    });

    expect(entry.relatedType, 'care_occurrence');
    expect(entry.relatedId, 'o1');
    // Rows written before the columns existed parse as null.
    final legacy = NotificationHistoryEntry.fromJson(const {
      'id': 'h2',
      'title': 't',
      'message': 'm',
      'created_at': '2026-12-16T12:00:00Z',
    });
    expect(legacy.relatedType, isNull);
    expect(legacy.relatedId, isNull);
  });

  test('schedule pet list mirrors the profile list (stale-cache fix for '
      '"No pets yet" after adding one)', () async {
    final profileFake = FakeProfilePetsRepository()
      ..pets = [
        const Pet(
          id: 'p1',
          ownerId: 'u1',
          name: 'Test',
          species: 'Dog',
        ),
      ];
    final container = ProviderContainer(overrides: [
      profile.petsRepositoryProvider.overrideWithValue(profileFake),
    ]);
    addTearDown(container.dispose);

    final summaries = await container.read(petsProvider.future);
    expect(summaries, hasLength(1));
    expect(summaries.single.name, 'Test');
  });

  test('create delegates to the repository and refreshes', () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    final notifier = container.read(scheduleControllerProvider.notifier);
    await container.read(scheduleControllerProvider.future);

    final error = await notifier.create(
      petId: 'p1',
      type: CareActivityType.exerciseWalking,
      title: 'Walk',
      recurrence: Recurrence.daily,
      startsAt: DateTime(2026, 12, 3, 18),
      reminderMinutes: ReminderMinutes.atTime,
    );
    expect(error, isNull);
    expect(fake.createdCount, 1);
  });

  test('createForPets creates one independent activity per pet', () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    final notifier = container.read(scheduleControllerProvider.notifier);
    await container.read(scheduleControllerProvider.future);

    final error = await notifier.createForPets(
      petIds: const ['p1', 'p2'],
      type: CareActivityType.feeding,
      title: 'Breakfast',
      recurrence: Recurrence.daily,
      startsAt: DateTime(2026, 12, 16, 7, 30),
      reminderMinutes: ReminderMinutes.tenBefore,
    );
    expect(error, isNull);
    expect(fake.createdCount, 2);
  });

  test('createForPets stops at the first failure and reports it', () async {
    final throwing = _ThrowingRepository();
    final container = ProviderContainer(overrides: [
      scheduleRepositoryProvider.overrideWithValue(throwing),
      recordsRepositoryProvider.overrideWithValue(FakeRecordsRepository()),
    ]);
    addTearDown(container.dispose);
    final notifier = container.read(scheduleControllerProvider.notifier);
    await container.read(scheduleControllerProvider.future);

    final error = await notifier.createForPets(
      petIds: const ['p1', 'p2'],
      type: CareActivityType.feeding,
      title: 'Breakfast',
      recurrence: Recurrence.none,
      startsAt: DateTime(2026, 12, 16, 7, 30),
      reminderMinutes: ReminderMinutes.atTime,
    );
    expect(error, contains('boom'));
  });

  test('markStatus records Completed (FR-SCH-06)', () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    final notifier = container.read(scheduleControllerProvider.notifier);
    await container.read(scheduleControllerProvider.future);

    final error = await notifier.markStatus(
      occurrence: CareOccurrence(
        id: 'o1',
        activityId: 'a1',
        ownerId: 'u1',
        petId: 'p1',
        dueAt: DateTime(2026, 12, 2, 8),
        status: OccurrenceStatus.pending,
        isExcluded: false,
      ),
      status: OccurrenceStatus.completed,
    );
    expect(error, isNull);
    expect(fake.marks.single.$2, OccurrenceStatus.completed);
  });

  test('edit with this-and-future scope applies a split plan (FR-SCH-12)',
      () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    final notifier = container.read(scheduleControllerProvider.notifier);
    await container.read(scheduleControllerProvider.future);

    final original = recurring();
    final error = await notifier.edit(
      original: original,
      edited: original.copyWith(title: 'Evening feeding'),
      scope: EditScope.thisAndFuture,
      pivotDueAt: DateTime(2026, 12, 10, 8),
    );
    expect(error, isNull);
    expect(fake.plans.single, isA<SplitTemplate>());
  });

  test('repository errors surface as user messages, not crashes', () async {
    final throwing = _ThrowingRepository();
    final container = ProviderContainer(overrides: [
      scheduleRepositoryProvider.overrideWithValue(throwing),
      recordsRepositoryProvider.overrideWithValue(FakeRecordsRepository()),
    ]);
    addTearDown(container.dispose);
    final notifier = container.read(scheduleControllerProvider.notifier);
    await container.read(scheduleControllerProvider.future);

    final error = await notifier.create(
      petId: 'p1',
      type: CareActivityType.feeding,
      title: 'X',
      recurrence: Recurrence.none,
      startsAt: DateTime(2026, 12, 3),
      reminderMinutes: ReminderMinutes.atTime,
    );
    expect(error, contains('boom'));
    expect(container.read(scheduleControllerProvider).hasValue, isTrue);
  });
}

class _ThrowingRepository extends FakeScheduleRepository {
  @override
  Future<CareActivity> createActivity({
    required String petId,
    required CareActivityType type,
    required String title,
    required Recurrence recurrence,
    required DateTime startsAt,
    required ReminderMinutes reminderMinutes,
    String? customType,
    String? medicationName,
    String? notes,
  }) async =>
      throw StateError('boom'); // e.g. FR-OFF-02 offline guard
}

/// Riverpod 3 retries retryable errors with backoff, so the error
/// state settles asynchronously. Poll for it instead of awaiting
/// `.future` (which stays pending across retries).
Future<Object> _waitForError(ProviderContainer container) async {
  for (var i = 0; i < 100; i++) {
    final state = container.read(scheduleControllerProvider);
    if (state.hasError) return state.error!;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  fail('expected an error state within 5 seconds');
}
