import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/records/data/record_reminder_spec_builder.dart';
import 'package:pawpal/features/records/domain/record_models.dart';

Appointment appointment({
  DateTime? date,
  String? time,
  AppointmentStatus status = AppointmentStatus.upcoming,
}) =>
    Appointment(
      id: 'apt1',
      ownerId: 'u1',
      petId: 'p1',
      clinicName: 'Dr. Aris Paw Clinic',
      appointmentDate: date ?? DateTime(2026, 12, 10),
      appointmentTime: time,
      purpose: 'Annual booster',
      status: status,
    );

VaccinationRecord vaccine({
  DateTime? next,
  bool enabled = true,
  int offset = 7,
}) =>
    VaccinationRecord(
      id: 'vax1',
      ownerId: 'u1',
      petId: 'p1',
      vaccineName: 'Rabies',
      vaccinationDate: DateTime(2026, 12, 1),
      nextVaccinationDate: next ?? DateTime(2026, 12, 20),
      reminderEnabled: enabled,
      reminderOffsetDays: offset,
    );

void main() {
  final now = DateTime(2026, 12, 2, 12);
  const petNames = {'p1': 'Milo'};

  group('RecordReminderSpecBuilder — appointments (FR-REC-06)', () {
    test('fires 60 minutes before the booked time', () {
      final specs = RecordReminderSpecBuilder.buildAppointmentSpecs(
        appointments: [appointment(time: '14:30')],
        petNames: petNames,
        now: now,
      );
      expect(specs, hasLength(1));
      expect(specs.single.scheduledFor, DateTime(2026, 12, 10, 13, 30));
      expect(specs.single.title, 'Milo · Vet appointment');
      expect(specs.single.body, contains('Dr. Aris Paw Clinic'));
      expect(specs.single.body, contains('Annual booster'));
    });

    test('date-only appointments anchor at 09:00', () {
      final specs = RecordReminderSpecBuilder.buildAppointmentSpecs(
        appointments: [appointment()],
        petNames: petNames,
        now: now,
      );
      expect(specs.single.scheduledFor, DateTime(2026, 12, 10, 8));
    });

    test('terminal statuses produce no reminders', () {
      for (final status in [
        AppointmentStatus.completed,
        AppointmentStatus.cancelled,
        AppointmentStatus.missed,
      ]) {
        final specs = RecordReminderSpecBuilder.buildAppointmentSpecs(
          appointments: [appointment(status: status)],
          petNames: petNames,
          now: now,
        );
        expect(specs, isEmpty, reason: status.jsonValue);
      }
    });

    test('past appointments produce no reminders', () {
      final specs = RecordReminderSpecBuilder.buildAppointmentSpecs(
        appointments: [appointment(date: DateTime(2026, 12, 1))],
        petNames: petNames,
        now: now,
      );
      expect(specs, isEmpty);
    });
  });

  group('RecordReminderSpecBuilder — vaccinations (FR-REC-09)', () {
    test('fires at 09:00 on the offset day', () {
      final specs = RecordReminderSpecBuilder.buildVaccineSpecs(
        records: [vaccine(next: DateTime(2026, 12, 20), offset: 3)],
        petNames: petNames,
        now: now,
      );
      expect(specs, hasLength(1));
      expect(specs.single.scheduledFor, DateTime(2026, 12, 17, 9));
      expect(specs.single.title, 'Milo · Rabies');
      expect(specs.single.body, contains('3 days'));
    });

    test('offset 0 fires on the date itself', () {
      final specs = RecordReminderSpecBuilder.buildVaccineSpecs(
        records: [vaccine(next: DateTime(2026, 12, 20), offset: 0)],
        petNames: petNames,
        now: now,
      );
      expect(specs.single.scheduledFor, DateTime(2026, 12, 20, 9));
      expect(specs.single.body, contains('due today'));
    });

    test('disabled reminders produce nothing', () {
      final specs = RecordReminderSpecBuilder.buildVaccineSpecs(
        records: [vaccine(enabled: false)],
        petNames: petNames,
        now: now,
      );
      expect(specs, isEmpty);
    });

    test('records without a next date produce nothing', () {
      final specs = RecordReminderSpecBuilder.buildVaccineSpecs(
        records: [
          VaccinationRecord(
            id: 'vax2',
            ownerId: 'u1',
            petId: 'p1',
            vaccineName: 'Rabies',
            vaccinationDate: DateTime(2026, 12, 1),
            reminderEnabled: true,
            reminderOffsetDays: 7,
          ),
        ],
        petNames: petNames,
        now: now,
      );
      expect(specs, isEmpty);
    });
  });
}
