import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/features/schedule/data/notification_history_repository.dart';
import 'package:pawpal/features/schedule/data/reminder_scheduler.dart';
import 'package:pawpal/features/schedule/data/schedule_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/domain/occurrence_engine.dart';
import 'package:pawpal/features/schedule/domain/recurrence_scope_planner.dart';

/// One concrete due instance joined with its activity template — the unit
/// the schedule UI renders.
class DayEntry {
  const DayEntry({required this.occurrence, required this.activity});

  final CareOccurrence occurrence;
  final CareActivity activity;
}

class ScheduleState {
  const ScheduleState({
    required this.selectedDay,
    required this.activities,
    required this.occurrences,
  });

  final DateTime selectedDay;
  final List<CareActivity> activities;
  final List<CareOccurrence> occurrences;

  /// Occurrences due on [day], ascending, joined with their activity.
  List<DayEntry> entriesFor(DateTime day, {String? petId}) {
    final byId = {for (final a in activities) a.id: a};
    final dayStart = DateTime(day.year, day.month, day.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    return occurrences
        .where((o) =>
            !o.dueAt.isBefore(dayStart) &&
            o.dueAt.isBefore(dayEnd) &&
            (petId == null || o.petId == petId))
        .map((o) {
          final activity = byId[o.activityId];
          return activity == null ? null : DayEntry(occurrence: o, activity: activity);
        })
        .whereType<DayEntry>()
        .toList()
      ..sort((a, b) => a.occurrence.dueAt.compareTo(b.occurrence.dueAt));
  }
}

final scheduleControllerProvider =
    AsyncNotifierProvider<ScheduleController, ScheduleState>(
        ScheduleController.new);

class ScheduleController extends AsyncNotifier<ScheduleState> {
  ScheduleRepository get _repo => ref.read(scheduleRepositoryProvider);

  @override
  Future<ScheduleState> build() => _load();

  Future<ScheduleState> _load() async {
    final now = DateTime.now();
    final window = OccurrenceEngine.defaultWindow(now);
    final activities = await _repo.fetchActivities();
    final occurrences =
        await _repo.fetchOccurrences(from: window.from, to: window.to);
    return ScheduleState(
      selectedDay: DateTime(now.year, now.month, now.day),
      activities: activities,
      occurrences: occurrences,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
    // Best-effort history sync (FR-NOT-05); never blocks the UI.
    try {
      await ref.read(notificationHistoryProvider).syncFromOccurrences();
      ref.invalidate(notificationHistoryListProvider);
    } catch (_) {}
  }

  void selectDay(DateTime day) => state = state.whenData(
      (s) => ScheduleState(
            selectedDay: DateTime(day.year, day.month, day.day),
            activities: s.activities,
            occurrences: s.occurrences,
          ));

  /// Returns an error message to show, or null on success.
  Future<String?> create({
    required String petId,
    required CareActivityType type,
    required String title,
    required Recurrence recurrence,
    required DateTime startsAt,
    required ReminderMinutes reminderMinutes,
    String? customType,
    String? medicationName,
    String? notes,
  }) =>
      _guard(() => _repo.createActivity(
            petId: petId,
            type: type,
            title: title,
            recurrence: recurrence,
            startsAt: startsAt,
            reminderMinutes: reminderMinutes,
            customType: customType,
            medicationName: medicationName,
            notes: notes,
          ));

  /// Returns an error message to show, or null on success (FR-SCH-12).
  Future<String?> edit({
    required CareActivity original,
    required CareActivity edited,
    required EditScope scope,
    required DateTime pivotDueAt,
  }) =>
      _guard(() => _repo.applyPlan(RecurrenceScopePlanner.plan(
            scope: scope,
            activity: original,
            pivotDueAt: pivotDueAt,
            edited: edited,
          )));

  /// Returns an error message to show, or null on success (FR-SCH-13).
  Future<String?> delete({
    required CareActivity activity,
    required EditScope scope,
    required DateTime pivotDueAt,
  }) =>
      _guard(() => _repo.applyPlan(RecurrenceScopePlanner.plan(
            scope: scope,
            activity: activity,
            pivotDueAt: pivotDueAt,
          )));

  /// Returns an error message to show, or null on success (FR-SCH-06).
  Future<String?> markStatus({
    required CareOccurrence occurrence,
    required OccurrenceStatus status,
  }) =>
      _guard(() => _repo.markOccurrence(
            activityId: occurrence.activityId,
            dueAt: occurrence.dueAt,
            status: status,
          ));

  Future<String?> _guard(Future<dynamic> Function() action) async {
    try {
      await action();
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '').replaceFirst(
          'StateError: ', '');
    }
    // Keep local reminders in sync with what just changed (FR-NOT-02).
    // Best-effort: notification failures must not block the schedule UI.
    try {
      await ref.read(reminderSchedulerProvider).resyncAll();
    } catch (_) {}
    await refresh();
    return null;
  }
}
