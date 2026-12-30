import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/core/offline/key_value_store.dart';
import 'package:pawpal/core/offline/offline_cache_service.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/auth/data/auth_repository.dart';
import 'package:pawpal/features/auth/view_model/auth_controller.dart';
import 'package:pawpal/features/explore/data/explore_repository.dart';
import 'package:pawpal/features/explore/domain/pet_service.dart';
import 'package:pawpal/features/explore/presentation/widgets/explore_list_view.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/records/presentation/widgets/vaccination_list.dart';
import 'package:pawpal/features/records/view_model/records_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

VaccinationRecord _vacc(String id, String petId, DateTime date, {String? name}) =>
    VaccinationRecord(
      id: id,
      ownerId: 'owner',
      petId: petId,
      vaccineName: name ?? 'V-$id',
      vaccinationDate: date,
      reminderEnabled: false,
      reminderOffsetDays: 7,
    );

class _SwitchingRecordsRepo extends RecordsRepository {
  _SwitchingRecordsRepo() : super(null);

  var switchAccount = false;
  var fetchCount = 0;

  @override
  Future<List<VaccinationRecord>> fetchVaccinations({
    String? petId,
    int offset = 0,
    int? limit,
  }) async {
    fetchCount++;
    final base = switchAccount
        ? [_vacc('b1', 'pet-b', DateTime(2026, 12, 1), name: 'VaccB')]
        : [_vacc('a1', 'pet-a', DateTime(2026, 12, 1), name: 'VaccA')];
    return base;
  }

  @override
  Future<List<Appointment>> fetchAppointments({
    String? petId,
    int offset = 0,
    int? limit,
  }) async =>
      const [];
}

class _FakeAuthRepo extends AuthRepository {
  _FakeAuthRepo()
      : super(SupabaseClient('https://example.invalid', 'anon-test-key'));

  @override
  Future<void> signOut() async {}
}

class _PagedVaccRepo extends RecordsRepository {
  _PagedVaccRepo(this.all) : super(null);

  final List<VaccinationRecord> all;

  @override
  Future<List<VaccinationRecord>> fetchVaccinations({
    String? petId,
    int offset = 0,
    int? limit,
  }) async {
    final filtered = all.where((v) => petId == null || v.petId == petId).toList()
      ..sort((a, b) => b.vaccinationDate.compareTo(a.vaccinationDate));
    return filtered
        .skip(offset)
        .take(limit ?? RecordsRepository.pageSize)
        .toList();
  }

  @override
  Future<List<Appointment>> fetchAppointments({
    String? petId,
    int offset = 0,
    int? limit,
  }) async =>
      const [];
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('OfflineCacheService sync helpers (FR-OFF-01/03)', () {
    test('syncFullCollection drops server-deleted rows and scopes by pet', () async {
      final cache = OfflineCacheService(MemoryKeyValueStore());
      const acct = 'acc-1';

      await cache.put(
          accountId: acct,
          entityType: 'care_activities',
          entityId: 'old-a',
          payload: {'id': 'old-a', 'pet_id': 'pet-a'});
      await cache.put(
          accountId: acct,
          entityType: 'care_activities',
          entityId: 'other-pet',
          payload: {'id': 'other-pet', 'pet_id': 'pet-b'});

      await cache.syncFullCollection(
        accountId: acct,
        entityType: 'care_activities',
        payloadsById: {
          'new-a': {'id': 'new-a', 'pet_id': 'pet-a'},
        },
        filterPetId: 'pet-a',
      );

      final ids = (await cache.list(
              accountId: acct, entityType: 'care_activities'))
          .map((c) => c.entityId)
          .toSet();
      expect(ids, {'new-a', 'other-pet'}); // old-a pruned, pet-b untouched
    });

    test('syncWindowCollection removes regenerated/deleted UUID duplicates inside '
        'window and keeps rows outside window and other accounts', () async {
      final store = MemoryKeyValueStore();
      final cache = OfflineCacheService(store);
      final from = DateTime.utc(2026, 12, 1);
      final to = DateTime.utc(2026, 12, 31, 23, 59);
      DateTime due(int day) => DateTime.utc(2026, 12, day, 10);

      for (final (id, d) in [
        ('old-uuid-1', due(10)),
        ('old-uuid-2', due(11)), // server-deleted/excluded
        ('outside-window', DateTime.utc(2027, 2, 10)),
      ]) {
        await cache.put(
          accountId: 'acc-1',
          entityType: 'care_occurrences',
          entityId: id,
          payload: {'id': id, 'pet_id': 'pet-a', 'due_at': d.toIso8601String()},
        );
      }
      await cache.put(
        accountId: 'acc-2',
        entityType: 'care_occurrences',
        entityId: 'other-account-row',
        payload: {
          'id': 'other-account-row',
          'pet_id': 'pet-a',
          'due_at': due(10).toIso8601String(),
        },
      );

      await cache.syncWindowCollection(
        accountId: 'acc-1',
        entityType: 'care_occurrences',
        payloadsById: {
          'new-uuid-1': {
            'id': 'new-uuid-1',
            'pet_id': 'pet-a',
            'due_at': due(10).toIso8601String(),
          },
        },
        windowStartUtc: from,
        windowEndUtc: to,
      );

      final ids = (await cache.list(
              accountId: 'acc-1', entityType: 'care_occurrences'))
          .map((c) => c.entityId)
          .toSet();
      expect(ids, {'new-uuid-1', 'outside-window'});
      expect(
        (await cache.list(accountId: 'acc-2', entityType: 'care_occurrences'))
            .map((c) => c.entityId),
        ['other-account-row'],
      );
    });
  });

