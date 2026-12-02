import 'package:pawpal/core/offline/key_value_store.dart';
import 'package:sqflite/sqflite.dart';

/// Sqflite-backed [KeyValueStore]. One generic table covers all cacheable
/// entities (pets, schedules, service listings — FR-OFF-01/03); entity
/// payloads stay JSON so the schema rarely changes.
class SqfliteKeyValueStore implements KeyValueStore {
  SqfliteKeyValueStore(this._db);

  final Database _db;

  static const _table = 'cache_entries';

  static Future<SqfliteKeyValueStore> open(String path) async {
    final db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) => db.execute('''
        CREATE TABLE $_table (
          account_id TEXT NOT NULL,
          entity_type TEXT NOT NULL,
          entity_id TEXT NOT NULL,
          payload TEXT NOT NULL,
          cached_at INTEGER NOT NULL,
          PRIMARY KEY (account_id, entity_type, entity_id)
        )
      '''),
    );
    return SqfliteKeyValueStore(db);
  }

  @override
  Future<void> upsert(CacheRow row) => _db.insert(
        _table,
        {
          'account_id': row.accountId,
          'entity_type': row.entityType,
          'entity_id': row.entityId,
          'payload': row.payload,
          'cached_at': row.cachedAtMillis,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  @override
  Future<CacheRow?> get(
      String accountId, String entityType, String entityId) async {
    final rows = await _db.query(
      _table,
      where: 'account_id = ? AND entity_type = ? AND entity_id = ?',
      whereArgs: [accountId, entityType, entityId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _fromMap(rows.first);
  }

  @override
  Future<List<CacheRow>> list(String accountId, String entityType) async {
    final rows = await _db.query(
      _table,
      where: 'account_id = ? AND entity_type = ?',
      whereArgs: [accountId, entityType],
      orderBy: 'cached_at DESC',
    );
    return rows.map(_fromMap).toList();
  }

  @override
  Future<int> delete(String accountId, String entityType,
          [String? entityId]) =>
      _db.delete(
        _table,
        where: entityId == null
            ? 'account_id = ? AND entity_type = ?'
            : 'account_id = ? AND entity_type = ? AND entity_id = ?',
        whereArgs:
            entityId == null ? [accountId, entityType] : [accountId, entityType, entityId],
      );

  @override
  Future<int> deleteExpired(int olderThanMillis) => _db.delete(
        _table,
        where: 'cached_at < ?',
        whereArgs: [olderThanMillis],
      );

  @override
  Future<void> clearAccount(String accountId) =>
      _db.delete(_table, where: 'account_id = ?', whereArgs: [accountId]);

  @override
  Future<void> close() => _db.close();

  CacheRow _fromMap(Map<String, Object?> m) => CacheRow(
        accountId: m['account_id'] as String,
        entityType: m['entity_type'] as String,
        entityId: m['entity_id'] as String,
        payload: m['payload'] as String,
        cachedAtMillis: m['cached_at'] as int,
      );
}
