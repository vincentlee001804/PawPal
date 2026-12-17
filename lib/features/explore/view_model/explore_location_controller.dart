import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/features/explore/data/explore_repository.dart';
import 'package:pawpal/features/explore/data/location_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The user's chosen location basis for Explore: unset, a one-shot GPS
/// fix (FR-EXP-04), or a predefined Sarawak town (FR-EXP-05/06).
/// Consumed by nearest sorting (FR-EXP-09) and the map centre.
sealed class ExploreLocation {
  const ExploreLocation();
}

class LocationUnset extends ExploreLocation {
  const LocationUnset();

  @override
  String toString() => 'unset';
}

class LocationGps extends ExploreLocation {
  const LocationGps(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  @override
  String toString() => 'gps:$latitude,$longitude';
}

class LocationTown extends ExploreLocation {
  const LocationTown(this.town);

  final ServiceTown town;

  @override
  String toString() => 'town:${town.id}';
}

final exploreLocationProvider =
    NotifierProvider<ExploreLocationController, ExploreLocation>(
        ExploreLocationController.new);

/// Bumped on every explicit location choice. The map rebuilds on change,
/// so re-tapping "Near me" (a new fix with near-identical coordinates)
/// still snaps the map back instead of being swallowed by an unchanged
/// state value.
final exploreLocationRevisionProvider =
    NotifierProvider<ExploreLocationRevision, int>(
        ExploreLocationRevision.new);

class ExploreLocationRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

class ExploreLocationController extends Notifier<ExploreLocation> {
  LocationService get _service => ref.read(locationServiceProvider);

  /// The chosen town survives restarts (like the reminders toggle); a
  /// GPS fix does not — it is transient by nature and must be requested
  /// contextually again (AGENTS.md hard rule 11).
  static const _townKey = 'explore_location_town_id';

  @override
  ExploreLocation build() {
    _restoreTown();
    return const LocationUnset();
  }

  Future<void> _restoreTown() async {
    try {
      final id = await SharedPreferencesAsync().getInt(_townKey);
      if (id == null || !ref.mounted) return;
      // Only restore when the user hasn't chosen something already during
      // the load (e.g. tapped GPS before the catalogue resolved).
      if (state is! LocationUnset) return;
      final towns = await ref.read(townsListProvider.future);
      if (!ref.mounted || state is! LocationUnset) return;
      for (final town in towns) {
        if (town.id == id) {
          state = LocationTown(town);
          return;
        }
      }
    } catch (_) {
      // Best-effort persistence (e.g. no plugin in tests).
    }
  }

  /// FR-EXP-04: one-shot GPS, requested only from the user's explicit
  /// tap. Returns an error message to show when the fix is unavailable
  /// (permission denied / services off), or null on success.
  Future<String?> useGps() async {
    final position = await _service.currentPosition();
    if (position == null) {
      return 'Could not get your location — pick a town instead.';
    }
    state = LocationGps(position.latitude, position.longitude);
    _bumpAndPersist(null);
    return null;
  }

  /// FR-EXP-05/06: manual fallback from the predefined town catalogue.
  void selectTown(ServiceTown town) {
    state = LocationTown(town);
    _bumpAndPersist(town.id);
  }

  void clear() {
    state = const LocationUnset();
    _bumpAndPersist(null);
  }

  void _bumpAndPersist(int? townId) {
    ref.read(exploreLocationRevisionProvider.notifier).bump();
    _persistTown(townId);
  }

  Future<void> _persistTown(int? townId) async {
    try {
      final prefs = SharedPreferencesAsync();
      if (townId == null) {
        await prefs.remove(_townKey);
      } else {
        await prefs.setInt(_townKey, townId);
      }
    } catch (_) {
      // Best-effort persistence (e.g. no plugin in tests).
    }
  }
}
