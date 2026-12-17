import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:pawpal/features/explore/data/explore_repository.dart';
import 'package:pawpal/features/explore/data/location_service.dart';
import 'package:pawpal/features/explore/domain/pet_service.dart';
import 'package:pawpal/features/explore/presentation/explore_screen.dart';
import 'package:pawpal/features/explore/view_model/explore_location_controller.dart';

class FakeExploreRepository extends ExploreRepository {
  FakeExploreRepository() : super(null);

  List<PetService> services = const [];
  List<ServiceTown> towns = const [];

  @override
  Future<List<PetService>> fetchServices() async => services;

  @override
  Future<List<ServiceTown>> fetchTowns() async => towns;
}

class FakeLocationService extends LocationService {
  Position? result;

  @override
  Future<Position?> currentPosition() async => result;
}

Position _position(double latitude, double longitude) => Position(
      latitude: latitude,
      longitude: longitude,
      timestamp: DateTime(2026, 12, 16),
      accuracy: 5,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
      isMocked: true,
    );

void main() {
  group('ExploreLocationController', () {
    ProviderContainer makeContainer(FakeLocationService service) {
      return ProviderContainer(overrides: [
        locationServiceProvider.overrideWithValue(service),
      ]);
    }

    test('useGps sets LocationGps on a successful fix (FR-EXP-04)', () async {
      final service = FakeLocationService()
        ..result = _position(1.5533, 110.3592);
      final container = makeContainer(service);
      addTearDown(container.dispose);

      final error =
          await container.read(exploreLocationProvider.notifier).useGps();
      expect(error, isNull);
      expect(container.read(exploreLocationProvider),
          isA<LocationGps>());
    });

    test('useGps reports an error when permission is denied (FR-EXP-05/06)',
        () async {
      final container = makeContainer(FakeLocationService());
      addTearDown(container.dispose);

      final error =
          await container.read(exploreLocationProvider.notifier).useGps();
      expect(error, isNotNull);
      expect(container.read(exploreLocationProvider), isA<LocationUnset>());
    });

    test('selectTown sets LocationTown from the catalogue (FR-EXP-05/06)',
        () async {
      final container = makeContainer(FakeLocationService());
      addTearDown(container.dispose);

      container
          .read(exploreLocationProvider.notifier)
          .selectTown(const ServiceTown(id: 2, town: 'Miri'));
      final location = container.read(exploreLocationProvider);
      expect(location, isA<LocationTown>());
      expect((location as LocationTown).town.town, 'Miri');
    });

    test('every selection bumps the revision so the map re-centres', () {
      final container = makeContainer(FakeLocationService());
      addTearDown(container.dispose);
      final notifier =
          container.read(exploreLocationProvider.notifier);

      expect(container.read(exploreLocationRevisionProvider), 0);
      notifier
          .selectTown(const ServiceTown(id: 2, town: 'Miri'));
      expect(container.read(exploreLocationRevisionProvider), 1);
      // Re-selecting the same town must still bump (snap-back fix).
      notifier
          .selectTown(const ServiceTown(id: 2, town: 'Miri'));
      expect(container.read(exploreLocationRevisionProvider), 2);
    });
  });

  group('LocationPill', () {
    testWidgets('picker lists towns and updates the pill label', (tester) async {
      final fake = FakeExploreRepository()
        ..towns = const [
          ServiceTown(id: 1, town: 'Kuching', latitude: 1.55, longitude: 110.35),
          ServiceTown(id: 2, town: 'Miri', latitude: 4.39, longitude: 113.99),
        ];

      await tester.pumpWidget(ProviderScope(
        overrides: [exploreRepositoryProvider.overrideWithValue(fake)],
        child: const MaterialApp(home: ExploreScreen()),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Choose location'), findsOneWidget);

      await tester.tap(find.text('Choose location'));
      await tester.pumpAndSettle();
      expect(find.text('Or choose a Sarawak town:'), findsOneWidget);
      expect(find.text('Miri'), findsOneWidget);

      await tester.tap(find.text('Miri').last);
      await tester.pumpAndSettle();
      expect(find.text('Miri'), findsWidgets); // pill now shows Miri
      expect(find.text('Choose location'), findsNothing);
    });
  });
}
