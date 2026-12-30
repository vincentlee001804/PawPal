import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/media/image_compress.dart';
import 'package:pawpal/core/offline/offline_cache_service.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/core/supabase_provider.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final petsRepositoryProvider =
    Provider<PetsRepository>((ref) => PetsRepository(ref));

class PetsRepository {
  PetsRepository(this._ref);

  final Ref? _ref;

  static const String entityType = 'pet';

  SupabaseClient? get _client => _ref?.read(supabaseClientProvider);

  String? get _accountId {
    final client = _client;
    if (client == null) return null;
    return client.auth.currentUser?.id;
  }

  OfflineCacheService? get _cache => _ref?.read(offlineCacheProvider);

  bool get _isOffline {
    if (_ref == null) return false;
    return _ref.read(isOfflineProvider);
  }

  /// Fetches pet list for the current user. Falls back to offline cache if offline.
  Future<List<Pet>> fetchPets() async {
    final client = _client;
    final accountId = _accountId;

    if (client == null || accountId == null || _isOffline) {
      if (accountId != null && _cache != null) {
        return _cachedPetsSorted(accountId);
      }
      return const [];
    }

    try {
      final List<dynamic> response = await client
          .from('pets')
          .select()
          .eq('owner_id', accountId)
          .order('name', ascending: true);

      final pets = response
          .map((r) => Pet.fromJson(r as Map<String, dynamic>))
          .toList();

      final activeCache = _ref!.read(offlineCacheProvider);
      await activeCache.syncFullCollection(
        accountId: accountId,
        entityType: entityType,
        payloadsById: {for (final pet in pets) pet.id: pet.toJson()},
      );

      return pets;
    } catch (_) {
      if (_cache != null) return _cachedPetsSorted(accountId);
      return const [];
    }
  }

