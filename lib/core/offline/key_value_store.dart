/// One cached row as stored by [KeyValueStore].
class CacheRow {
  const CacheRow({
    required this.accountId,
    required this.entityType,
    required this.entityId,
    required this.payload,
    required this.cachedAtMillis,
  });

  final String accountId;
  final String entityType;
  final String entityId;
  final String payload; // JSON-encoded entity
  final int cachedAtMillis; // epoch millis
}

/// Storage abstraction behind the offline cache. Sqflite on device; an
/// in-memory implementation for tests.
abstract class KeyValueStore {
  Future<void> upsert(CacheRow row);
  Future<CacheRow?> get(String accountId, String entityType, String entityId);
  Future<List<CacheRow>> list(String accountId, String entityType);
  Future<int> delete(String accountId, String entityType, [String? entityId]);
  Future<int> deleteExpired(int olderThanMillis);
  Future<void> clearAccount(String accountId);
  Future<void> close();
}

/// Test/dev store holding rows in memory.
class MemoryKeyValueStore implements KeyValueStore {
  final _rows = <String, CacheRow>{};

  static String _key(String accountId, String entityType, String entityId) =>
      '$accountId|$entityType|$entityId';

  @override
  Future<void> upsert(CacheRow row) async {
    _rows[_key(row.accountId, row.entityType, row.entityId)] = row;
  }

  @override
  Future<CacheRow?> get(
          String accountId, String entityType, String entityId) async =>
      _rows[_key(accountId, entityType, entityId)];

  @override
  Future<List<CacheRow>> list(String accountId, String entityType) async =>
      _rows.values
          .where((r) => r.accountId == accountId && r.entityType == entityType)
          .toList();

  @override
  Future<int> delete(String accountId, String entityType,
      [String? entityId]) async {
    final keys = _rows.values
        .where((r) =>
            r.accountId == accountId &&
            r.entityType == entityType &&
            (entityId == null || r.entityId == entityId))
        .map((r) => _key(r.accountId, r.entityType, r.entityId))
        .toList();
    keys.forEach(_rows.remove);
    return keys.length;
  }

  @override
  Future<int> deleteExpired(int olderThanMillis) async {
    final keys = _rows.values
        .where((r) => r.cachedAtMillis < olderThanMillis)
        .map((r) => _key(r.accountId, r.entityType, r.entityId))
        .toList();
    keys.forEach(_rows.remove);
    return keys.length;
  }

  @override
  Future<void> clearAccount(String accountId) async {
    _rows.removeWhere((_, r) => r.accountId == accountId);
  }

  @override
  Future<void> close() async {}
}
