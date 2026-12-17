import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart' as profile;
import 'package:pawpal/features/profile/view_model/profile_controller.dart';

/// Minimal pet summary for the Scheduler filter (FR-SCH-10).
class PetSummary {
  const PetSummary({required this.id, required this.name});
  final String id;
  final String name;

  factory PetSummary.fromJson(Map<String, dynamic> json) =>
      PetSummary(id: json['id'] as String, name: json['name'] as String);
}

class PetsRepository {
  PetsRepository(this._ref);

  final Ref? _ref;

  Future<List<PetSummary>> fetchPets() async {
    if (_ref == null) return const [];
    try {
      final petsRepo = _ref.read(profile.petsRepositoryProvider);
      final pets = await petsRepo.fetchPets();
      return pets.map((p) => PetSummary(id: p.id, name: p.name)).toList();
    } catch (_) {
      return const [];
    }
  }
}

final petsRepositoryProvider =
    Provider<PetsRepository>((ref) => PetsRepository(ref));

/// The Scheduler's pet list is a second view onto the profile feature's
/// [petsListProvider] — one source of truth (same pattern as the
/// Scheduler/Home data sharing in #51). Previously this was an
/// independent fetch that cached its result at app start, so a pet added
/// later never showed up in "For" (spotted on a real device: "No pets
/// yet" right after adding one).
final petsProvider = FutureProvider<List<PetSummary>>((ref) async {
  final pets = await ref.watch(petsListProvider.future);
  return [for (final p in pets) PetSummary(id: p.id, name: p.name)];
});
