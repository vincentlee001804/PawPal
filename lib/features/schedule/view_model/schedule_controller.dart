import 'package:flutter_riverpod/flutter_riverpod.dart';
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
    required this.selectedDay,
    required this.activities,
    required this.occurrences,
    this.appointments = const [],
    this.fromCache = false,
  });

  final DateTime selectedDay;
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

class ScheduleController extends AsyncNotifier<ScheduleState> {
  ScheduleRepository get _repo => ref.read(scheduleRepositoryProvider);
  RecordsRepository get _recordsRepo => ref.read(recordsRepositoryProvider);

  @override
  Future<ScheduleState> build() async {
    await _settleAuth();
    return _load();
  }

  /// Cold-start guard: the router's session gate can pass while gotrue
  /// is still restoring/refreshing the persisted session, and the first
  /// fetch would then fail auth ("Not signed in") or burn a transient
  /// token-refresh failure. Wait briefly for the first auth event so the
  /// initial load doesn't race it; dev mode / signed-out just fall
  /// through and _load surfaces the real state.
  Future<void> _settleAuth() async {
    final client = ref.read(supabaseClientProvider);
    if (client == null || client.auth.currentUser != null) return;
    try {
      await client.auth.onAuthStateChange.first
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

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
        selectedDay: DateTime(now.year, now.month, now.day),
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
        selectedDay: DateTime(now.year, now.month, now.day),
        activities: activities,
        occurrences: occurrences,
        appointments: appointments,
        fromCache: true,
      );
    }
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
            appointments: s.appointments,
            fromCache: s.fromCache,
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
      return e
          .toString()
          .replaceFirst('Exception: ', '')
          .replaceFirst('StateError: ', '');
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
