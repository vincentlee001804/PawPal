import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/network/network_failure.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/schedule/data/schedule_repository.dart';
import 'package:pawpal/features/schedule/domain/occurrence_engine.dart';
import 'package:pawpal/features/schedule/view_model/schedule_controller.dart';

/// Home dashboard ViewModel (NFR-MAINT-01: Riverpod AsyncNotifier over
/// the repository layer). The dashboard is a second view onto the same
/// occurrence window as the Scheduler, so it reuses [ScheduleState] and
/// its day-entry helpers rather than duplicating them.
///
/// Reads share the Scheduler's resilience: on a network-class failure
/// the read-only cache serves the window and the state is flagged
/// fromCache (FR-OFF-01, FR-DASH-06).
final homeControllerProvider =
    AsyncNotifierProvider<HomeController, ScheduleState>(HomeController.new);

class HomeController extends AsyncNotifier<ScheduleState> {
  ScheduleRepository get _repo => ref.read(scheduleRepositoryProvider);
  RecordsRepository get _recordsRepo => ref.read(recordsRepositoryProvider);

  @override
  Future<ScheduleState> build() => _load();

  Future<ScheduleState> _load() async {
    final now = DateTime.now();
    final window = OccurrenceEngine.defaultWindow(now);
    final selectedDay = DateTime(now.year, now.month, now.day);
    try {
      final activities = await _repo.fetchActivities();
      final occurrences =
          await _repo.fetchOccurrences(from: window.from, to: window.to);
      final appointments = await _recordsRepo.fetchAppointmentsBetween(
          from: window.from, to: window.to);
      return ScheduleState(
        selectedDay: selectedDay,
        activities: activities,
        occurrences: occurrences,
        appointments: appointments,
      );
    } catch (e) {
      // Paused/unreachable backend: serve the read-only cache like a
      // genuine offline read (FR-OFF-01); genuine errors still surface.
      if (!isNetworkFailure(e)) rethrow;
      final activities = await _repo.fetchCachedActivities();
      final occurrences = await _repo.fetchCachedOccurrences(
          from: window.from, to: window.to);
      final appointments = await _recordsRepo.fetchCachedAppointmentsBetween(
          from: window.from, to: window.to);
      return ScheduleState(
        selectedDay: selectedDay,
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
  }

  void selectDay(DateTime day) => state = state.whenData(
      (s) => ScheduleState(
            selectedDay: DateTime(day.year, day.month, day.day),
            activities: s.activities,
            occurrences: s.occurrences,
            appointments: s.appointments,
            fromCache: s.fromCache,
          ));
}