  Future<List<Pet>> _cachedPetsSorted(String accountId) async {
    final cache = _cache;
    if (cache == null) return const [];
    final cached = await cache.list(
      accountId: accountId,
      entityType: entityType,
    );
    return cached.map((c) => Pet.fromJson(c.payload)).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// Fetches a single pet profile by ID.
  Future<Pet?> fetchPetById(String petId) async {
    final client = _client;
    final accountId = _accountId;

    if (client == null || accountId == null || _isOffline) {
      final cache = _cache;
      if (accountId != null && cache != null) {
        final cached = await cache.get(
          accountId: accountId,
          entityType: entityType,
          entityId: petId,
        );
        if (cached != null) return Pet.fromJson(cached.payload);
      }
      return null;
    }

    try {
      final Map<String, dynamic>? res = await client
          .from('pets')
          .select()
          .eq('id', petId)
          .eq('owner_id', accountId)
          .maybeSingle();

      if (res == null) return null;
      final pet = Pet.fromJson(res);

      final activeCache = _ref!.read(offlineCacheProvider);
      await activeCache.put(
        accountId: accountId,
        entityType: entityType,
        entityId: pet.id,
        payload: pet.toJson(),
      );

      return pet;
    } catch (_) {
      final cache = _cache;
      if (cache != null) {
        final cached = await cache.get(
          accountId: accountId,
          entityType: entityType,
          entityId: petId,
        );
        if (cached != null) return Pet.fromJson(cached.payload);
      }
      return null;
    }
  }

  /// Creates a new pet profile. Requires internet (FR-OFF-02).
  Future<Pet> createPet(
    Pet pet, {
    Uint8List? photoBytes,
    String? photoMimeType,
  }) async {
    if (_isOffline) {
      throw StateError('Creating a pet profile requires an internet connection.');
    }

    final client = _client;
    final accountId = _accountId;

    String? photoPath = pet.photoPath;

    if (client != null && photoBytes != null) {
      final mime = photoMimeType ?? 'image/jpeg';
      ImageCompressor.validate(mimeType: mime, sizeBytes: photoBytes.length);
      final ext = mime == 'image/png' ? 'png' : 'jpg';
      final path = '$accountId/pet_${DateTime.now().millisecondsSinceEpoch}.$ext';

      await client.storage.from('pet-photos').uploadBinary(
            path,
            photoBytes,
            fileOptions: FileOptions(contentType: mime, upsert: true),
          );
      // FR-FILE-06: the bucket is private, so only the path is stored;
      // bytes are fetched on demand via [downloadPetPhoto].
      photoPath = path;
    }

    final petToSave = pet.copyWith(
      ownerId: accountId ?? pet.ownerId,
      photoPath: photoPath,
    );

    if (client == null) {
      return petToSave;
    }

    final data = petToSave.toJson();
    if (data['id'] == null || (data['id'] as String).isEmpty) {
      data.remove('id');
    }

    final Map<String, dynamic> insertedRow = await client
        .from('pets')
        .insert(data)
        .select()
        .single();

    final createdPet = Pet.fromJson(insertedRow);

    final cache = _cache;
    if (accountId != null && cache != null) {
      await cache.put(
        accountId: accountId,
        entityType: entityType,
        entityId: createdPet.id,
        payload: createdPet.toJson(),
      );
    }

    return createdPet;
  }

  /// Updates an existing pet profile. Requires internet (FR-OFF-02).
  Future<Pet> updatePet(
    Pet pet, {
    Uint8List? photoBytes,
    String? photoMimeType,
    bool removePhoto = false,
  }) async {
    if (_isOffline) {
      throw StateError('Editing pet profile requires an internet connection.');
    }

    final client = _client;
    final accountId = _accountId;

    final previousPhotoPath = pet.photoPath;
    String? photoPath = pet.photoPath;

    if (removePhoto) {
      photoPath = null;
    } else if (client != null && photoBytes != null) {
      final mime = photoMimeType ?? 'image/jpeg';
      ImageCompressor.validate(mimeType: mime, sizeBytes: photoBytes.length);
      final ext = mime == 'image/png' ? 'png' : 'jpg';
      final path = '$accountId/pet_${pet.id}_${DateTime.now().millisecondsSinceEpoch}.$ext';

      await client.storage.from('pet-photos').uploadBinary(
            path,
            photoBytes,
            fileOptions: FileOptions(contentType: mime, upsert: true),
          );
      photoPath = path;
    }

    final updatedPet = pet.copyWith(
      photoPath: photoPath,
      clearPhotoPath: photoPath == null,
    );

    if (client == null) {
      return updatedPet;
    }

    final Map<String, dynamic> updatedRow = await client
        .from('pets')
        .update(updatedPet.toJson())
        .eq('id', pet.id)
        .select()
        .single();

    final resultPet = Pet.fromJson(updatedRow);

    // FR-PET-10: clean the replaced/removed old photo object after the DB row
    // now points to the new (or null) path. Best-effort — never fail a saved
    // profile update on an old-blob cleanup hiccup.
    if (previousPhotoPath != null &&
        previousPhotoPath != resultPet.photoPath) {
      try {
        await client.storage
            .from('pet-photos')
            .remove([previousPhotoPath]);
      } catch (_) {}
    }

    final cache = _cache;
    if (accountId != null && cache != null) {
      await cache.put(
        accountId: accountId,
        entityType: entityType,
        entityId: resultPet.id,
        payload: resultPet.toJson(),
      );
    }

    return resultPet;
  }

  /// Fetches photo bytes from the private 'pet-photos' bucket through the
  /// authenticated API (RLS allows the owner). Returns null on any
  /// failure so the UI can fall back to the species emoji.
  Future<Uint8List?> downloadPetPhoto(String path) async {
    final client = _client;
    if (client == null) return null;
    try {
      return await client.storage.from('pet-photos').download(path);
    } catch (_) {
      return null;
    }
  }

  /// Deletes a pet profile and cascades deletion (FR-PET-10). Requires internet (FR-OFF-02).
  Future<void> deletePet(String petId) async {
    if (_isOffline) {
      throw StateError('Deleting pet profile requires an internet connection.');
    }

    final client = _client;
    final accountId = _accountId;

    if (client != null) {
      // Hard Rule 8: remove the photo object from Storage too — the pets row
      // cascades to child data in the database, but Storage objects are not.
      final row = await client
          .from('pets')
          .select('photo_path')
          .eq('id', petId)
          .maybeSingle();
      final photoPath = row?['photo_path'] as String?;
      if (photoPath != null) {
        await client.storage.from('pet-photos').remove([photoPath]);
      }

      // FR-PET-10 / Hard Rule 8: child appointment/vaccination rows cascade
      // via DB FKs, but record_attachments.record_id is polymorphic (no FK) and
      // Storage objects live outside DB cascades. Fetch child IDs and remove
      // their attachments rows and Storage files before deleting the pet row.
      for (final (table, recordType) in [
        ('appointments', 'appointment'),
        ('vaccination_records', 'vaccination'),
      ]) {
        final childRows = await client
            .from(table)
            .select('id')
            .eq('pet_id', petId);
        final recordIds = [
          for (final r in childRows) (r as Map)['id'] as String,
        ];
        if (recordIds.isEmpty) continue;

        final attRows = await client
            .from('record_attachments')
            .select('id, file_path')
            .eq('record_type', recordType)
            .inFilter('record_id', recordIds);
        if (attRows.isEmpty) continue;

        final paths = [
          for (final a in attRows)
            if ((a as Map)['file_path'] is String) a['file_path'] as String,
        ];
        if (paths.isNotEmpty) {
          await client.storage.from('record-attachments').remove(paths);
        }
        await client.from('record_attachments').delete().inFilter(
          'id',
          [for (final a in attRows) (a as Map)['id'] as String],
        );
      }

      await client.from('pets').delete().eq('id', petId);
    }

    final cache = _cache;
    if (accountId != null && cache != null) {
      // Drop the cached row too — a stale cache entry would resurrect the
      // deleted pet on offline reads until the 7-day TTL (FR-PET-10).
      await cache.delete(
          accountId: accountId, entityType: entityType, entityId: petId);
      for (final type in [
        'care_activities',
        'care_occurrences',
        'appointments',
        'vaccinations',
      ]) {
        await cache.removeWhere(
          accountId: accountId,
          entityType: type,
          test: (c) => c.payload['pet_id'] == petId,
        );
      }
    }
  }
}
