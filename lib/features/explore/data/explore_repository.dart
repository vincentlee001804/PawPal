import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/supabase_provider.dart';
import 'package:pawpal/features/explore/domain/pet_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Explore directory reads (FR-EXP-01..16) over the admin-maintained
/// `pet_services` catalogue. RLS gives signed-in users active rows only;
/// admins write via the future admin panel (#15).
final exploreRepositoryProvider =
    Provider<ExploreRepository>((ref) => ExploreRepository(ref));

/// The directory listing, loaded once and refreshed on demand.
final servicesListProvider = FutureProvider<List<PetService>>((ref) async {
  final repo = ref.watch(exploreRepositoryProvider);
  return repo.fetchServices();
});

/// Predefined Sarawak towns for the manual location fallback
/// (FR-EXP-05/06: no free-text location entry).
final townsListProvider = FutureProvider<List<ServiceTown>>((ref) async {
  final repo = ref.watch(exploreRepositoryProvider);
  return repo.fetchTowns();
});

/// One Sarawak town from the `locations` catalogue.
class ServiceTown {
  const ServiceTown({
    required this.id,
    required this.town,
    this.latitude,
    this.longitude,
  });

  final int id;
  final String town;
  final double? latitude;
  final double? longitude;

  factory ServiceTown.fromJson(Map<String, dynamic> json) => ServiceTown(
        id: (json['id'] as num).toInt(),
        town: json['town'] as String,
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
      );
}

class ExploreRepository {
  ExploreRepository(this._ref);

  /// Null in tests (repository methods are overridden).
  final Ref? _ref;

  SupabaseClient get _client {
    final client = _ref!.read(supabaseClientProvider);
    if (client == null) {
      throw StateError('Backend not configured (missing --dart-define).');
    }
    return client;
  }

  /// Active services joined with their category name and town, newest
  /// first. Coordinates power both the map pins and nearest sorting
  /// (FR-EXP-09).
  Future<List<PetService>> fetchServices() async {
    final rows = await _client
        .from('pet_services')
        .select('*, service_categories(name), locations(town)')
        .eq('is_active', true)
        .order('is_recommended', ascending: false)
        .order('name')
        .timeout(const Duration(seconds: 12));
    return (rows as List<dynamic>)
        .map((r) => PetService.fromJson(r as Map<String, dynamic>))
        .toList();
  }

  /// The predefined Sarawak town catalogue (FR-EXP-05/06), alphabetically.
  Future<List<ServiceTown>> fetchTowns() async {
    final rows = await _client
        .from('locations')
        .select('id, town, latitude, longitude')
        .eq('is_active', true)
        .order('town');
    return (rows as List<dynamic>)
        .map((r) => ServiceTown.fromJson(r as Map<String, dynamic>))
        .toList();
  }
}
