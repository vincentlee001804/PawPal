import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/widgets/dashed_border.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/profile/presentation/edit_pet_screen.dart';
import 'package:pawpal/features/profile/presentation/pet_detail_screen.dart';
import 'package:pawpal/features/profile/presentation/profile_screen.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/records/presentation/records_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRecordsRepository extends RecordsRepository {
  _FakeRecordsRepository() : super(null);

  @override
  Future<List<Appointment>> fetchAppointments({
    int offset = 0,
    int? limit,
    String? petId,
  }) async => const [];

  @override
  Future<List<VaccinationRecord>> fetchVaccinations({
    int offset = 0,
    int? limit,
    String? petId,
  }) async =>
      [
        VaccinationRecord(
          id: 'v1',
          ownerId: 'user-1',
          petId: 'pet-2',
          vaccineName: 'Rabies',
          vaccinationDate: DateTime(2026, 11, 20),
          nextVaccinationDate: DateTime(2027, 11, 20),
          reminderEnabled: true,
          reminderOffsetDays: 7,
        ),
        VaccinationRecord(
          id: 'v2',
          ownerId: 'user-1',
          petId: 'pet-1',
          vaccineName: 'DHPP',
          vaccinationDate: DateTime(2026, 10, 5),
          reminderEnabled: false,
          reminderOffsetDays: 7,
        ),
      ]
          .where((v) => petId == null || v.petId == petId)
          .skip(offset)
          .take(limit ?? 20)
          .toList();
}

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

GoRouter _testRouter() => GoRouter(
  initialLocation: ProfileScreen.path,
  routes: [
    GoRoute(
      path: ProfileScreen.path,
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '${PetDetailScreen.path}/:petId',
      builder: (context, state) => PetDetailScreen(
        petId: state.pathParameters['petId']!,
        initialPet: state.extra as Pet?,
      ),
    ),
    GoRoute(
      path: EditPetScreen.path,
      builder: (context, state) => EditPetScreen(pet: state.extra as Pet),
    ),
    GoRoute(
      path: RecordsScreen.path,
      builder: (context, state) => const Scaffold(body: Text('Records Stub')),
    ),
  ],
);

void main() {
  testWidgets(
    'ProfileScreen pushes PetDetailScreen with Overview and Medical & Vaccines tabs',
    (WidgetTester tester) async {
      final fakeRepo = FakePetsRepository();
      SharedPreferences.setMockInitialValues({});

      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final router = _testRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            connectivityProvider.overrideWith(
              (ref) => Stream.value(ConnectivityResult.wifi),
            ),
            petsRepositoryProvider.overrideWithValue(fakeRepo),
            recordsRepositoryProvider.overrideWithValue(
              _FakeRecordsRepository(),
            ),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Furry Family'), findsOneWidget);
      expect(find.text('Amber'), findsOneWidget);
      expect(find.text('Milo'), findsOneWidget);
      expect(find.text('Add a new pet'), findsOneWidget);
      expect(find.byType(DashedBorder), findsOneWidget);
      expect(find.text('Pet Details'), findsNothing);
      expect(find.text('Account & Settings'), findsOneWidget);
      expect(find.text('Care reminders'), findsOneWidget);

      await tester.tap(find.text('Milo'));
      await tester.pumpAndSettle();

      expect(find.byType(PetDetailScreen), findsOneWidget);
      expect(find.text('Pet Details'), findsOneWidget);
      expect(find.text('Siamese'), findsWidgets);
      expect(find.text('~1y 6m'), findsWidgets);
      expect(find.text('Pet Information'), findsOneWidget);
      expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
      expect(find.text('Edit Pet Information'), findsNothing);
      expect(find.text('Medical Passport & Records'), findsNothing);

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Edit Pet Profile'), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(PetDetailScreen), findsOneWidget);

      await tester.tap(find.text('Medical & Vaccines'));
      await tester.pumpAndSettle();
      expect(find.text('Pet Information'), findsNothing);
      expect(find.text('Vaccination Records'), findsOneWidget);
      expect(find.text('Rabies'), findsOneWidget);
      expect(find.text('DHPP'), findsNothing);
      expect(find.text('All Pets'), findsNothing);
      expect(find.byIcon(Icons.notifications_active_outlined), findsOneWidget);
      expect(find.text('Add record'), findsOneWidget);
      expect(find.text('Load older records'), findsNothing); // only 1 record (< page size 20)

      await tester.tap(find.text('Overview'));
      await tester.pumpAndSettle();
      expect(find.text('Pet Information'), findsOneWidget);
    },
  );
}
