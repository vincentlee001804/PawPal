import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/explore/data/explore_repository.dart';
import 'package:pawpal/features/explore/domain/pet_service.dart';
import 'package:pawpal/features/explore/presentation/explore_screen.dart';
import 'package:pawpal/features/explore/presentation/widgets/explore_list_view.dart';
import 'package:pawpal/features/explore/view_model/explore_location_controller.dart';

class _FakeExploreRepository extends ExploreRepository {
  _FakeExploreRepository(this.services) : super(null);

  final List<PetService> services;

  @override
  Future<List<PetService>> fetchServices() async => services;
}

const _vet = PetService(
  id: 'v1',
  name: 'Sample Vet Clinic',
  categoryName: 'Veterinary Clinics',
  town: 'Kuching',
  address: 'Jalan Sample 1',
  hours: 'Mon–Sat 9am–6pm',
);

const _groomer = PetService(
  id: 'g1',
  name: 'Sample Groomer',
  categoryName: 'Grooming Centres',
  town: 'Kuching',
  address: 'Jalan Sample 2',
);

const _miriShop = PetService(
  id: 'm1',
  name: 'Miri Pet Shop',
  categoryName: 'Pet Shops',
  town: 'Miri',
  address: 'Jalan Sample 3',
);

const _zoo = PetService(
  id: 'z1',
  name: 'Zoo Pets',
  categoryName: 'Pet Shops',
  town: 'Kuching',
  address: 'Jalan Sample 4',
  isRecommended: true,
);

const _kuching = ServiceTown(
  id: 1,
  town: 'Kuching',
  latitude: 1.5533,
  longitude: 110.3592,
);

const _miri = ServiceTown(
  id: 2,
  town: 'Miri',
  latitude: 4.3995,
  longitude: 113.9914,
);

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(ExploreScreen)));

