import 'dart:async' show unawaited;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/supabase_provider.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/schedule/data/reminder_scheduler.dart';

/// Provider for the list of pets owned by the current user.
final petsListProvider = FutureProvider<List<Pet>>((ref) async {
  await settleInitialAuth(ref.watch(supabaseClientProvider));
  final repo = ref.watch(petsRepositoryProvider);
  return repo.fetchPets();
});

final profileControllerProvider =
    AsyncNotifierProvider<ProfileController, void>(ProfileController.new);

class ProfileController extends AsyncNotifier<void> {
  PetsRepository get _repo => ref.read(petsRepositoryProvider);

  @override
  Future<void> build() async {}

  Future<String?> addPet(
    Pet pet, {
    Uint8List? photoBytes,
    String? photoMimeType,
  }) async {
    state = const AsyncLoading();
    try {
      await _repo.createPet(
        pet,
        photoBytes: photoBytes,
        photoMimeType: photoMimeType,
      );
      ref.invalidate(petsListProvider);
      state = const AsyncData(null);
      return null;
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '').replaceFirst('StateError: ', '');
      state = AsyncError(e, StackTrace.current);
      return msg;
    }
  }

  Future<String?> updatePet(
    Pet pet, {
    Uint8List? photoBytes,
    String? photoMimeType,
    bool removePhoto = false,
  }) async {
    state = const AsyncLoading();
    try {
      await _repo.updatePet(
        pet,
        photoBytes: photoBytes,
        photoMimeType: photoMimeType,
        removePhoto: removePhoto,
      );
      ref.invalidate(petsListProvider);
      state = const AsyncData(null);
      return null;
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '').replaceFirst('StateError: ', '');
      state = AsyncError(e, StackTrace.current);
      return msg;
    }
  }

  Future<void> _resyncRemindersBestEffort() async {
    try {
      await ref.read(reminderSchedulerProvider).resyncAll();
    } catch (_) {}
  }

  Future<String?> deletePet(String petId) async {
    state = const AsyncLoading();
    try {
      await _repo.deletePet(petId);
      ref.invalidate(petsListProvider);
      state = const AsyncData(null);
      // Resync local alarms in background so deleted pet's reminders (and
      // cascaded record reminders) are removed from Android (FR-PET-10).
      unawaited(_resyncRemindersBestEffort());
      return null;
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '').replaceFirst('StateError: ', '');
      state = AsyncError(e, StackTrace.current);
      return msg;
    }
  }
}
