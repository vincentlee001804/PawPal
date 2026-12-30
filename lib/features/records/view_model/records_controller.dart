import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/network/error_message.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/schedule/data/reminder_scheduler.dart';
import 'package:pawpal/features/schedule/view_model/schedule_controller.dart';

/// State for the records screen: both lists, newest first (FR-REC-04/08).
class RecordsState {
  const RecordsState({
    required this.appointments,
    required this.vaccinations,
  });

  final List<Appointment> appointments;
  final List<VaccinationRecord> vaccinations;

  RecordsState copyWith({
    List<Appointment>? appointments,
    List<VaccinationRecord>? vaccinations,
  }) =>
      RecordsState(
        appointments: appointments ?? this.appointments,
        vaccinations: vaccinations ?? this.vaccinations,
      );
}

final recordsControllerProvider =
    AsyncNotifierProvider<RecordsController, RecordsState>(
        RecordsController.new);

/// Pet-scoped vaccination page for a pet's Medical & Vaccines tab. Fetches by
/// petId in SQL (rather than filtering the global newest 20 in memory), with
/// repository offline cache fallback so offline visits never spin forever.
final petVaccinationsProvider = FutureProvider.autoDispose
    .family<List<VaccinationRecord>, (String petId, int limit)>(
        (ref, key) => ref
            .watch(recordsRepositoryProvider)
            .fetchVaccinations(petId: key.$1, limit: key.$2));

class RecordsController extends AsyncNotifier<RecordsState> {
  RecordsRepository get _repo => ref.read(recordsRepositoryProvider);

  @override
  Future<RecordsState> build() async => RecordsState(
        appointments: await _repo.fetchAppointments(),
        vaccinations: await _repo.fetchVaccinations(),
      );

  Future<void> refresh() async {
    final previous = state.value;
    if (previous != null) {
      // Refresh in place so lists do not flash a full spinner or lose scroll.
      final next = await AsyncValue.guard(build);
      state = next.hasError ? AsyncData(previous) : next;
    } else {
      state = const AsyncLoading();
      state = await AsyncValue.guard(build);
    }
    ref.invalidate(petVaccinationsProvider);
  }

  /// Loads the next page of older appointments (FR-REC-05).
  Future<void> loadMoreAppointments() async {
    final current = state.value;
    if (current == null) return;
    final more = await _repo.fetchAppointments(
        offset: current.appointments.length);
    if (more.isNotEmpty) {
      state = AsyncData(current.copyWith(
          appointments: [...current.appointments, ...more]));
    }
  }

  /// Loads the next page of older vaccinations (FR-REC-08).
  Future<void> loadMoreVaccinations() async {
    final current = state.value;
    if (current == null) return;
    final more = await _repo.fetchVaccinations(
        offset: current.vaccinations.length);
    if (more.isNotEmpty) {
      state = AsyncData(current.copyWith(
          vaccinations: [...current.vaccinations, ...more]));
    }
  }

  Future<String?> createAppointment({
    required String petId,
    required String clinicName,
    required DateTime appointmentDate,
    String? appointmentTime,
    String? purpose,
  }) =>
      _guardAppointment(() => _repo.createAppointment(
            petId: petId,
            clinicName: clinicName,
            appointmentDate: appointmentDate,
            appointmentTime: appointmentTime,
            purpose: purpose,
          ));

  Future<String?> updateAppointment(Appointment appointment) =>
      _guardAppointment(() => _repo.updateAppointment(appointment));

  Future<String?> deleteAppointment(String id) =>
      _guardAppointment(() => _repo.deleteAppointment(id));

  /// Appointment mutations also refresh the Scheduler, which surfaces
  /// appointments in its day list (FR-REC-02 in the FR-SCH UI).
  Future<String?> _guardAppointment(Future<dynamic> Function() action) async {
    final error = await _guard(action);
    if (error == null) ref.invalidate(scheduleControllerProvider);
    return error;
  }

  Future<String?> createVaccination(VaccinationRecord record) =>
      _guard(() => _repo.createVaccination(record));

  Future<String?> updateVaccination(VaccinationRecord record) =>
      _guard(() => _repo.updateVaccination(record));

  Future<String?> deleteVaccination(String id) =>
      _guard(() => _repo.deleteVaccination(id));

  Future<String?> _guard(Future<dynamic> Function() action) async {
    try {
      await action();
    } catch (e) {
      return cleanErrorMessage(e);
    }
    // Refresh visible lists promptly so save/delete forms pop right away;
    // reschedule reminders best-effort in background (FR-REC-10).
    await refresh();
    unawaited(_backgroundReminderResync());
    return null;
  }

  Future<void> _backgroundReminderResync() async {
    try {
      await ref.read(reminderSchedulerProvider).resyncAll();
    } catch (_) {}
  }
}

/// Attachments for one record (FR-FILE-08).
final recordAttachmentsProvider = FutureProvider.autoDispose
    .family<List<RecordAttachment>, (RecordType, String)>((ref, key) =>
        ref.watch(recordsRepositoryProvider).fetchAttachments(
            recordType: key.$1, recordId: key.$2));

/// Upload/remove helpers for the attachment section.
class AttachmentActions {
  AttachmentActions(this._ref);
  final Ref _ref;

  Future<String?> upload({
    required RecordType recordType,
    required String recordId,
    required String sourcePath,
    required String fileName,
    required String mimeType,
  }) async {
    try {
      await _ref.read(recordsRepositoryProvider).uploadAttachment(
            recordType: recordType,
            recordId: recordId,
            sourcePath: sourcePath,
            fileName: fileName,
            mimeType: mimeType,
          );
      _ref.invalidate(recordAttachmentsProvider((recordType, recordId)));
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '').replaceFirst(
          'StateError: ', '');
    }
  }

  Future<String?> remove(RecordAttachment attachment) async {
    try {
      await _ref.read(recordsRepositoryProvider).deleteAttachment(attachment);
      _ref.invalidate(recordAttachmentsProvider(
          (attachment.recordType, attachment.recordId)));
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '').replaceFirst(
          'StateError: ', '');
    }
  }
}

final attachmentActionsProvider =
    Provider<AttachmentActions>((ref) => AttachmentActions(ref));