Future<void> _pump(WidgetTester tester, List<PetService> services) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      exploreRepositoryProvider
          .overrideWithValue(_FakeExploreRepository(services)),
    ],
    child: const MaterialApp(home: ExploreScreen()),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('List view shows a text-only card per service (FR-EXP-11/12)',
          (tester) async {
        await _pump(tester, [_vet, _groomer]);

        expect(find.text('Sample Vet Clinic'), findsOneWidget);
        expect(find.text('Jalan Sample 1'), findsOneWidget);
        expect(find.text('Veterinary Clinics'), findsOneWidget);
        expect(find.text('Mon–Sat 9am–6pm'), findsOneWidget);
        expect(find.text('Sample Groomer'), findsOneWidget);

        // FR-EXP-12/19: no images, ratings or verified badge.
        expect(find.byType(Image), findsNothing);
        expect(find.textContaining('Verified'), findsNothing);
      });

  testWidgets('Category chips filter the list (FR-EXP-07)', (tester) async {
    await _pump(tester, [_vet, _groomer]);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Grooming'));
    await tester.pumpAndSettle();
    expect(find.text('Sample Groomer'), findsOneWidget);
    expect(find.text('Sample Vet Clinic'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
    await tester.pumpAndSettle();
    expect(find.text('Sample Groomer'), findsOneWidget);
    expect(find.text('Sample Vet Clinic'), findsOneWidget);
  });

  testWidgets('Name search narrows the list (FR-EXP-07)', (tester) async {
    await _pump(tester, [_vet, _groomer]);

    await tester.enterText(find.byType(TextField), 'vet');
    await tester.pumpAndSettle();

    expect(find.text('Sample Vet Clinic'), findsOneWidget);
    expect(find.text('Sample Groomer'), findsNothing);

    // Clearing the search restores the full list.
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    expect(find.text('Sample Vet Clinic'), findsOneWidget);
    expect(find.text('Sample Groomer'), findsOneWidget);
  });

  testWidgets('Cards show the listing description (FR-EXP-11)',
          (tester) async {
        const described = PetService(
          id: 'd1',
          name: 'Described Clinic',
          categoryName: 'Veterinary Clinics',
          town: 'Kuching',
          address: 'Jalan Described',
          description: 'Small-animal practice with evening hours.',
        );
        await _pump(tester, [described, _groomer]);

        expect(find.text('Small-animal practice with evening hours.'),
            findsOneWidget);
      });

  testWidgets('Shows an empty notice for a category with no services',
          (tester) async {
        await _pump(tester, [_vet]);

        await tester.tap(find.widgetWithText(ChoiceChip, 'Pet shop'));
        await tester.pumpAndSettle();
        expect(find.text('No services in this category yet.'), findsOneWidget);
      });

  testWidgets('A chosen town limits the list to that town (FR-EXP-07)',
          (tester) async {
        await _pump(tester, [_vet, _miriShop]);
        expect(find.text('Miri Pet Shop'), findsOneWidget);

        _container(tester)
            .read(exploreLocationProvider.notifier)
            .selectTown(_kuching);
        await tester.pumpAndSettle();

        expect(find.text('Sample Vet Clinic'), findsOneWidget);
        expect(find.text('Miri Pet Shop'), findsNothing);
      });

  testWidgets('Shows a town-specific notice when nothing is listed there',
          (tester) async {
        await _pump(tester, [_vet]);

        _container(tester).read(exploreLocationProvider.notifier).selectTown(_miri);
        await tester.pumpAndSettle();

        expect(find.text('No services listed in Miri yet.'), findsOneWidget);
      });

  testWidgets('Cards show the distance once a location is chosen (FR-EXP-09)',
          (tester) async {
        const withCoords = PetService(
          id: 'c1',
          name: 'Coord Clinic',
          categoryName: 'Veterinary Clinics',
          town: 'Kuching',
          address: 'Jalan Coord',
          latitude: 1.5533,
          longitude: 110.3592,
        );
        await _pump(tester, [withCoords]);
        expect(find.textContaining(' km · '), findsNothing);

        _container(tester)
            .read(exploreLocationProvider.notifier)
            .selectTown(_kuching);
        await tester.pumpAndSettle();

        expect(find.text('0.0 km · Jalan Coord'), findsOneWidget);
      });

  testWidgets('Sort menu reorders the list (FR-EXP-08/16)', (tester) async {
    await _pump(tester, [_vet, _zoo]);

    // No location yet -> default is admin-recommended: Zoo Pets first.
    expect(find.text('Sort: Recommended'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Zoo Pets')).dy,
        lessThan(tester.getTopLeft(find.text('Sample Vet Clinic')).dy));

    await tester.tap(find.text('Sort: Recommended'));
    await tester.pumpAndSettle();
    // Nearest needs a location basis, so it is not selectable yet.
    expect(find.text('Nearest — choose a location first'), findsOneWidget);
    await tester.tap(find.text('A–Z'));
    await tester.pumpAndSettle();

    expect(find.text('Sort: A–Z'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Sample Vet Clinic')).dy,
        lessThan(tester.getTopLeft(find.text('Zoo Pets')).dy));
  });

  testWidgets('Choosing a location switches the default sort to nearest',
          (tester) async {
        await _pump(tester, [_vet]);
        expect(find.text('Sort: Recommended'), findsOneWidget);

        _container(tester)
            .read(exploreLocationProvider.notifier)
            .selectTown(_kuching);
        await tester.pumpAndSettle();

        expect(find.text('Sort: Nearest'), findsOneWidget);
      });

  testWidgets('Loads the list progressively while scrolling (FR-EXP-15)',
          (tester) async {
        final many = [
          for (var i = 0; i < 25; i++)
            PetService(
              id: 'p$i',
              name: 'Svc ${i.toString().padLeft(2, '0')}',
              categoryName: 'Pet Shops',
              town: 'Kuching',
              address: 'Jalan $i',
            ),
        ];
        await _pump(tester, many);

        expect(find.text('Svc 00'), findsOneWidget);
        expect(find.text('Svc 24'), findsNothing); // not on the first page

        await tester.scrollUntilVisible(
          find.text('Svc 24'),
          400,
          // The search TextField adds its own horizontal editable Scrollable,
          // so target the list's Scrollable via the RefreshIndicator wrapper.
          scrollable: find
              .descendant(
            of: find.byType(RefreshIndicator),
            matching: find.byType(Scrollable),
          )
              .first,
        );
        expect(find.text('Svc 24'), findsOneWidget); // later pages were loaded
      });
}
