import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/explore/data/explore_repository.dart';
import 'package:pawpal/features/explore/domain/pet_service.dart';
import 'package:pawpal/features/explore/domain/service_category.dart';
import 'package:pawpal/features/explore/view_model/explore_list_controller.dart';
import 'package:pawpal/features/explore/view_model/explore_location_controller.dart';

const _kuchingTown = ServiceTown(
  id: 1,
  town: 'Kuching',
  latitude: 1.5533,
  longitude: 110.3592,
);

const _noCoordsTown = ServiceTown(id: 9, town: 'Kuching');

const _near = PetService(
  id: 'near',
  name: 'Zed Near',
  categoryName: 'Veterinary Clinics',
  town: 'Kuching',
  address: 'a',
  latitude: 1.56,
  longitude: 110.35,
);

const _mid = PetService(
  id: 'mid',
  name: 'Mid',
  categoryName: 'Grooming Centres',
  town: 'Kuching',
  address: 'b',
  latitude: 1.50,
  longitude: 110.40,
  isRecommended: true,
);

const _far = PetService(
  id: 'far',
  name: 'alpha Far',
  categoryName: 'Veterinary Clinics',
  town: 'Miri',
  address: 'c',
  latitude: 4.40,
  longitude: 113.99,
);

const _noCoords = PetService(
  id: 'nc',
  name: 'No Coords',
  categoryName: 'Veterinary Clinics',
  town: 'Kuching',
  address: 'd',
);

const _all = [_near, _mid, _far, _noCoords];

List<String> _names(List<ListedService> listed) =>
    [for (final l in listed) l.service.name];

void main() {
  group('arrangeServices', () {
    test('a chosen town limits the list to that town (FR-EXP-07)', () {
      final listed = arrangeServices(
        _all,
        location: const LocationTown(_kuchingTown),
        sort: ExploreSort.nameAz,
      );
      expect(_names(listed), ['Mid', 'No Coords', 'Zed Near']);
    });

    test('GPS does not filter by town and has no radius limit (FR-EXP-10)',
            () {
          final listed = arrangeServices(
            _all,
            location: const LocationGps(1.5533, 110.3592),
            sort: ExploreSort.nearest,
          );
          expect(_names(listed), ['Zed Near', 'Mid', 'alpha Far', 'No Coords']);
          expect(listed.first.distanceKm, isNotNull);
          expect(listed.last.distanceKm, isNull); // no coordinates -> last
        });

    test('nearest from a town uses the town centre (FR-EXP-09)', () {
      final listed = arrangeServices(
        _all,
        location: const LocationTown(_kuchingTown),
        sort: ExploreSort.nearest,
      );
      expect(_names(listed), ['Zed Near', 'Mid', 'No Coords']);
    });

    test('A–Z ignores case (FR-EXP-08)', () {
      final listed = arrangeServices(
        _all,
        location: const LocationUnset(),
        sort: ExploreSort.nameAz,
      );
      expect(_names(listed), ['alpha Far', 'Mid', 'No Coords', 'Zed Near']);
    });

    test('recommended puts admin-recommended first (FR-EXP-08)', () {
      final listed = arrangeServices(
        _all,
        location: const LocationUnset(),
        sort: ExploreSort.recommended,
      );
      expect(_names(listed),
          ['Mid', 'alpha Far', 'No Coords', 'Zed Near']);
    });

    test('category and town filters combine', () {
      final listed = arrangeServices(
        _all,
        category: ServiceCategory.veterinary,
        location: const LocationTown(_kuchingTown),
        sort: ExploreSort.nameAz,
      );
      expect(_names(listed), ['No Coords', 'Zed Near']);
    });

    test('no distances without a location basis', () {
      final listed = arrangeServices(
        _all,
        location: const LocationUnset(),
        sort: ExploreSort.recommended,
      );
      expect(listed.every((l) => l.distanceKm == null), isTrue);
    });

    test('name query matches case-insensitively (FR-EXP-07)', () {
      final listed = arrangeServices(
        _all,
        location: const LocationUnset(),
        sort: ExploreSort.nameAz,
        query: 'ALPHA',
      );
      expect(_names(listed), ['alpha Far']);
    });

    test('name query with no match yields an empty list', () {
      final listed = arrangeServices(
        _all,
        location: const LocationUnset(),
        sort: ExploreSort.nameAz,
        query: 'does not exist',
      );
      expect(listed, isEmpty);
    });

    test('blank name query keeps every service', () {
      final listed = arrangeServices(
        _all,
        location: const LocationUnset(),
        sort: ExploreSort.nameAz,
        query: '   ',
      );
      expect(_names(listed),
          ['alpha Far', 'Mid', 'No Coords', 'Zed Near']);
    });

    test('name query combines with category and town filters (FR-EXP-07)',
            () {
          final listed = arrangeServices(
            _all,
            category: ServiceCategory.veterinary,
            location: const LocationTown(_kuchingTown),
            sort: ExploreSort.nameAz,
            query: 'zed',
          );
          expect(_names(listed), ['Zed Near']);
        });
  });

  group('effectiveSort (FR-EXP-16)', () {
    test('defaults to nearest when a location basis exists', () {
      expect(effectiveSort(null, hasBasis: true), ExploreSort.nearest);
    });

    test('defaults to recommended without a location basis', () {
      expect(effectiveSort(null, hasBasis: false), ExploreSort.recommended);
    });

    test('nearest falls back to recommended without a basis', () {
      expect(effectiveSort(ExploreSort.nearest, hasBasis: false),
          ExploreSort.recommended);
    });

    test('an explicit A–Z choice is kept', () {
      expect(effectiveSort(ExploreSort.nameAz, hasBasis: true),
          ExploreSort.nameAz);
    });
  });

  group('locationBasis', () {
    test('a town without coordinates gives no basis', () {
      expect(locationBasis(const LocationTown(_noCoordsTown)), isNull);
    });

    test('unset gives no basis', () {
      expect(locationBasis(const LocationUnset()), isNull);
    });
  });
}
