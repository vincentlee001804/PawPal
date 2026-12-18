import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The day the Home dashboard shows. The *data* is not duplicated here:
/// Home is a second view onto [scheduleControllerProvider]'s state, so
/// any edit made in the Scheduler is reflected on Home automatically
/// (one source of truth, NFR-MAINT-01).
final homeSelectedDayProvider =
    NotifierProvider<HomeSelectedDay, DateTime>(HomeSelectedDay.new);

class HomeSelectedDay extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void select(DateTime day) =>
      state = DateTime(day.year, day.month, day.day);
}

/// Optional pet filter for the Home dashboard (null = all pets).
final homeSelectedPetIdProvider =
    NotifierProvider<HomeSelectedPetId, String?>(HomeSelectedPetId.new);

class HomeSelectedPetId extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? petId) => state = petId;
}
