import 'dart:async';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/core/router/app_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/profile/presentation/edit_pet_screen.dart';
import 'package:pawpal/features/profile/presentation/pet_detail_screen.dart';
import 'package:pawpal/features/profile/presentation/profile_screen.dart';
import 'package:pawpal/features/profile/presentation/widgets/pet_photo.dart';
import 'package:pawpal/features/profile/view_model/profile_controller.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _pngBytes = Uint8List.fromList(const [
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 64, 0,
  0, 0, 64, 8, 2, 0, 0, 0, 37, 11, 230, 137, 0, 0, 0, 99, 73, 68, 65, 84, 120,
  156, 237, 207, 65, 13, 192, 32, 0, 192, 64, 64, 18, 154, 16, 139, 172, 137,
  224, 113, 89, 210, 83, 208, 206, 123, 246, 248, 179, 165, 3, 94, 53, 160, 53,
  160, 53, 160, 53, 160, 53, 160, 53, 160, 53, 160, 53, 160, 125, 58, 44, 1,
  222, 39, 230, 155, 32, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130,
]);

class _FakePetsRepo extends PetsRepository {
  _FakePetsRepo(List<Pet> initial) : pets = initial, super(null);

  final List<Pet> pets;
  final downloadCounts = <String, int>{};
  final completers = <String, Completer<Uint8List?>>{};
  bool manualComplete = false;

  @override
  Future<List<Pet>> fetchPets() async => pets;

  @override
  Future<Uint8List?> downloadPetPhoto(String path) async {
    downloadCounts[path] = (downloadCounts[path] ?? 0) + 1;
    if (manualComplete) {
      final completer = Completer<Uint8List?>();
      completers[path] = completer;
      return completer.future;
    }
    return _pngBytes;
  }

  @override
  Future<void> deletePet(String petId) async {
    pets.removeWhere((p) => p.id == petId);
  }
}

class _FakeRecordsRepo extends RecordsRepository {
  _FakeRecordsRepo() : super(null);

  @override
  Future<List<Appointment>> fetchAppointments({
    int offset = 0,
    int? limit,
    String? petId,
  }) async =>
      const [];

  @override
  Future<List<VaccinationRecord>> fetchVaccinations({
    int offset = 0,
    int? limit,
    String? petId,
  }) async =>
      const [];
}

