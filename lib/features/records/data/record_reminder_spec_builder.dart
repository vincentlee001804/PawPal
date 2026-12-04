import 'package:pawpal/core/notifications/notification_service.dart';
import 'package:pawpal/features/records/domain/record_models.dart';

/// Reminder specs for appointments (FR-REC-06) and vaccinations
/// (FR-REC-09/10). Pure and device-free for tests.
///
/// Team decisions (2026-12-04): appointments remind 60 minutes before the
/// booked time (09:00 anchor when only a date exists); vaccine reminders
/// fire at 09:00 local on the chosen offset day. User-configurable timings
/// are a future enhancement.
abstract final class RecordReminderSpecBuilder {
  static const appointmentLead = Duration(minutes: 60);

  static List<ReminderSpec> buildAppointmentSpecs({
    required List<Appointment> appointments,
    required Map<String, String> petNames,
    required DateTime now,
  }) {
    final specs = <ReminderSpec>[];
    for (final appointment in appointments) {
      if (!appointment.status.isActive) continue; // completed/cancelled/missed
      final scheduledFor =
          appointment.reminderAnchor.subtract(appointmentLead);
      if (scheduledFor.isBefore(now)) continue;
      final petName = petNames[appointment.petId] ?? 'Your pet';
      specs.add(ReminderSpec(
        id: NotificationService.stableId(
            'appointment|${appointment.id}|${appointment.reminderAnchor.toIso8601String()}'),
        title: '$petName · Vet appointment',
        body: '${appointment.clinicName}'
            '${appointment.purpose != null ? ' — ${appointment.purpose}' : ''}',
        scheduledFor: scheduledFor,
        payload: 'appointment|${appointment.id}',
      ));
    }
    return specs;
  }

  static List<ReminderSpec> buildVaccineSpecs({
    required List<VaccinationRecord> records,
    required Map<String, String> petNames,
    required DateTime now,
  }) {
    final specs = <ReminderSpec>[];
    for (final record in records) {
      final next = record.nextVaccinationDate;
      if (!record.reminderEnabled || next == null) continue;
      final scheduledFor = DateTime(next.year, next.month, next.day, 9)
          .subtract(Duration(days: record.reminderOffsetDays));
      if (scheduledFor.isBefore(now)) continue;
      final petName = petNames[record.petId] ?? 'Your pet';
      specs.add(ReminderSpec(
        id: NotificationService.stableId(
            'vaccine|${record.id}|${next.toIso8601String()}'),
        title: '$petName · ${record.vaccineName}',
        body: record.reminderOffsetDays == 0
            ? 'Vaccination is due today'
            : 'Next vaccination in ${record.reminderOffsetDays} day'
                '${record.reminderOffsetDays == 1 ? '' : 's'}',
        scheduledFor: scheduledFor,
        payload: 'vaccination|${record.id}',
      ));
    }
    return specs;
  }
}
