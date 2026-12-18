import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/offline/key_value_store.dart';
import 'package:pawpal/core/offline/offline_cache_service.dart';
import 'package:pawpal/core/offline/sqflite_store.dart';
import 'package:sqflite/sqflite.dart';

/// Device connectivity stream (FR-OFF-06). connectivity_plus v6 emits a list
/// of active results; we collapse it to the single most relevant one.
final connectivityProvider = StreamProvider<ConnectivityResult>((ref) =>
    Connectivity()
        .onConnectivityChanged
        .map((results) => results.isEmpty ? ConnectivityResult.none : results.first));

/// True when the device has no network. Repositories check this to choose
/// between Supabase and the read-only cache (SRS §9.1).
final isOfflineProvider = Provider<bool>((ref) {
  // `.value` is null until the first connectivity event arrives: during that
  // bootstrap window let repositories try the network and fall back to cache
  // on failure, rather than caching an empty offline read (FR-OFF-06).
  final result = ref.watch(connectivityProvider).value;
  return result == ConnectivityResult.none;
});

/// Lazily-opened sqflite store (single app cache database).
final _storeProvider = FutureProvider<KeyValueStore>((ref) async {
  final factory = databaseFactory;
  final path =
      await factory.getDatabasesPath().then((p) => '$p/pawpal_cache.db');
  return SqfliteKeyValueStore.open(path);
});

/// The offline cache service. A memory-backed instance is used until the
/// database finishes opening so reads before init behave consistently.
final offlineCacheProvider = Provider<OfflineCacheService>((ref) {
  final service = OfflineCacheService(MemoryKeyValueStore());
  ref.watch(_storeProvider).whenData((store) {
    service
      ..bind(store)
      ..pruneExpired();
  });
  return service;
});
