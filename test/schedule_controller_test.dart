import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/schedule/data/schedule_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/domain/recurrence_scope_planner.dart';
import 'package:pawpal/features/schedule/view_model/schedule_controller.dart';

class FakeScheduleRepository extends ScheduleRepository {
  FakeScheduleRepository() : super.dummy();

  final List<CareActivity> activities = [];
  final List<CareOccurrence> occurrences = [];
  final List<RecurrenceEditPlan> plans = [];
  final marks = <(String, OccurrenceStatus)>[];
  var createdCount = 0;

  @override
  Future<List<CareActivity>> fetchActivities({String? petId}) async => activities;

  @override
  Future<List<CareOccurrence>> fetchOccurrences({
    required DateTime from,
    required DateTime to,
    String? petId,
  }) async =>
      occurrences;

  @override
  Future<void> materialize(CareActivity activity, DateTime now) async {}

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

  @override
  Future<List<Appointment>> fetchAppointmentsBetween({
    required DateTime from,
    required DateTime to,
  }) async =>
      appointments;
}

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

  test('appointmentsFor sorts by booked time, time-less anchors at 09:00',
      () async {
    final container = makeContainer();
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
