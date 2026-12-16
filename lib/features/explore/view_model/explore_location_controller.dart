import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/features/explore/data/explore_repository.dart';
import 'package:pawpal/features/explore/data/location_service.dart';

/// The user's chosen location basis for Explore: unset, a one-shot GPS
/// fix (FR-EXP-04), or a predefined Sarawak town (FR-EXP-05/06).
/// Consumed by nearest sorting (FR-EXP-09) and the map centre.
sealed class ExploreLocation {
  const ExploreLocation();
}

class LocationUnset extends ExploreLocation {
  const LocationUnset();
}

class LocationGps extends ExploreLocation {
  const LocationGps(this.latitude, this.longitude);

  final double latitude;
  final double longitude;
}

class LocationTown extends ExploreLocation {
  const LocationTown(this.town);

  final ServiceTown town;
}

final exploreLocationProvider =
    NotifierProvider<ExploreLocationController, ExploreLocation>(
        ExploreLocationController.new);

class ExploreLocationController extends Notifier<ExploreLocation> {
  LocationService get _service => ref.read(locationServiceProvider);

  @override
  ExploreLocation build() => const LocationUnset();

  /// FR-EXP-04: one-shot GPS, requested only from the user's explicit
  /// tap. Returns an error message to show when the fix is unavailable
  /// (permission denied / services off), or null on success.
  Future<String?> useGps() async {
    final position = await _service.currentPosition();
    if (position == null) {
      return 'Could not get your location — pick a town instead.';
    }
    state = LocationGps(position.latitude, position.longitude);
    return null;
  }

  /// FR-EXP-05/06: manual fallback from the predefined town catalogue.
  void selectTown(ServiceTown town) => state = LocationTown(town);

  void clear() => state = const LocationUnset();
}
