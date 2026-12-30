import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/records/view_model/records_controller.dart';
import 'package:pawpal/features/schedule/data/schedule_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/view_model/schedule_controller.dart';

class FakeRecordsRepository extends RecordsRepository {
  FakeRecordsRepository() : super(null);

  final appointments = <Appointment>[];
  final vaccinations = <VaccinationRecord>[];
  var createdAppointments = 0;
  var updatedVaccinations = 0;
  var deletedAppointments = 0;

  @override
  Future<List<Appointment>> fetchAppointments(
          {String? petId, int offset = 0, int? limit}) async =>
      appointments;

  var windowFetches = 0;

  @override
  Future<List<Appointment>> fetchAppointmentsBetween({
    required DateTime from,
    required DateTime to,
  }) async {
    windowFetches++;
    return appointments;
  }

  @override
  Future<List<VaccinationRecord>> fetchVaccinations(
          {String? petId, int offset = 0, int? limit}) async =>
      vaccinations;

  @override
  Future<Appointment> createAppointment({
    required String petId,
    required String clinicName,
    required DateTime appointmentDate,
    String? appointmentTime,
    String? purpose,
  }) async {
    createdAppointments++;
    return Appointment(
      id: 'a$createdAppointments',
      ownerId: 'u1',
      petId: petId,
      clinicName: clinicName,
      appointmentDate: appointmentDate,
      status: AppointmentStatus.upcoming,
    );
  }

  @override
  Future<void> updateAppointment(Appointment appointment) async =>
      updatedVaccinations++; // reuse counter naming kept simple

  @override
  Future<void> deleteAppointment(String id) async => deletedAppointments++;

  @override
  Future<VaccinationRecord> createVaccination(VaccinationRecord record) async =>
      record;

  @override
  Future<void> updateVaccination(VaccinationRecord record) async =>
      updatedVaccinations++;

  @override
  Future<void> deleteVaccination(String id) async {}
}

void main() {
  late FakeRecordsRepository fake;

  ProviderContainer makeContainer() {
    fake = FakeRecordsRepository();
    return ProviderContainer(overrides: [
      recordsRepositoryProvider.overrideWithValue(fake),
    ]);
  }

  test('loads appointments and vaccinations into state', () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    fake.appointments.add(Appointment(
      id: 'a1',
      ownerId: 'u1',
      petId: 'p1',
      clinicName: 'Dr. Aris',
      appointmentDate: DateTime(2026, 12, 10),
      status: AppointmentStatus.upcoming,
    ));
    fake.vaccinations.add(VaccinationRecord(
      id: 'v1',
      ownerId: 'u1',
      petId: 'p1',
      vaccineName: 'Rabies',
      vaccinationDate: DateTime(2026, 12, 1),
      reminderEnabled: true,
      reminderOffsetDays: 7,
    ));

    final state = await container.read(recordsControllerProvider.future);
    expect(state.appointments, hasLength(1));
    expect(state.vaccinations, hasLength(1));
  });

  test('create appointment delegates and refreshes (FR-REC-01)', () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    final notifier = container.read(recordsControllerProvider.notifier);
    await container.read(recordsControllerProvider.future);

    final error = await notifier.createAppointment(
      petId: 'p1',
      clinicName: 'Paw Clinic',
      appointmentDate: DateTime(2026, 12, 15),
    );
    expect(error, isNull);
    expect(fake.createdAppointments, 1);
  });

  test('delete appointment delegates (FR-REC-01)', () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    final notifier = container.read(recordsControllerProvider.notifier);
    await container.read(recordsControllerProvider.future);

    final error = await notifier.deleteAppointment('a1');
    expect(error, isNull);
    expect(fake.deletedAppointments, 1);
  });

  test('update vaccination delegates (FR-REC-07)', () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    final notifier = container.read(recordsControllerProvider.notifier);
    await container.read(recordsControllerProvider.future);

    final record = VaccinationRecord(
      id: 'v1',
      ownerId: 'u1',
      petId: 'p1',
      vaccineName: 'Rabies',
      vaccinationDate: DateTime(2026, 12, 1),
      reminderEnabled: true,
      reminderOffsetDays: 3,
    );
    final error = await notifier.updateVaccination(record);
    expect(error, isNull);
    expect(fake.updatedVaccinations, 1);
  });

  test('appointment mutations refresh the Scheduler view (FR-REC-02)',
      () async {
    fake = FakeRecordsRepository();
    final container = ProviderContainer(overrides: [
      recordsRepositoryProvider.overrideWithValue(fake),
      scheduleRepositoryProvider.overrideWithValue(_FakeScheduleRepository()),
    ]);
    addTearDown(container.dispose);
    await container.read(scheduleControllerProvider.future);
    expect(fake.windowFetches, 1);

    final notifier = container.read(recordsControllerProvider.notifier);
    await container.read(recordsControllerProvider.future);
    final error = await notifier.createAppointment(
      petId: 'p1',
      clinicName: 'Paw Clinic',
      appointmentDate: DateTime(2026, 12, 15),
    );
    expect(error, isNull);

    await container.read(scheduleControllerProvider.future);
    expect(fake.windowFetches, greaterThan(1));
  });

  test('repository errors surface as messages', () async {
    final container = ProviderContainer(overrides: [
      recordsRepositoryProvider.overrideWithValue(_ThrowingRepository()),
    ]);
    addTearDown(container.dispose);
    final notifier = container.read(recordsControllerProvider.notifier);
    await container.read(recordsControllerProvider.future);

    final error = await notifier.deleteAppointment('a1');
    expect(error, contains('boom'));
  });
}

class _FakeScheduleRepository extends ScheduleRepository {
  _FakeScheduleRepository() : super.dummy();

  @override
  Future<List<CareActivity>> fetchActivities({String? petId}) async => [];

  @override
  Future<List<CareOccurrence>> fetchOccurrences({
    required DateTime from,
    required DateTime to,
    String? petId,
  }) async =>
      [];

  @override
  Future<void> materialize(CareActivity activity, DateTime now) async {}

  @override
  Future<void> clearLocalCache() async {}
}

class _ThrowingRepository extends FakeRecordsRepository {
  @override
  Future<void> deleteAppointment(String id) async =>
      throw StateError('boom');
}
