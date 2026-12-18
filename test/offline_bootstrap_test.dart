import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/profile/view_model/profile_controller.dart';

class _FakePetsRepo extends PetsRepository {
  _FakePetsRepo() : super(null);

  @override
  Future<List<Pet>> fetchPets() async => [
        Pet(
          id: 'p1',
          ownerId: 'u1',
          name: 'Buddy',
          species: 'Dog',
          dobType: 'unknown',
          gender: 'Unknown',
        ),
      ];
}

void main() {
  test('bootstrap window before first connectivity event is not treated as offline',
      () async {
    final controller = StreamController<ConnectivityResult>();
    addTearDown(controller.close);
    final container = ProviderContainer(overrides: [
      connectivityProvider.overrideWith((ref) => controller.stream),
    ]);
    addTearDown(container.dispose);

    container.listen(connectivityProvider, (_, _) {});
    expect(container.read(isOfflineProvider), isFalse);

    controller.add(ConnectivityResult.none);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(isOfflineProvider), isTrue);

    controller.add(ConnectivityResult.wifi);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(isOfflineProvider), isFalse);
  });

  test('petsListProvider loads pets without waiting for connectivity', () async {
    final container = ProviderContainer(overrides: [
      petsRepositoryProvider.overrideWithValue(_FakePetsRepo()),
    ]);
    addTearDown(container.dispose);

    final pets = await container.read(petsListProvider.future);
    expect(pets.map((p) => p.name), ['Buddy']);
  });
}
