import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart' as profile;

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

final petsProvider = FutureProvider<List<PetSummary>>(
    (ref) => ref.watch(petsRepositoryProvider).fetchPets());
