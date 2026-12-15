import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/profile/presentation/profile_screen.dart';

class FakePetsRepository extends PetsRepository {
  FakePetsRepository() : super(null);

  final List<Pet> pets = [
    Pet(
      id: 'pet-1',
      ownerId: 'user-1',
      name: 'Amber',
      species: 'Dog',
      breed: 'Golden Retriever',
      dobType: 'exact',
      dob: DateTime(2022, 2, 21),
      gender: 'Male',
      notes: 'Loves belly rubs',
    ),
    Pet(
      id: 'pet-2',
      ownerId: 'user-1',
      name: 'Milo',
      species: 'Cat',
      breed: 'Siamese',
      dobType: 'estimated',
      estimatedAgeMonths: 18,
      gender: 'Female',
    ),
  ];

  @override
  Future<List<Pet>> fetchPets() async => pets;

  @override
  Future<Pet?> fetchPetById(String petId) async {
    return pets.firstWhere((p) => p.id == petId);
  }
}

void main() {
  testWidgets('ProfileScreen renders family grid and selected pet detail card',
      (WidgetTester tester) async {
    final fakeRepo = FakePetsRepository();

    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectivityProvider
              .overrideWith((ref) => Stream.value(ConnectivityResult.wifi)),
          petsRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const MaterialApp(
          home: ProfileScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('My Furry Family'), findsOneWidget);
    expect(find.text('Amber'), findsWidgets);
    expect(find.text('Milo'), findsOneWidget);
    expect(find.text('Add Pet 🐾'), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();

    expect(find.text('Edit Pet Information'), findsOneWidget);
    expect(find.text('Medical Passport & Records'), findsOneWidget);
  });
}
