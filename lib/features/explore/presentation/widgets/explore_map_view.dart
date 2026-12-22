import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/explore/data/explore_repository.dart';
import 'package:pawpal/features/explore/domain/pet_service.dart';
import 'package:pawpal/features/explore/presentation/widgets/service_contact_actions.dart';
import 'package:pawpal/features/explore/view_model/explore_location_controller.dart';

/// OSM map of the Explore directory (FR-EXP-20/03).
///
/// Tile provider: the OpenStreetMap Foundation's own tile server in both
/// themes. CARTO's dark basemap now requires an API key (the keyless
/// endpoint renders "API KEY REQUIRED" tiles), so dark mode keeps the OSM
/// tiles and applies flutter_map's invert + hue-rotate matrix per tile
/// (`darkModeTileBuilder`) instead. SRS §12 open item stands: confirm a
/// production provider (CARTO/MapTiler with a free API key) before any
/// store release.
///
/// Built only when the user switches to Map view (NFR-PERF-05): no map
/// resources load before this widget is first constructed.
class ExploreMapView extends ConsumerWidget {
  const ExploreMapView({super.key, this.categoryFilter});

  /// Database category name to show, e.g. 'Veterinary Clinics'; null =
  /// all categories. Matches [PetService.categoryName] (FR-EXP-07).
  final String? categoryFilter;

  /// Kuching — the directory's primary town; fits all seed listings.
  static final _initialCenter = LatLng(1.5533, 110.3592);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servicesAsync = ref.watch(servicesListProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Centre on the user's location basis when one is chosen
    // (FR-EXP-09); default to Kuching, the directory's primary town.
    final center = switch (ref.watch(exploreLocationProvider)) {
      LocationGps(:final latitude, :final longitude) =>
        LatLng(latitude, longitude),
      LocationTown(:final town)
          when town.latitude != null && town.longitude != null =>
        LatLng(town.latitude!, town.longitude!),
      _ => _initialCenter,
    };

    return servicesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.map_outlined,
                  size: 48, color: context.appColors.outline),
              const SizedBox(height: 12),
              Text("Couldn't load the map",
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => ref.invalidate(servicesListProvider),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (services) {
        final mapped = services
            .where((s) =>
                s.hasCoordinates &&
                (categoryFilter == null ||
                    s.categoryName == categoryFilter))
            .toList(growable: false);
        return Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: center,
                initialZoom: 12,
              ),
              children: [
                TileLayer(
                  // OSMF tiles in both themes; dark mode applies the
                  // invert + hue-rotate matrix per tile (CARTO's dark
                  // basemap needs an API key — see the class doc). Replace
                  // with a keyed production provider before store release
                  // (SRS §12 open item).
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.pawpal.pawpal',
                  tileBuilder: isDark ? darkModeTileBuilder : null,
                ),
                MarkerLayer(
                  markers: [
                    for (final service in mapped)
                      Marker(
                        point:
                            LatLng(service.latitude!, service.longitude!),
                        width: 40,
                        height: 40,
                        child: GestureDetector(
                          onTap: () =>
                              _showServiceSheet(context, service),
                          child: Icon(
                            Icons.location_pin,
                            size: 40,
                            color: service.isRecommended
                                ? context.appColors.primary
                                : context.appColors.secondary,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            // Tile attribution required by the OSM tile usage policy.
            Positioned(
              right: 8,
              bottom: 8,
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Text(
                    '© OpenStreetMap contributors',
                    style: TextStyle(fontSize: 10, color: context.appColors.outline),
                  ),
                ),
              ),
            ),
            if (services.isEmpty)
              const Center(child: Text('No services listed yet.')),
          ],
        );
      },
    );
  }

  /// FR-EXP-03: tap a pin for basic info.
  void _showServiceSheet(BuildContext context, PetService service) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(service.name,
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text('${service.categoryName} · ${service.town}',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: context.appColors.outline)),
              const SizedBox(height: 12),
              Text(service.address),
              if (service.phone != null) ...[
                const SizedBox(height: 4),
                Text(service.phone!),
              ],
              if (service.hours != null) ...[
                const SizedBox(height: 4),
                Text(service.hours!,
                    style: TextStyle(color: context.appColors.outline)),
              ],
              if (service.description != null &&
                  service.description!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  service.description!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: context.appColors.outline),
                ),
              ],
              const SizedBox(height: 12),
              ServiceContactActions(service: service),
            ],
          ),
        ),
      ),
    );
  }
}
