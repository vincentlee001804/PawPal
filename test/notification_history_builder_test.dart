import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/domain/notification_history_builder.dart';

void main() {
  final now = DateTime.utc(2026, 12, 29, 12, 36, 45);

  CareActivity activity({
    required String id,
    String title = 'Bath',
    ReminderMinutes reminder = ReminderMinutes.atTime,
    CareActivityType type = CareActivityType.groomingBathing,
  }) => CareActivity(
    id: id,
    ownerId: 'u1',
    petId: 'p1',
    type: type,
    title: title,
    recurrence: Recurrence.none,
    startsAt: DateTime.utc(2026, 12, 1),
    reminderMinutes: reminder,
  );

  CareOccurrence occurrence(
    String id,
    String activityId,
    DateTime dueAt, {
    bool isExcluded = false,
  }) => CareOccurrence(
    id: id,
    activityId: activityId,
    ownerId: 'u1',
    petId: 'p1',
    dueAt: dueAt,
    status: OccurrenceStatus.pending,
    isExcluded: isExcluded,
  );

  test(
    'care history created_at is the reminder alert time, never sync time',
    () {
      final rows = NotificationHistoryBuilder.buildRows(
        accountId: 'u1',
        activities: [activity(id: 'a1', reminder: ReminderMinutes.atTime)],
        occurrences: [occurrence('o1', 'a1', DateTime.utc(2026, 12, 23, 20))],
        appointments: const [],
        vaccinations: const [],
        petNames: const {'p1': 'Buddy 2'},
        now: now,
      );

      expect(rows, hasLength(1));
      expect(
        DateTime.parse(rows.single['created_at'] as String).toUtc(),
        DateTime.utc(2026, 12, 23, 20),
      );
      expect(rows.single['created_at'], isNot(now.toIso8601String()));
      expect(rows.single['related_id'], 'o1');
      expect(rows.single['related_type'], 'care_occurrence');
      expect(rows.single['title'], 'Buddy 2 · Bath');
    },
  );

  test('lead-time offset is applied to history alert timestamp', () {
    final rows = NotificationHistoryBuilder.buildRows(
      accountId: 'u1',
      activities: [activity(id: 'a1', reminder: ReminderMinutes.tenBefore)],
      occurrences: [occurrence('o1', 'a1', DateTime.utc(2026, 12, 29, 10))],
      appointments: const [],
      vaccinations: const [],
      petNames: const {},
      now: now,
    );

    expect(
      DateTime.parse(rows.single['created_at'] as String).toUtc(),
      DateTime.utc(2026, 12, 29, 9, 50),
    );
    expect(rows.single['title'], 'Your pet · Bath');
  });

  test('skips future, excluded and older-than-30-day alerts', () {
    final rows = NotificationHistoryBuilder.buildRows(
      accountId: 'u1',
      activities: [activity(id: 'a1')],
      occurrences: [
        occurrence('future', 'a1', now.add(const Duration(hours: 2))),
        occurrence(
          'excluded',
          'a1',
          now.subtract(const Duration(days: 1)),
          isExcluded: true,
        ),
        occurrence('stale', 'a1', now.subtract(const Duration(days: 31))),
      ],
      appointments: const [],
      vaccinations: const [],
      petNames: const {},
      now: now,
    );

    expect(rows, isEmpty);
  });

  test('appointment reminder alerts create appointment history rows only when '
      'active and already fired', () {
    final active = Appointment(
      id: 'ap1',
      ownerId: 'u1',
      petId: 'p1',
      clinicName: 'Kuching Vet',
      appointmentDate: DateTime.parse('2026-12-20'),
      appointmentTime: '14:00',
      status: AppointmentStatus.confirmed,
      purpose: 'Checkup',
    );
    final cancelled = Appointment(
      id: 'ap2',
      ownerId: 'u1',
      petId: 'p1',
      clinicName: 'Other Vet',
      appointmentDate: DateTime.parse('2026-12-20'),
      appointmentTime: '14:00',
      status: AppointmentStatus.cancelled,
    );
    final future = Appointment(
      id: 'ap3',
      ownerId: 'u1',
      petId: 'p1',
      clinicName: 'Future Vet',
      appointmentDate: DateTime.parse('2026-12-30'),
      appointmentTime: '14:00',
      status: AppointmentStatus.upcoming,
    );

    final rows = NotificationHistoryBuilder.buildRows(
      accountId: 'u1',
      activities: const [],
      occurrences: const [],
      appointments: [active, cancelled, future],
      vaccinations: const [],
      petNames: const {'p1': 'Mochi'},
      now: now,
    );

    expect(rows, hasLength(1));
    expect(rows.single['related_type'], 'appointment');
    expect(rows.single['related_id'], 'ap1');
    expect(rows.single['title'], 'Mochi · Vet appointment');
    final expectedAlert = DateTime(2026, 12, 20, 13).toUtc();
    expect(
      DateTime.parse(rows.single['created_at'] as String).toUtc(),
      expectedAlert,
    );
  });

  test('vaccination reminder alerts create vaccination history rows and skip '
      'disabled reminders', () {
    final enabled = VaccinationRecord(
      id: 'v1',
      ownerId: 'u1',
      petId: 'p1',
      vaccineName: 'DHPP',
      vaccinationDate: DateTime.parse('2026-12-10'),
      nextVaccinationDate: DateTime.parse('2026-12-26'),
      reminderEnabled: true,
      reminderOffsetDays: 3,
    );
    final disabled = VaccinationRecord(
      id: 'v2',
      ownerId: 'u1',
      petId: 'p1',
      vaccineName: 'Rabies',
      vaccinationDate: DateTime.parse('2026-12-10'),
      nextVaccinationDate: DateTime.parse('2026-12-26'),
      reminderEnabled: false,
      reminderOffsetDays: 1,
    );

    final rows = NotificationHistoryBuilder.buildRows(
      accountId: 'u1',
      activities: const [],
      occurrences: const [],
      appointments: const [],
      vaccinations: [enabled, disabled],
      petNames: const {'p1': 'Buddy 2'},
      now: now,
    );

    expect(rows, hasLength(1));
    expect(rows.single['related_type'], 'vaccination');
    expect(rows.single['related_id'], 'v1');
    final expectedAlert = DateTime(2026, 12, 23, 9).toUtc();
    expect(
      DateTime.parse(rows.single['created_at'] as String).toUtc(),
      expectedAlert,
    );
  });
}
