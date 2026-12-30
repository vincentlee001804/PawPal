import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/network/error_message.dart';
import 'package:pawpal/core/network/network_failure.dart';
import 'package:pawpal/core/supabase_provider.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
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
    required this.activities,
    required this.occurrences,
    this.appointments = const [],
    this.fromCache = false,
  });

  final List<CareActivity> activities;
  final List<CareOccurrence> occurrences;

  /// Vet appointments inside the loaded window (FR-REC-02 surfaced in the
  /// Scheduler UI; stored and edited via the records feature).
  final List<Appointment> appointments;

  /// True when the data came from the read-only cache because the backend
  /// was unreachable (offline, or "online" but failing — e.g. a paused
  /// Supabase project). The UI distinguishes this from fresh data
  /// (FR-DASH-06).
  final bool fromCache;

  /// Occurrences due on [day], ascending, joined with their activity.
  /// Optionally filtered by pet (FR-SCH-10) and status (FR-SCH-11).
  List<DayEntry> entriesFor(DateTime day, {String? petId, OccurrenceStatus? status}) {
    final byId = {for (final a in activities) a.id: a};
    final dayStart = DateTime(day.year, day.month, day.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    return occurrences
        .where((o) =>
            !o.dueAt.isBefore(dayStart) &&
            o.dueAt.isBefore(dayEnd) &&
            (petId == null || o.petId == petId) &&
            (status == null || o.status == status))
        .map((o) {
          final activity = byId[o.activityId];
          return activity == null ? null : DayEntry(occurrence: o, activity: activity);
        })
        .whereType<DayEntry>()
        .toList()
      ..sort((a, b) => a.occurrence.dueAt.compareTo(b.occurrence.dueAt));
  }

  /// Appointments on [day], ascending by booked time (time-less appointments
  /// anchor at 09:00, matching their reminder anchor).
  List<Appointment> appointmentsFor(DateTime day, {String? petId}) => appointments
      .where((a) =>
          a.appointmentDate.year == day.year &&
          a.appointmentDate.month == day.month &&
          a.appointmentDate.day == day.day &&
          (petId == null || a.petId == petId))
      .toList()
    ..sort((a, b) => a.reminderAnchor.compareTo(b.reminderAnchor));
}

final scheduleControllerProvider =
    AsyncNotifierProvider<ScheduleController, ScheduleState>(
        ScheduleController.new);

/// Runs once per signed-in shell mount (cold start or fresh login) to extend
/// recurring materialisation, register local alarms with Android and sync
/// notification history using real reminder timestamps (FR-NOT-02/04/05).
final sessionMaintenanceProvider =
    FutureProvider.autoDispose<void>((ref) async {
  await ref.read(scheduleControllerProvider.notifier).syncAfterLaunch();
});

/// The day the Scheduler shows. Lives in its own provider — initialized to
/// today exactly once — so async reloads (refresh, tab-switch invalidation,
/// create/edit/delete) can never snap it back to today, and a tap made while
/// the first load is still in flight sticks instead of being swallowed by
/// AsyncLoading.
final scheduleSelectedDayProvider =
    NotifierProvider<ScheduleSelectedDay, DateTime>(ScheduleSelectedDay.new);

class ScheduleSelectedDay extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void select(DateTime day) {
    final local = day.toLocal();
    state = DateTime(local.year, local.month, local.day);
  }
}

class ScheduleController extends AsyncNotifier<ScheduleState> {
  ScheduleRepository get _repo => ref.read(scheduleRepositoryProvider);
  RecordsRepository get _recordsRepo => ref.read(recordsRepositoryProvider);

  @override
  Future<ScheduleState> build() async {
    await _settleAuth();
    return _load();
  }

  /// Cold-start guard: waits for session restoration before the first fetch.
  Future<void> _settleAuth() =>
      settleInitialAuth(ref.read(supabaseClientProvider));

