import 'dart:convert';

import 'package:pawpal/core/offline/key_value_store.dart';

/// A cache hit with staleness information (FR-DASH-06: cached data that may
/// be stale is visually distinguished from fresh data).
class CachedItem {
  const CachedItem({
    required this.entityId,
    required this.payload,
    required this.cachedAt,
    required this.isStale,
  });

  final String entityId;
  final Map<String, dynamic> payload;
  final DateTime cachedAt;
  final bool isStale;
}

/// Read-only offline cache policy (FR-OFF-01..08):
///
/// - 7-day expiry; expired reads return null and the row is dropped
///   (FR-OFF-04).
/// - Account-scoped: every read/write is keyed by the signed-in account, so
///   data left after logout is never visible to another account (FR-OFF-07).
/// - [clearAccount] wipes everything on account deletion (FR-OFF-08).
///
/// Writes from the device are performed only when online — this service is
/// fed by repositories after a successful fetch (FR-OFF-02: offline is
/// read-only).
class OfflineCacheService {
  OfflineCacheService(
    this._store, {
    this.ttl = const Duration(days: 7),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  KeyValueStore _store;
  final Duration ttl;
  final DateTime Function() _clock;

  /// Swaps the backing store once the database finishes opening. Not for
  /// feature code — bootstrap only.
  void bind(KeyValueStore store) => _store = store;

  Future<void> put({
    required String accountId,
    required String entityType,
    required String entityId,
    required Map<String, dynamic> payload,
  }) =>
      _store.upsert(CacheRow(
        accountId: accountId,
        entityType: entityType,
        entityId: entityId,
        payload: jsonEncode(payload),
        cachedAtMillis: _clock().millisecondsSinceEpoch,
      ));

  /// Reconciles a full per-account collection after a successful online
  /// fetch: removes cached rows missing from [payloadsById] (within
  /// [filterPetId] scope when given) and writes current rows (FR-OFF-01/03).
  Future<void> syncFullCollection({
    required String accountId,
    required String entityType,
    required Map<String, Map<String, dynamic>> payloadsById,
    String? filterPetId,
  }) async {
    await removeWhere(
      accountId: accountId,
      entityType: entityType,
      test: (c) =>
          (filterPetId == null || c.payload['pet_id'] == filterPetId) &&
          !payloadsById.containsKey(c.entityId),
    );
    for (final entry in payloadsById.entries) {
      await put(
        accountId: accountId,
        entityType: entityType,
        entityId: entry.key,
        payload: entry.value,
      );
    }
  }

  /// Reconciles cached rows inside a fetched time window only, so deleted,
  /// excluded or regenerated (new UUID) rows inside the window never resurface
  /// or duplicate offline, while cached rows outside the window stay (FR-OFF-01).
  Future<void> syncWindowCollection({
    required String accountId,
    required String entityType,
    required Map<String, Map<String, dynamic>> payloadsById,
    required DateTime windowStartUtc,
    required DateTime windowEndUtc,
    String dueAtKey = 'due_at',
    String? filterPetId,
  }) async {
    await removeWhere(
      accountId: accountId,
      entityType: entityType,
      test: (c) {
        if (payloadsById.containsKey(c.entityId)) return false;
        if (filterPetId != null && c.payload['pet_id'] != filterPetId) {
          return false;
        }
        final raw = c.payload[dueAtKey];
        final due = raw is String ? DateTime.tryParse(raw)?.toUtc() : null;
        if (due == null ||
            due.isBefore(windowStartUtc) ||
            due.isAfter(windowEndUtc)) {
          return false;
        }
        return true;
      },
    );
    for (final entry in payloadsById.entries) {
      await put(
        accountId: accountId,
        entityType: entityType,
        entityId: entry.key,
        payload: entry.value,
      );
    }
  }

  /// Removes cached rows for [accountId] and [entityType] matching [test].
  Future<int> removeWhere({
    required String accountId,
    required String entityType,
    required bool Function(CachedItem cached) test,
  }) async {
    final rows = await _store.list(accountId, entityType);
    var removed = 0;
    for (final row in rows) {
      var shouldRemove = true;
      try {
        shouldRemove = test(_toItem(row));
      } catch (_) {
        shouldRemove = true;
      }
      if (shouldRemove) {
        await _store.delete(accountId, entityType, row.entityId);
        removed++;
      }
    }
    return removed;
  }

  /// Returns the item, or null when missing or expired.
  Future<CachedItem?> get({
    required String accountId,
    required String entityType,
    required String entityId,
  }) async {
    final row = await _store.get(accountId, entityType, entityId);
    if (row == null) return null;
    final item = _toItem(row);
    if (item.isStale) {
      await _store.delete(accountId, entityType, entityId);
      return null;
    }
    return item;
  }

  /// All unexpired items of a type, newest first.
  Future<List<CachedItem>> list({
    required String accountId,
    required String entityType,
  }) async {
    final rows = await _store.list(accountId, entityType);
    final items = rows.map(_toItem).toList();
    final fresh = items.where((i) => !i.isStale).toList()
      ..sort((a, b) => b.cachedAt.compareTo(a.cachedAt));
    // Drop expired rows opportunistically.
    if (fresh.length != items.length) {
      await pruneExpired();
    }
    return fresh;
  }

  Future<int> pruneExpired() => _store.deleteExpired(
      _clock().subtract(ttl).millisecondsSinceEpoch);

  /// Drops one cached item, e.g. after the entity was deleted server-side
  /// (FR-PET-10 cascade) so the read-only cache never resurrects it.
  Future<void> delete({
    required String accountId,
    required String entityType,
    required String entityId,
  }) =>
      _store.delete(accountId, entityType, entityId);

  Future<void> clearAccount(String accountId) => _store.clearAccount(accountId);

  bool isStaleMillis(int cachedAtMillis) =>
      _clock().millisecondsSinceEpoch - cachedAtMillis > ttl.inMilliseconds;

  CachedItem _toItem(CacheRow row) => CachedItem(
        entityId: row.entityId,
        payload: jsonDecode(row.payload) as Map<String, dynamic>,
        cachedAt:
            DateTime.fromMillisecondsSinceEpoch(row.cachedAtMillis),
        isStale: isStaleMillis(row.cachedAtMillis),
      );
}
