import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';

/// Provider for the list of pets owned by the current user.
final petsListProvider = FutureProvider<List<Pet>>((ref) async {
  final repo = ref.watch(petsRepositoryProvider);
  return repo.fetchPets();
});

class SelectedPetIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? id) => state = id;
}

/// Provider for the ID of the pet currently selected in the UI.
final selectedPetIdProvider =
    NotifierProvider<SelectedPetIdNotifier, String?>(SelectedPetIdNotifier.new);

/// Provider returning the active selected [Pet] object (or the first pet if unset).
final selectedPetProvider = Provider<Pet?>((ref) {
  final petsAsync = ref.watch(petsListProvider);
  final selectedId = ref.watch(selectedPetIdProvider);

  return petsAsync.when(
    data: (pets) {
      if (pets.isEmpty) return null;
      if (selectedId == null) return pets.first;
      return pets.firstWhere(
        (p) => p.id == selectedId,
        orElse: () => pets.first,
      );
    },
    loading: () => null,
    error: (err, stack) => null,
  );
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
      final createdPet = await _repo.createPet(
        pet,
        photoBytes: photoBytes,
        photoMimeType: photoMimeType,
      );
      ref.read(selectedPetIdProvider.notifier).select(createdPet.id);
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
      final updatedPet = await _repo.updatePet(
        pet,
        photoBytes: photoBytes,
        photoMimeType: photoMimeType,
        removePhoto: removePhoto,
      );
      ref.read(selectedPetIdProvider.notifier).select(updatedPet.id);
      ref.invalidate(petsListProvider);
      state = const AsyncData(null);
      return null;
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '').replaceFirst('StateError: ', '');
      state = AsyncError(e, StackTrace.current);
      return msg;
    }
  }

  Future<String?> deletePet(String petId) async {
    state = const AsyncLoading();
    try {
      await _repo.deletePet(petId);

      final currentSelectedId = ref.read(selectedPetIdProvider);
      if (currentSelectedId == petId) {
        ref.read(selectedPetIdProvider.notifier).select(null);
      }

      ref.invalidate(petsListProvider);
      state = const AsyncData(null);
      return null;
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '').replaceFirst('StateError: ', '');
      state = AsyncError(e, StackTrace.current);
      return msg;
    }
  }
}
