import 'package:pawpal/core/notifications/notification_service.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';

/// Pure mapping from activities + occurrences to reminder specs
/// (FR-NOT-02, FR-NOT-07/08, FR-SCH-14). Tested without a device.
abstract final class ReminderSpecBuilder {
  /// Upper bound per activity so a never-ending recurrence cannot create
  /// unlimited alarms (hardware-limitations constraint).
  static const perActivityCap = 60;

  /// Builds specs for one activity. [petName] is required so alerts can name
  /// the pet (FR-NOT-07/08). Occurrences are filtered to pending,
  /// non-excluded, future-or-imminent instances; [now] anchors the window.
  static List<ReminderSpec> build({
    required CareActivity activity,
    required List<CareOccurrence> occurrences,
    required String petName,
    required DateTime now,
  }) {
    final specs = <ReminderSpec>[];
    final candidates = occurrences
        .where((o) =>
            o.activityId == activity.id &&
            !o.isExcluded &&
            o.status == OccurrenceStatus.pending &&
            !o.dueAt.isBefore(now))
        .toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));

    for (final occurrence in candidates.take(perActivityCap)) {
      final scheduledFor = occurrence.dueAt
          .subtract(Duration(minutes: activity.reminderMinutes.minutes));
      // The reminder anchor may already have passed for the next
      // occurrence (e.g. resyncing at 13:02 for a 12:45 due time).
      // zonedSchedule REJECTS past dates, so skip rather than poison the
      // whole batch — and there is nothing left to remind about anyway.
      if (scheduledFor.isBefore(now)) continue;
      final (title, body) = switch (activity.type) {
        CareActivityType.medication => (
            '$petName · ${activity.title}',
            'Medication: ${activity.medicationName ?? '—'}'
                '${activity.notes != null ? '\n${activity.notes}' : ''}',
          ),
        _ => (
            '$petName · ${activity.title}',
            'Scheduled ${timeLabel(occurrence.dueAt)}'
                '${activity.notes != null ? ' — ${activity.notes}' : ''}',
          ),
      };
      specs.add(ReminderSpec(
        id: NotificationService.stableId(
            'activity|${activity.id}|${occurrence.dueAt.toIso8601String()}'),
        title: title,
        body: body,
        scheduledFor: scheduledFor,
        payload:
            'occurrence|${activity.id}|${occurrence.dueAt.toIso8601String()}',
      ));
    }
    return specs;
  }

  static String timeLabel(DateTime d) {
    // Local components: d may carry a UTC flag from JSON parsing (see
    // OccurrenceTile._timeLabel).
    final local = d.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
