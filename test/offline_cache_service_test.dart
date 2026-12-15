import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/core/offline/key_value_store.dart';
import 'package:pawpal/core/offline/offline_cache_service.dart';

void main() {
  late MemoryKeyValueStore store;
  late OfflineCacheService cache;
  late DateTime now;

  setUp(() {
    store = MemoryKeyValueStore();
    now = DateTime(2026, 12, 2, 12);
    cache = OfflineCacheService(store, clock: () => now);
  });

  const accountA = 'account-a';
  const accountB = 'account-b';

  group('OfflineCacheService', () {
    test('stores and returns fresh items', () async {
      await cache.put(
          accountId: accountA,
          entityType: 'pets',
          entityId: 'p1',
          payload: {'name': 'Milo'});

      final item = await cache.get(
          accountId: accountA, entityType: 'pets', entityId: 'p1');

      expect(item, isNotNull);
      expect(item!.payload['name'], 'Milo');
      expect(item.isStale, isFalse);
    });

    test('expires data after seven days (FR-OFF-04)', () async {
      await cache.put(
          accountId: accountA,
          entityType: 'pets',
          entityId: 'p1',
          payload: {'name': 'Milo'});

      now = now.add(const Duration(days: 7, hours: 1));

      final item = await cache.get(
          accountId: accountA, entityType: 'pets', entityId: 'p1');
      expect(item, isNull);
      // Expired row is dropped from the store.
      expect(await store.get(accountA, 'pets', 'p1'), isNull);
    });

    test('list excludes expired rows and sorts newest first', () async {
      for (var i = 1; i <= 3; i++) {
        await cache.put(
            accountId: accountA,
            entityType: 'pets',
            entityId: 'p$i',
            payload: {'name': 'pet$i'});
        now = now.add(const Duration(minutes: 1));
      }
      now = now.add(const Duration(days: 8));
      await cache.put(
          accountId: accountA,
          entityType: 'pets',
          entityId: 'fresh',
          payload: {'name': 'fresh'});

      final items = await cache.list(accountId: accountA, entityType: 'pets');
      expect(items.map((i) => i.entityId), ['fresh']);
    });

    test('account-scoped: another account never sees the data (FR-OFF-07)',
        () async {
      await cache.put(
          accountId: accountA,
          entityType: 'pets',
          entityId: 'p1',
          payload: {'name': 'Milo'});

      final foreign = await cache.get(
          accountId: accountB, entityType: 'pets', entityId: 'p1');
      final foreignList =
          await cache.list(accountId: accountB, entityType: 'pets');

      expect(foreign, isNull);
      expect(foreignList, isEmpty);
    });

    test('clearAccount wipes everything (FR-OFF-08)', () async {
      await cache.put(
          accountId: accountA, entityType: 'pets', entityId: 'p1', payload: {});
      await cache.put(
          accountId: accountA,
          entityType: 'services',
          entityId: 's1',
          payload: {});
      await cache.put(
          accountId: accountB, entityType: 'pets', entityId: 'p9', payload: {});

      await cache.clearAccount(accountA);

      expect(await cache.list(accountId: accountA, entityType: 'pets'), isEmpty);
      expect(
          await cache.list(accountId: accountA, entityType: 'services'),
          isEmpty);
      // Other account's data untouched.
      expect(await cache.list(accountId: accountB, entityType: 'pets'),
          hasLength(1));
    });

    test('pruneExpired removes only old rows', () async {
      await cache.put(
          accountId: accountA, entityType: 'pets', entityId: 'old', payload: {});
      now = now.add(const Duration(days: 8));
      await cache.put(
          accountId: accountA,
          entityType: 'pets',
          entityId: 'new',
          payload: {});

      expect(await cache.pruneExpired(), 1);
      expect(await cache.list(accountId: accountA, entityType: 'pets'),
          hasLength(1));
    });

    test('delete drops one cached row (FR-PET-10 cascade)', () async {
      await cache.put(
          accountId: accountA, entityType: 'pets', entityId: 'p1', payload: {});
      await cache.put(
          accountId: accountA, entityType: 'pets', entityId: 'p2', payload: {});

      await cache.delete(
          accountId: accountA, entityType: 'pets', entityId: 'p1');

      expect(await cache.get(accountId: accountA, entityType: 'pets', entityId: 'p1'), isNull);
      expect(await cache.get(accountId: accountA, entityType: 'pets', entityId: 'p2'), isNotNull);
    });
  });
}