Pet _petWithPhoto(String id, String name) => Pet(
  id: id,
  ownerId: 'u1',
  name: name,
  species: 'Dog',
  breed: 'Golden Retriever',
  dobType: 'exact',
  dob: DateTime(2021, 7, 15),
  gender: 'Male',
  photoPath: 'u1/$id.jpg',
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('PetPhotoAvatar handles pending future then resolves photo '
      'without returning itself from builder', (tester) async {
    final repo = _FakePetsRepo([])..manualComplete = true;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [petsRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(
          home: Scaffold(
            body: PetPhotoAvatar(
              photoPath: 'u1/avatar.jpg',
              fallbackSpecies: 'Dog',
              radius: 50,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('🐶'), findsOneWidget);

    repo.completers['u1/avatar.jpg']!.complete(_pngBytes);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(Image), findsOneWidget);

    for (var i = 0; i < 5; i++) {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [petsRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            home: Scaffold(
              body: PetPhotoAvatar(
                photoPath: 'u1/avatar.jpg',
                fallbackSpecies: i.isEven ? 'Cat' : 'Dog',
                radius: 50,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
    expect(repo.downloadCounts['u1/avatar.jpg'], 1);
  });

  testWidgets('PetPhotoImage and PetPhotoAvatar share one in-flight download '
      'and render across rebuilds', (tester) async {
    final repo = _FakePetsRepo([])..manualComplete = true;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [petsRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                Expanded(
                  child: PetPhotoImage(
                    photoPath: 'u1/shared.jpg',
                    fallbackSpecies: 'Cat',
                  ),
                ),
                PetPhotoAvatar(
                  photoPath: 'u1/shared.jpg',
                  fallbackSpecies: 'Cat',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    repo.completers['u1/shared.jpg']!.complete(_pngBytes);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(Image), findsNWidgets(2));
    expect(repo.downloadCounts['u1/shared.jpg'], 1);
  });

  testWidgets('Profile -> Pet Details -> Edit Pet with stored photos survives '
      'repeated open/back in dark theme (FR-PET-04, FR-FILE-06)', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final pets = [
      _petWithPhoto('pet-1', 'Buddy 2'),
      Pet(
        id: 'pet-2',
        ownerId: 'u1',
        name: 'snap',
        species: 'Dog',
        gender: 'Unknown',
        photoPath: 'u1/pet-2.jpg',
      ),
    ];
    final repo = _FakePetsRepo(pets);

    final router = GoRouter(
      initialLocation: ProfileScreen.path,
      routes: [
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
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              PawPalShell(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/home',
                  builder: (_, _) => const Scaffold(body: Text('HomeStub')),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/schedule',
                  builder: (_, _) => const Scaffold(body: Text('ScheduleStub')),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/explore',
                  builder: (_, _) => const Scaffold(body: Text('ExploreStub')),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: ProfileScreen.path,
                  builder: (_, _) => const ProfileScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectivityProvider.overrideWith(
            (ref) => Stream.value(ConnectivityResult.wifi),
          ),
          petsRepositoryProvider.overrideWithValue(repo),
          recordsRepositoryProvider.overrideWithValue(_FakeRecordsRepo()),
        ],
        child: MaterialApp.router(
          theme: AppTheme.dark,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (var round = 0; round < 3; round++) {
      await tester.tap(find.text('snap'));
      await tester.pumpAndSettle();

      expect(find.byType(PetDetailScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(
        find.descendant(
          of: find.byType(PetDetailScreen),
          matching: find.byType(Image),
        ),
        findsWidgets,
      );

      if (round == 1) {
        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();
        expect(find.byType(EditPetScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(find.byType(PetDetailScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.byType(PetDetailScreen), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('PetDetailScreen auto-pops when its pet is deleted (FR-PET-10)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final pets = [_petWithPhoto('pet-1', 'Buddy 2')];
    final repo = _FakePetsRepo(pets);
    final router = GoRouter(
      initialLocation: ProfileScreen.path,
      routes: [
        GoRoute(
          path: '${PetDetailScreen.path}/:petId',
          builder: (context, state) => PetDetailScreen(
            petId: state.pathParameters['petId']!,
            initialPet: state.extra as Pet?,
          ),
        ),
        GoRoute(
          path: ProfileScreen.path,
          builder: (_, _) => const ProfileScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectivityProvider.overrideWith(
            (ref) => Stream.value(ConnectivityResult.wifi),
          ),
          petsRepositoryProvider.overrideWithValue(repo),
          recordsRepositoryProvider.overrideWithValue(_FakeRecordsRepo()),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buddy 2'));
    await tester.pumpAndSettle();
    expect(find.byType(PetDetailScreen), findsOneWidget);

    repo.pets.clear();
    final context = tester.element(find.byType(PetDetailScreen));
    ProviderScope.containerOf(context).invalidate(petsListProvider);
    await tester.pumpAndSettle();

    expect(find.byType(PetDetailScreen), findsNothing);
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PetPhotoAvatar retries a failed (null) download on later rebuild', (
    tester,
  ) async {
    final repo = _FakePetsRepo([])..manualComplete = true;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [petsRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(
          home: Scaffold(
            body: PetPhotoAvatar(
              photoPath: 'u1/retry-null.jpg',
              fallbackSpecies: 'Cat',
              radius: 50,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    repo.completers['u1/retry-null.jpg']!.complete(null);
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [petsRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(
          home: Scaffold(
            body: PetPhotoAvatar(
              photoPath: 'u1/retry-null.jpg',
              fallbackSpecies: 'Cat',
              radius: 40,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(repo.downloadCounts['u1/retry-null.jpg'], 2);
    repo.completers['u1/retry-null.jpg']!.complete(_pngBytes);
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Deleting pet from Edit Pet pops both Edit and Pet Detail (FR-PET-10)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final repo = _FakePetsRepo([
      _petWithPhoto('pet-1', 'Milo'),
      _petWithPhoto('pet-2', 'Luna'),
    ]);
    final router = GoRouter(
      initialLocation: ProfileScreen.path,
      routes: [
        GoRoute(
          path: ProfileScreen.path,
          builder: (_, _) => const ProfileScreen(),
        ),
        GoRoute(
          path: '${PetDetailScreen.path}/:petId',
          builder: (_, state) => PetDetailScreen(
            petId: state.pathParameters['petId']!,
            initialPet: state.extra as Pet?,
          ),
        ),
        GoRoute(
          path: EditPetScreen.path,
          builder: (_, state) => EditPetScreen(pet: state.extra as Pet),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectivityProvider.overrideWith(
            (ref) => Stream.value(ConnectivityResult.wifi),
          ),
          petsRepositoryProvider.overrideWithValue(repo),
          recordsRepositoryProvider.overrideWithValue(_FakeRecordsRepo()),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Milo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.byType(EditPetScreen), findsOneWidget);

    await tester.tap(find.text('Remove Pet Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete Profile'));
    await tester.pumpAndSettle();

    expect(find.byType(EditPetScreen), findsNothing);
    expect(find.byType(PetDetailScreen), findsNothing);
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('Milo'), findsNothing);
    expect(find.text('Luna'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Deletion resolved while Edit Pet is on top pops detail after Edit closes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final pets = [_petWithPhoto('pet-1', 'Milo')];
    final repo = _FakePetsRepo(pets);
    final router = GoRouter(
      initialLocation: ProfileScreen.path,
      routes: [
        GoRoute(
          path: ProfileScreen.path,
          builder: (_, _) => const ProfileScreen(),
        ),
        GoRoute(
          path: '${PetDetailScreen.path}/:petId',
          builder: (_, state) => PetDetailScreen(
            petId: state.pathParameters['petId']!,
            initialPet: state.extra as Pet?,
          ),
        ),
        GoRoute(
          path: EditPetScreen.path,
          builder: (_, state) => EditPetScreen(pet: state.extra as Pet),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectivityProvider.overrideWith(
            (ref) => Stream.value(ConnectivityResult.wifi),
          ),
          petsRepositoryProvider.overrideWithValue(repo),
          recordsRepositoryProvider.overrideWithValue(_FakeRecordsRepo()),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Milo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.byType(EditPetScreen), findsOneWidget);

    repo.pets.clear();
    ProviderScope.containerOf(
      tester.element(find.byType(EditPetScreen)),
    ).invalidate(petsListProvider);
    await tester.pump(const Duration(milliseconds: 500));

    // The route above Pet Detail must NOT be popped by Pet Detail's listener.
    expect(find.byType(EditPetScreen), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();

    expect(find.byType(PetDetailScreen), findsNothing);
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
