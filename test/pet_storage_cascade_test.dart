import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:pawpal/core/offline/key_value_store.dart';
import 'package:pawpal/core/offline/offline_cache_service.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/core/supabase_provider.dart';
import 'package:pawpal/features/profile/data/pets_repository.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _Recorded {
  _Recorded(this.method, this.path, this.query, this.body);
  final String method;
  final String path;
  final String query;
  final String body;
}

class _MockDbHttpClient extends http.BaseClient {
  final calls = <_Recorded>[];
  bool failDbUpdate = false;
  bool failPetFetch = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = await request.finalize().bytesToString();
    final path = request.url.path;
    final query = Uri.decodeComponent(request.url.query);
    calls.add(_Recorded(request.method, path, query, body));

    http.StreamedResponse jsonResponse(
      Object jsonBody, {
      int status = 200,
      Map<String, String>? extraHeaders,
    }) {
      final bytes = utf8.encode(jsonEncode(jsonBody));
      return http.StreamedResponse(
        Stream<List<int>>.value(bytes),
        status,
        request: request,
        headers: {
          'content-type': 'application/json',
          if (jsonBody is Map) 'content-range': '0-0/1',
          ...?extraHeaders,
        },
      );
    }

    // Storage REST endpoints
    if (path.contains('/storage/v1/object/')) {
      if (request.method == 'DELETE') {
        return jsonResponse(<dynamic>[]);
      }
      return jsonResponse({'Key': 'mock-upload-key'});
    }

    // PostgREST endpoints
    if (path == '/rest/v1/appointments' && request.method == 'GET') {
      return jsonResponse([
        {'id': 'appt-1'},
        {'id': 'appt-2'},
      ]);
    }
    if (path == '/rest/v1/vaccination_records' && request.method == 'GET') {
      return jsonResponse([
        {'id': 'vac-1'},
      ]);
    }
    if (path == '/rest/v1/record_attachments') {
      if (request.method == 'GET') {
        if (query.contains('record_type=eq.appointment')) {
          return jsonResponse([
            {'id': 'att-a1', 'file_path': 'u1/a1.jpg'},
            {'id': 'att-a2', 'file_path': 'u1/a2.jpg'},
          ]);
        }
        return jsonResponse([
          {'id': 'att-v1', 'file_path': 'u1/v1.jpg'},
        ]);
      }
      if (request.method == 'DELETE') {
        return jsonResponse(<dynamic>[]);
      }
    }
    if (path == '/rest/v1/pets') {
      if (request.method == 'GET') {
        return jsonResponse({'photo_path': 'u1/cover.jpg'});
      }
      if (request.method == 'PATCH') {
        if (failDbUpdate) {
          return jsonResponse(
            {'message': 'RLS denied', 'code': '42501', 'details': '', 'hint': ''},
            status: 403,
          );
        }
        final m = (jsonDecode(body) as Map).cast<String, dynamic>();
        final out = <String, dynamic>{
          'id': 'pet-1',
          'owner_id': 'u1',
          'name': m['name'] ?? 'Milo',
          'species': m['species'] ?? 'dog',
          'gender': m['gender'] ?? 'male',
          'birth_is_estimate': false,
          'photo_path': m['photo_path'],
        };
        return jsonResponse(out);
      }
      if (request.method == 'DELETE') {
        return jsonResponse(<dynamic>[]);
      }
    }

    return jsonResponse(<dynamic>[]);
  }
}

Pet _pet() => Pet(
      id: 'pet-1',
      ownerId: 'u1',
      name: 'Milo',
      species: 'Dog',
      gender: 'Male',
      photoPath: 'u1/old-cover.jpg',
    );

void main() {
  Future<({PetsRepository repo, _MockDbHttpClient http, SupabaseClient client, ProviderContainer container})>
      setup({bool failDbUpdate = false}) async {
    final mockHttp = _MockDbHttpClient()..failDbUpdate = failDbUpdate;
    final client = SupabaseClient(
      'https://mock.supabase.co',
      'anon-test-key',
      httpClient: mockHttp,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    final container = ProviderContainer(overrides: [
      supabaseClientProvider.overrideWithValue(client),
      isOfflineProvider.overrideWithValue(false),
      offlineCacheProvider.overrideWithValue(
          OfflineCacheService(MemoryKeyValueStore())),
    ]);
    addTearDown(() async {
      container.dispose();
      client.dispose();
      mockHttp.close();
    });
    return (
      repo: container.read(petsRepositoryProvider),
      http: mockHttp,
      client: client,
      container: container,
    );
  }

  List<String> deletedStoragePrefixes(_MockDbHttpClient h, String bucket) {
    final result = <String>[];
    for (final c in h.calls) {
      if (c.path.contains('/storage/v1/object/$bucket') && c.method == 'DELETE') {
        final m = jsonDecode(c.body) as Map;
        result.addAll((m['prefixes'] as List).cast<String>());
      }
    }
    return result;
  }

  test('deletePet removes cover photo, child attachment files & rows before pet row (FR-PET-10)', () async {
    final s = await setup();
    await s.repo.deletePet('pet-1');

    expect(deletedStoragePrefixes(s.http, 'pet-photos'), contains('u1/cover.jpg'));
    expect(
      deletedStoragePrefixes(s.http, 'record-attachments'),
      containsAll(['u1/a1.jpg', 'u1/a2.jpg', 'u1/v1.jpg']),
    );

    final attDeletes = s.http.calls
        .where((c) => c.path == '/rest/v1/record_attachments' && c.method == 'DELETE')
        .map((c) => c.query)
        .join(' ');
    for (final id in ['att-a1', 'att-a2', 'att-v1']) {
      expect(attDeletes, contains(id));
    }

    int indexOf(bool Function(_Recorded) f) =>
        s.http.calls.indexWhere(f);
    final petDeleteIdx = indexOf((c) => c.path == '/rest/v1/pets' && c.method == 'DELETE');
    final lastAttStorageIdx = s.http.calls.lastIndexWhere(
        (c) => c.path.contains('/record-attachments') && c.method == 'DELETE');
    final lastAttRowDeleteIdx = s.http.calls.lastIndexWhere(
        (c) => c.path == '/rest/v1/record_attachments' && c.method == 'DELETE');
    expect(petDeleteIdx, greaterThan(0));
    expect(petDeleteIdx, greaterThan(lastAttStorageIdx));
    expect(petDeleteIdx, greaterThan(lastAttRowDeleteIdx));
  });

  test('updatePet removePhoto removes old Storage photo only after DB update succeeds', () async {
    final s = await setup();
    final updated = await s.repo.updatePet(_pet(), removePhoto: true);
    expect(updated.photoPath, isNull);
    expect(deletedStoragePrefixes(s.http, 'pet-photos'), ['u1/old-cover.jpg']);

    final dbIdx = s.http.calls.indexWhere((c) => c.path == '/rest/v1/pets' && c.method == 'PATCH');
    final storageIdx = s.http.calls.indexWhere(
        (c) => c.path.contains('/pet-photos') && c.method == 'DELETE');
    expect(storageIdx, greaterThan(dbIdx));
  });

  test('updatePet failed DB update never deletes old Storage photo', () async {
    final s = await setup(failDbUpdate: true);
    await expectLater(
      s.repo.updatePet(_pet(), removePhoto: true),
      throwsA(isA<Exception>()),
    );
    expect(deletedStoragePrefixes(s.http, 'pet-photos'), isEmpty);
  });
}
