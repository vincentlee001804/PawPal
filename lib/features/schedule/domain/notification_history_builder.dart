import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';

/// Pure mapping from reminder-bearing records to notification-history rows
/// (FR-NOT-04/05, FR-REC-06/09). Uses the reminder's actual alert time as
/// created_at — never the sync wall-clock time — so backfilling old occurrences
/// never makes them look like brand-new notifications.
abstract final class NotificationHistoryBuilder {
  static const retentionWindow = Duration(days: 30);

  /// Matches RecordReminderSpecBuilder.appointmentLead (60 min before anchor).
  static const appointmentLead = Duration(minutes: 60);

  static List<Map<String, dynamic>> buildRows({
    required String accountId,
    required List<CareActivity> activities,
    required List<CareOccurrence> occurrences,
    required List<Appointment> appointments,
    required List<VaccinationRecord> vaccinations,
    required Map<String, String> petNames,
    required DateTime now,
  }) {
    final nowUtc = now.toUtc();
    final cutoffUtc = now.subtract(retentionWindow).toUtc();
    final activityById = {for (final a in activities) a.id: a};
    final rows = <Map<String, dynamic>>[];

    for (final occurrence in occurrences) {
      if (occurrence.isExcluded) continue;
      final activity = activityById[occurrence.activityId];
      if (activity == null) continue;
      final dueUtc = occurrence.dueAt.toUtc();
      if (dueUtc.isAfter(nowUtc)) continue;
      final alertAt = dueUtc.subtract(
        Duration(minutes: activity.reminderMinutes.minutes),
      );
      if (alertAt.isBefore(cutoffUtc) || alertAt.isAfter(nowUtc)) continue;
      final petName = petNames[activity.petId] ?? 'Your pet';
      rows.add({
        'owner_id': accountId,
        'title': '$petName · ${activity.title}',
        'message': activity.type == CareActivityType.medication
            ? 'Medication: ${activity.medicationName ?? '—'}'
            : 'Care reminder',
        'related_type': 'care_occurrence',
        'related_id': occurrence.id,
        'created_at': alertAt.toIso8601String(),
      });
    }

    for (final appointment in appointments) {
      if (!appointment.status.isActive) continue;
      final alertAt = appointment.reminderAnchor
          .subtract(appointmentLead)
          .toUtc();
      if (alertAt.isBefore(cutoffUtc) || alertAt.isAfter(nowUtc)) continue;
      final petName = petNames[appointment.petId] ?? 'Your pet';
      rows.add({
        'owner_id': accountId,
        'title': '$petName · Vet appointment',
        'message':
            '${appointment.clinicName}${appointment.purpose != null ? ' — ${appointment.purpose}' : ''}',
        'related_type': 'appointment',
        'related_id': appointment.id,
        'created_at': alertAt.toIso8601String(),
      });
    }

    for (final record in vaccinations) {
      final next = record.nextVaccinationDate;
      if (!record.reminderEnabled || next == null) continue;
      final localAlert = DateTime(
        next.year,
        next.month,
        next.day,
        9,
      ).subtract(Duration(days: record.reminderOffsetDays));
      final alertAt = localAlert.toUtc();
      if (alertAt.isBefore(cutoffUtc) || alertAt.isAfter(nowUtc)) continue;
      final petName = petNames[record.petId] ?? 'Your pet';
      rows.add({
        'owner_id': accountId,
        'title': '$petName · ${record.vaccineName}',
        'message': record.reminderOffsetDays == 0
            ? 'Vaccination is due today'
            : 'Next vaccination in ${record.reminderOffsetDays} day'
                  '${record.reminderOffsetDays == 1 ? '' : 's'}',
        'related_type': 'vaccination',
        'related_id': record.id,
        'created_at': alertAt.toIso8601String(),
      });
    }

    return rows;
  }
}
