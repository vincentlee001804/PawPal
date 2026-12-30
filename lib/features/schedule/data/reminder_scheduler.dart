import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/notifications/notification_service.dart';
import 'package:pawpal/core/supabase_provider.dart';
import 'package:pawpal/features/records/data/record_reminder_spec_builder.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/schedule/data/pets_repository.dart';
import 'package:pawpal/features/schedule/data/reminder_spec_builder.dart';
import 'package:pawpal/features/schedule/data/schedule_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User-level switch for daily-care reminders (FR-NOT-03). Stored locally so
/// it works offline; when re-enabled the next resync reschedules everything.
final remindersEnabledProvider =
    AsyncNotifierProvider<RemindersEnabledController, bool>(
        RemindersEnabledController.new);

class RemindersEnabledController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final prefs = await SharedPreferencesAsync().getBool(_key);
    final wanted = prefs ?? true; // default preference is reminders on
    if (!wanted) return false;
    // Effective ON also requires OS notification permission — showing ON
    // when notifications are blocked misleads users (FR-NOT-03).
    return osNotificationsGranted();
  }

  static const _key = 'reminders_enabled';

  // Overridable IO seams so state logic can be unit-tested without plugins.
  Future<bool> osNotificationsGranted() =>
      NotificationService.areNotificationsEnabled();

  Future<void> cancelAllAlarms() => NotificationService.cancelAll();

  Future<void> resyncAlarms() async {
    // Construct directly instead of reading reminderSchedulerProvider:
    // this provider watches remindersEnabledProvider, so reading it here
    // (right after mutating that dependency) trips Riverpod's
    // read-during-rebuild assert. The scheduler still reads the
    // up-to-date flag through its Ref.
    await ReminderScheduler(ref).resyncAll();
  }

  Future<void> setEnabled(bool enabled) async {
    var effective = enabled;
    if (enabled) {
      // Never report reminders ON when the OS notification permission is
      // denied or revoked.
      effective = await osNotificationsGranted();
    }
    final prefs = SharedPreferencesAsync();
    await prefs.setBool(_key, effective);
    state = AsyncData(effective);
    // Start alarm sync immediately without blocking UI feedback on network
    // fetches for all pets/activities/records (hardware constraints).
    final sync = effective ? resyncAlarms() : cancelAllAlarms();
    unawaited(sync.catchError((Object _) {}));
  }

  /// Syncs the switch when returning from Android Settings (user manually
  /// granted/revoked notification permission while app was backgrounded).
  Future<void> refreshFromSystemPermission() async {
    final prefs = await SharedPreferencesAsync().getBool(_key);
    final wanted = prefs ?? false;
    final osGranted = await osNotificationsGranted();
    final next = wanted && osGranted;
    if (next == state.value) return;
    state = AsyncData(next);
    try {
      if (next) {
        await resyncAlarms();
      } else {
        await cancelAllAlarms();
      }
    } catch (_) {}
  }
}

/// Orchestrates local notifications for all care activities. Idempotent:
/// every mutation resyncs, so state always converges (no sticky duplicates).
final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) {
  // Rebuild when the setting flips so callers see current behaviour via read.
  ref.watch(remindersEnabledProvider);
  return ReminderScheduler(ref);
});

class ReminderScheduler {
  ReminderScheduler(this._ref);

  final Ref _ref;

  bool get _enabled => _ref.read(remindersEnabledProvider).value ?? false;

  bool get _active => _enabled && _ref.read(supabaseClientProvider) != null;

  Future<bool> canScheduleExactAlarms() => NotificationService.canScheduleExact();

  Future<bool> requestAlarmPermission() => NotificationService.requestPermission();

  Future<void> scheduleReminder(ReminderSpec spec, {required bool exact}) =>
      NotificationService.schedule(spec, exact: exact);

  Future<void> _scheduleSpecs(List<ReminderSpec> specs) async {
    final exact = await canScheduleExactAlarms();
    for (final spec in specs) {
      // One bad apple must never abort the batch: a spec that fails to
      // schedule (race with its fire time, plugin hiccup) is skipped so
      // the remaining reminders still land.
      try {
        await scheduleReminder(spec, exact: exact);
      } catch (_) {}
    }
  }

  /// Rebuilds the notification schedule from the current activities and
  /// occurrences. Cancels everything first so removed/edited occurrences
  /// never linger. Covers care activities plus appointment and vaccination
  /// reminders (FR-REC-06/09/10 — edits and deletes of records are picked up
  /// by the same idempotent rebuild).
  ///
  /// Android 13+ requires the runtime notification permission; it is asked
  /// here the first time something actually gets scheduled (the system
  /// dialog shows once per install; later calls just report the grant).
  Future<void> resyncAll() async {
    if (!_active) return;
    final repo = _ref.read(scheduleRepositoryProvider);
    final recordsRepo = _ref.read(recordsRepositoryProvider);
    final now = DateTime.now();
    final window = _windowAround(now);
    final activities = await repo.fetchActivities();
    final occurrences =
        await repo.fetchOccurrences(from: window.$1, to: window.$2);
    final pets = await _ref.read(petsRepositoryProvider).fetchPets();
    final petNames = {for (final p in pets) p.id: p.name};
    final appointments =
        await recordsRepo.fetchAppointmentsForReminders();
    final vaccinations =
        await recordsRepo.fetchVaccinationsForReminders();

    final specs = <ReminderSpec>[
      for (final activity in activities)
        ...ReminderSpecBuilder.build(
          activity: activity,
          occurrences: occurrences,
          petName: petNames[activity.petId] ?? 'Your pet',
          now: now,
        ),
      ...RecordReminderSpecBuilder.buildAppointmentSpecs(
          appointments: appointments, petNames: petNames, now: now),
      ...RecordReminderSpecBuilder.buildVaccineSpecs(
          records: vaccinations, petNames: petNames, now: now),
    ];

    if (specs.isNotEmpty) {
      try {
        await requestAlarmPermission();
      } catch (_) {
        // Never let the permission request block scheduling.
      }
    }

    await cancelAllLocalAlarms();
    await _scheduleSpecs(specs);
  }

  /// Cancels all local alarms on logout so a prior account's reminders never
  /// keep firing on a shared device (FR-AUTH-04, FR-NOT-03).
  Future<void> cancelAllLocalAlarms() => NotificationService.cancelAll();

  (DateTime, DateTime) _windowAround(DateTime now) => (
        DateTime(now.year, now.month, now.day)
            .subtract(const Duration(days: 1)),
        DateTime(now.year, now.month, now.day)
            .add(const Duration(days: 60, hours: 23, minutes: 59)),
      );
}
