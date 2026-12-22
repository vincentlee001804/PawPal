import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:pawpal/features/explore/domain/pet_service.dart';
import 'package:pawpal/features/explore/domain/service_category.dart';
import 'package:pawpal/features/explore/view_model/explore_location_controller.dart';

/// FR-EXP-15: the list shows this many entries first, then loads more as
/// the user scrolls.
const exploreListPageSize = 10;

/// FR-EXP-08: the three listing orders.
enum ExploreSort {
  nearest('Nearest'),
  nameAz('A–Z'),
  recommended('Recommended');

  const ExploreSort(this.label);

  final String label;
}

/// The user's explicit sort choice. null = "no choice yet", so the default
/// applies (FR-EXP-16: nearest when a location is known, otherwise
/// admin-recommended). Kept in a provider so it survives List/Map toggling.
final exploreSortProvider =
NotifierProvider<ExploreSortController, ExploreSort?>(
    ExploreSortController.new);

class ExploreSortController extends Notifier<ExploreSort?> {
  @override
  ExploreSort? build() => null;

  void choose(ExploreSort sort) => state = sort;
}

/// A directory entry plus its distance (km) from the location basis.
class ListedService {
  const ListedService(this.service, this.distanceKm);

  final PetService service;

  /// null when there is no location basis or the service has no coordinates.
  final double? distanceKm;
}

/// The point distances are measured from: a GPS fix or the chosen town's
/// centre (FR-EXP-09). null when no usable basis exists.
LatLng? locationBasis(ExploreLocation location) => switch (location) {
  LocationGps(:final latitude, :final longitude) =>
      LatLng(latitude, longitude),
  LocationTown(:final town) =>
  town.latitude != null && town.longitude != null
      ? LatLng(town.latitude!, town.longitude!)
      : null,
  LocationUnset() => null,
};

/// FR-EXP-16: default to nearest when a location basis exists, else
/// admin-recommended. "Nearest" is never used without a basis.
ExploreSort effectiveSort(ExploreSort? chosen, {required bool hasBasis}) {
  if (chosen == null) {
    return hasBasis ? ExploreSort.nearest : ExploreSort.recommended;
  }
  if (chosen == ExploreSort.nearest && !hasBasis) {
    return ExploreSort.recommended;
  }
  return chosen;
}

const _distance = Distance();

/// Filters and orders the directory for the list view.
///
/// - FR-EXP-07: filter by category, by location and by name. A chosen town
///   limits the list to that town; a GPS fix has no town, so it only drives
///   distance and ordering.
/// - FR-EXP-10: there is no distance-radius filter.
/// - FR-EXP-08/09: order by nearest / A–Z / recommended.
List<ListedService> arrangeServices(
    List<PetService> services, {
      ServiceCategory? category,
      required ExploreLocation location,
      required ExploreSort sort,
      String? query,
    }) {
  final basis = locationBasis(location);
  final townName = location is LocationTown ? location.town.town : null;
  final needle = query?.trim().toLowerCase();

  final listed = [
    for (final s in services)
      if ((category == null || s.categoryName == category.dbName) &&
          (townName == null || s.town == townName) &&
          (needle == null || needle.isEmpty ||
              s.name.toLowerCase().contains(needle)))
        ListedService(
          s,
          basis != null && s.hasCoordinates
              ? _distance.as(
            LengthUnit.Kilometer,
            basis,
            LatLng(s.latitude!, s.longitude!),
          )
              : null,
        ),
  ];

  int byName(ListedService a, ListedService b) => a.service.name
      .toLowerCase()
      .compareTo(b.service.name.toLowerCase());

  switch (sort) {
    case ExploreSort.nearest:
      listed.sort((a, b) {
        final da = a.distanceKm;
        final db = b.distanceKm;
        if (da != null && db != null) {
          final c = da.compareTo(db);
          if (c != 0) return c;
        } else if (da != null) {
          return -1; // no distance sorts last
        } else if (db != null) {
          return 1;
        }
        return byName(a, b);
      });
    case ExploreSort.nameAz:
      listed.sort(byName);
    case ExploreSort.recommended:
      listed.sort((a, b) {
        if (a.service.isRecommended != b.service.isRecommended) {
          return a.service.isRecommended ? -1 : 1;
        }
        return byName(a, b);
      });
  }
  return listed;
}