  Future<ScheduleState> _load() async {
    final now = DateTime.now();
    final window = OccurrenceEngine.defaultWindow(now);
    try {
      final activities = await _repo.fetchActivities();
      final occurrences =
          await _repo.fetchOccurrences(from: window.from, to: window.to);
      final appointments = await _recordsRepo.fetchAppointmentsBetween(
          from: window.from, to: window.to);
      return ScheduleState(
        activities: activities,
        occurrences: occurrences,
        appointments: appointments,
      );
    } catch (e) {
      // connectivity_plus only reports that the device has a network
      // interface; a paused/unreachable Supabase project still looks
      // "online" while every request fails. Fall back to the read-only
      // cache, exactly like a genuine offline read (FR-OFF-01); genuine
      // errors (RLS, schema, …) still surface.
      if (!isNetworkFailure(e)) rethrow;
      final activities = await _repo.fetchCachedActivities();
      final occurrences = await _repo.fetchCachedOccurrences(
          from: window.from, to: window.to);
      final appointments = await _recordsRepo.fetchCachedAppointmentsBetween(
          from: window.from, to: window.to);
      // The fallback only helps when there IS cache. With none (fresh
      // install, cold-start race) silently showing an empty day caused
      // "missing schedules" reports — surface the error instead so
      // Riverpod's retry/backoff and the Retry button can recover.
      if (activities.isEmpty && occurrences.isEmpty && appointments.isEmpty) {
        rethrow;
      }
      return ScheduleState(
        activities: activities,
        occurrences: occurrences,
        appointments: appointments,
        fromCache: true,
      );
    }
  }

  Future<void> refresh({
    bool materialise = true,
    bool heavySync = true,
  }) async {
    if (materialise) await _materialiseRecurring();
    final previous = state.value;
    final next = await AsyncValue.guard(_load);
    // Refresh in place so existing cards stay visible instead of flashing a
    // full-screen spinner on every status/edit reload.
    state = (next.hasError && previous != null) ? AsyncData(previous) : next;
    if (heavySync) await _bestEffortReminderAndHistorySync();
  }

  /// Best-effort post-startup maintenance (online only): extends recurring
  /// occurrence windows, registers local notifications on this device and
  /// syncs notification history. Never throws to callers so a background
  /// maintenance failure cannot break the Home/Scheduler UI.
  Future<void> syncAfterLaunch() async {
    try {
      await _materialiseRecurring();
      await _bestEffortReminderAndHistorySync();
      state = await AsyncValue.guard(_load);
    } catch (_) {}
  }

  /// Repositories enforce online-only writes (materialize checks _offline),
  /// so no direct connectivity-stream read is needed here (keeps failures
  /// caught per template without mounting plugin EventChannels in tests).
  Future<void> _materialiseRecurring() async {
    try {
      final activities = await _repo.fetchActivities();
      for (final activity in activities) {
        if (activity.recurrence == Recurrence.none) continue;
        try {
          await _repo.materialize(activity, DateTime.now());
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<void> _bestEffortReminderAndHistorySync() async {
    try {
      await ref.read(reminderSchedulerProvider).resyncAll();
    } catch (_) {}
    try {
      await ref.read(notificationHistoryProvider).syncFromOccurrences();
      ref.invalidate(notificationHistoryListProvider);
    } catch (_) {}
  }

  /// Selects the day shown by the Scheduler. Delegates to
  /// [scheduleSelectedDayProvider] so the selection survives reloads; kept on
  /// the controller for the notification-history deep link (FR-NOT-05/09).
  void selectDay(DateTime day) =>
      ref.read(scheduleSelectedDayProvider.notifier).select(day);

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

  /// Creates one activity per pet — the schema keeps care_activities
  /// one-pet-per-row (per-pet times/doses stay independent), so a
  /// multi-pet selection fans out into independent rows. Refreshes and
  /// reminder resync happen once at the end, not per pet. Returns the
  /// first error message, or null when every pet was created.
  Future<String?> createForPets({
    required List<String> petIds,
    required CareActivityType type,
    required String title,
    required Recurrence recurrence,
    required DateTime startsAt,
    required ReminderMinutes reminderMinutes,
    String? customType,
    String? medicationName,
    String? notes,
  }) async {
    try {
      for (final petId in petIds) {
        await _repo.createActivity(
          petId: petId,
          type: type,
          title: title,
          recurrence: recurrence,
          startsAt: startsAt,
          reminderMinutes: reminderMinutes,
          customType: customType,
          medicationName: medicationName,
          notes: notes,
        );
      }
    } catch (e) {
      return cleanErrorMessage(e);
    }
    // Keep local reminders in sync once, after every pet was created
    // (FR-NOT-02). Best-effort: failures must not block the UI.
    try {
      await ref.read(reminderSchedulerProvider).resyncAll();
    } catch (_) {}
    await refresh();
    return null;
  }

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
      return cleanErrorMessage(e);
    }
    // Update visible UI state from fresh DB rows right away so status marks
    // and saves do not block 10s+ on a global alarm rebuild. Reminders and
    // history resync best-effort in background (FR-NOT-02, FR-SCH-06).
    await refresh(materialise: false, heavySync: false);
    unawaited(_backgroundSyncRemindersAndHistory());
    return null;
  }

  Future<void> _backgroundSyncRemindersAndHistory() async {
    try {
      await _bestEffortReminderAndHistorySync();
    } catch (_) {}
  }
}
