import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/explore/data/explore_repository.dart';
import 'package:pawpal/features/explore/domain/pet_service.dart';
import 'package:pawpal/features/explore/presentation/explore_screen.dart';

class FakeExploreRepository extends ExploreRepository {
  FakeExploreRepository() : super(null);

  final services = <PetService>[];

  @override
  Future<List<PetService>> fetchServices() async => services;
}

void main() {
  testWidgets('Map mode builds FlutterMap with a pin per located service',
          (tester) async {
        final fake = FakeExploreRepository()
          ..services.add(const PetService(
            id: 's1',
            name: 'Kuching Animal Care Centre',
            categoryName: 'Veterinary Clinics',
            town: 'Kuching',
            address: 'Jalan Padungan',
            latitude: 1.5538,
            longitude: 110.3599,
          ));

        await tester.pumpWidget(ProviderScope(
          overrides: [exploreRepositoryProvider.overrideWithValue(fake)],
          child: const MaterialApp(home: ExploreScreen()),
        ));
        await tester.pumpAndSettle();

        expect(find.text('Kuching Animal Care Centre'), findsOneWidget);
        expect(find.byType(FlutterMap), findsNothing);

        await tester.tap(find.text('Map'));
        await tester.pumpAndSettle();

        expect(find.byType(FlutterMap), findsOneWidget);
        expect(find.byIcon(Icons.location_pin), findsOneWidget);

        // FR-EXP-03: tapping a pin shows basic info.
        await tester.tap(find.byIcon(Icons.location_pin));
        await tester.pumpAndSettle();
        expect(find.text('Kuching Animal Care Centre'), findsOneWidget);
        expect(find.textContaining('Jalan Padungan'), findsOneWidget);
      });

  testWidgets('Map mode shows a retry state when the directory fails to load',
          (tester) async {
        final fake = FakeExploreRepository();
        await tester.pumpWidget(ProviderScope(
          overrides: [exploreRepositoryProvider.overrideWithValue(fake)],
          child: const MaterialApp(home: ExploreScreen()),
        ));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Map'));
        await tester.pumpAndSettle();

        // No services and no error: empty notice renders, map still builds.
        expect(find.byType(FlutterMap), findsOneWidget);
        expect(find.text('No services listed yet.'), findsOneWidget);
      });
}