  test('AuthController.signOut invalidates recordsControllerProvider so next '
      'account never sees previous account vaccinations in memory (FR-OFF-07)', () async {
    final records = _SwitchingRecordsRepo();
    final container = ProviderContainer(overrides: [
      authRepositoryProvider.overrideWithValue(_FakeAuthRepo()),
      recordsRepositoryProvider.overrideWithValue(records),
    ]);
    addTearDown(container.dispose);

    final before = await container.read(recordsControllerProvider.future);
    expect(before.vaccinations.single.vaccineName, 'VaccA');

    records.switchAccount = true;
    await container.read(authControllerProvider.notifier).signOut();
    final after = await container.read(recordsControllerProvider.future);

    expect(records.fetchCount, 2);
    expect(after.vaccinations.map((v) => v.vaccineName), ['VaccB']);
    expect(after.vaccinations.any((v) => v.vaccineName == 'VaccA'), isFalse);
  });

  testWidgets('VaccinationCards(petId) queries by pet so records beyond global top 20 '
      'still show and Load older hides on short lists (FR-REC-07/08)', (tester) async {
    final all = <VaccinationRecord>[
      _vacc('pet1-only', 'pet-1', DateTime(2026, 10, 1), name: 'PetOneShot'),
      for (var i = 1; i <= 25; i++)
        _vacc('pet2-$i', 'pet-2', DateTime(2026, 12, i.clamp(1, 28)),
            name: 'PetTwoVacc$i'),
    ];

    Future<void> pumpCards(String petId) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [
          connectivityProvider.overrideWith(
              (ref) => Stream.value(ConnectivityResult.wifi)),
          recordsRepositoryProvider.overrideWithValue(_PagedVaccRepo(all)),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(child: VaccinationCards(petId: petId)),
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await pumpCards('pet-1');
    expect(find.text('PetOneShot'), findsOneWidget);
    expect(find.text('No vaccinations yet.'), findsNothing);
    expect(find.text('Load older records'), findsNothing);

    await pumpCards('pet-2');
    expect(find.text('Load older records'), findsOneWidget);
    await tester.tap(find.text('Load older records'));
    await tester.pumpAndSettle();
    expect(find.text('Load older records'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Offline Explore shows clear online-only message instead of endless '
      'spinner (SRS v1.3 FR-OFF-01)', (tester) async {
    final never = Completer<List<PetService>>().future;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        isOfflineProvider.overrideWithValue(true),
        servicesListProvider.overrideWith((ref) => never),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: ExploreListView()),
      ),
    ));
    await tester.pump();

    expect(find.textContaining('Service listings need internet'), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
