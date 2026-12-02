import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/supabase_provider.dart';

/// Minimal read-only pet list so the Scheduler can filter by pet (FR-SCH-10)
/// before the full pets feature (#12) lands. Refactor to a shared pets
/// repository when FR-PET is implemented.
class PetSummary {
  const PetSummary({required this.id, required this.name});
  final String id;
  final String name;

  factory PetSummary.fromJson(Map<String, dynamic> json) =>
      PetSummary(id: json['id'] as String, name: json['name'] as String);
}

class PetsRepository {
  PetsRepository(this._ref);

  /// Null in tests (dummy instance).
  final Ref? _ref;

  Future<List<PetSummary>> fetchPets() async {
    final client = _ref?.read(supabaseClientProvider);
    if (client == null) return const []; // dev mode / offline tolerance
    try {
      final rows = await client
          .from('pets')
          .select('id, name')
          .order('name', ascending: true);
      return (rows as List<dynamic>)
          .map((r) => PetSummary.fromJson(r as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }
}

final petsRepositoryProvider =
    Provider<PetsRepository>((ref) => PetsRepository(ref));

final petsProvider = FutureProvider<List<PetSummary>>(
    (ref) => ref.watch(petsRepositoryProvider).fetchPets());
