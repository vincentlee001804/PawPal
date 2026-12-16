import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/explore/data/explore_repository.dart';
import 'package:pawpal/features/explore/domain/pet_service.dart';
import 'package:pawpal/features/explore/presentation/explore_screen.dart';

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

  testWidgets('Shows an empty notice for a category with no services',
          (tester) async {
        await _pump(tester, [_vet]);

        await tester.tap(find.widgetWithText(ChoiceChip, 'Pet shop'));
        await tester.pumpAndSettle();
        expect(find.text('No services in this category yet.'), findsOneWidget);
      });
}
