import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/offline/offline_cache_service.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/core/supabase_provider.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/domain/occurrence_engine.dart';
import 'package:pawpal/features/schedule/domain/recurrence_scope_planner.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Schedule data access (FR-SCH-03..13) over Supabase with the read-only
/// offline cache (FR-OFF-01..03), following the lib/README.md playbook:
/// online reads fetch + re-cache; offline reads serve unexpired cache;
/// writes require connectivity (FR-OFF-02).
final scheduleRepositoryProvider =
    Provider<ScheduleRepository>((ref) => ScheduleRepository(ref));

class ScheduleRepository {
  ScheduleRepository(this._ref);

  /// Test seam: a repository with no Riverpod access; tests override all
  /// methods so [_ref] is never touched.
  ScheduleRepository.dummy() : _ref = null;

  final Ref? _ref;

  static const _activityCacheType = 'care_activities';
  static const _occurrenceCacheType = 'care_occurrences';

  SupabaseClient get _client {
    final client = _ref!.read(supabaseClientProvider);
    if (client == null) {
      throw StateError('Backend not configured (missing --dart-define).');
    }
    return client;
  }

  OfflineCacheService get _cache => _ref!.read(offlineCacheProvider);

  bool get _offline => _ref!.read(isOfflineProvider);

  String get _accountId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Not signed in.');
    return id;
  }

  void _requireOnline() {
    if (_offline) {
      throw StateError(
          'Offline — editing needs internet (FR-OFF-02). Your saved data is '
          'still visible.');
    }
  }

  // -------------------------------------------------------------------------
  // Reads (FR-SCH-10/11; FR-OFF offline behaviour)
  // -------------------------------------------------------------------------

  /// Activities, newest start first. Online: fetch + refresh cache.
  /// Offline: unexpired cache only.
  Future<List<CareActivity>> fetchActivities({String? petId}) async {
    if (_offline) return fetchCachedActivities(petId: petId);

    var query = _client
        .from('care_activities')
        .select()
        .eq('owner_id', _accountId);
    if (petId != null) query = query.eq('pet_id', petId);
    final rows = await query.order('starts_at', ascending: false);
    final activities = (rows as List<dynamic>)
        .map((r) => CareActivity.fromJson(r as Map<String, dynamic>))
        .toList();

    await _cache.syncFullCollection(
      accountId: _accountId,
      entityType: _activityCacheType,
      payloadsById: {for (final a in activities) a.id: a.toJson()},
      filterPetId: petId,
    );
    return activities;
  }

  /// Unexpired cached activities (FR-OFF-01); used for offline reads and as
  /// the fallback when the backend is unreachable although the device
  /// reports connectivity (e.g. a paused Supabase project).
  Future<List<CareActivity>> fetchCachedActivities({String? petId}) async {
    final cached = await _cache.list(
        accountId: _accountId, entityType: _activityCacheType);
    return cached
        .map((c) => CareActivity.fromJson(c.payload))
        .where((a) => petId == null || a.petId == petId)
        .toList();
  }

  /// Occurrences in [window], ascending, excluding tombstoned rows.
  Future<List<CareOccurrence>> fetchOccurrences({
    required DateTime from,
    required DateTime to,
    String? petId,
  }) async {
    var query = _client
        .from('care_occurrences')
        .select()
        .eq('owner_id', _accountId)
        .eq('is_excluded', false)
        .gte('due_at', from.toUtc().toIso8601String())
        .lte('due_at', to.toUtc().toIso8601String());
    if (petId != null) query = query.eq('pet_id', petId);
    final rows = await query.order('due_at', ascending: true);
    final occurrences = (rows as List<dynamic>)
        .map((r) => CareOccurrence.fromJson(r as Map<String, dynamic>))
        .toList();

    await _cache.syncWindowCollection(
      accountId: _accountId,
      entityType: _occurrenceCacheType,
      payloadsById: {for (final o in occurrences) o.id: o.toJson()},
      windowStartUtc: from.toUtc(),
      windowEndUtc: to.toUtc(),
      filterPetId: petId,
    );
    return occurrences;
  }

  /// Unexpired cached occurrences in [from, to] (FR-OFF-01); fallback for
  /// offline reads and unreachable-backend reads.
  Future<List<CareOccurrence>> fetchCachedOccurrences({
    required DateTime from,
    required DateTime to,
    String? petId,
  }) async {
    final fromUtc = from.toUtc();
    final toUtc = to.toUtc();
    final cached = await _cache.list(
        accountId: _accountId, entityType: _occurrenceCacheType);
    return cached
        .map((c) => CareOccurrence.fromJson(c.payload))
        .where((o) =>
            !o.dueAt.isBefore(fromUtc) &&
            !o.dueAt.isAfter(toUtc) &&
            (petId == null || o.petId == petId))
        .toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
  }

  // -------------------------------------------------------------------------
  // Materialisation (SRS §12: window-based, idempotent)
  // -------------------------------------------------------------------------

  /// Generates due times in the window and upserts them; the
  /// (activity_id, due_at) unique constraint makes repeats no-ops.
  Future<void> materialize(CareActivity activity, DateTime now) async {
    _requireOnline();
    final window = OccurrenceEngine.defaultWindow(now);
    final dueTimes = OccurrenceEngine.generate(
      startsAt: activity.startsAt,
      recurrence: activity.recurrence,
      windowStart: window.from,
      windowEnd: window.to,
      endsAt: activity.endsAt,
    );
    if (dueTimes.isEmpty) return;

    await _client.from('care_occurrences').upsert(
          dueTimes
              .map((due) => {
                    'activity_id': activity.id,
                    'owner_id': activity.ownerId,
                    'pet_id': activity.petId,
                    'due_at': due.toUtc().toIso8601String(),
                    'status': OccurrenceStatus.pending.jsonValue,
                  })
              .toList(),
          onConflict: 'activity_id,due_at',
          ignoreDuplicates: true,
        );
  }

  // -------------------------------------------------------------------------
  // Writes (FR-OFF-02: online only)
  // -------------------------------------------------------------------------

  Future<CareActivity> createActivity({
    required String petId,
    required CareActivityType type,
    required String title,
    required Recurrence recurrence,
    required DateTime startsAt,
    required ReminderMinutes reminderMinutes,
    String? customType,
    String? medicationName,
    String? notes,
  }) async {
    _requireOnline();
    final row = await _client
        .from('care_activities')
        .insert({
          'owner_id': _accountId,
          'pet_id': petId,
          'type': type.jsonValue,
          'custom_type': customType,
          'title': title,
          'medication_name': medicationName,
          'notes': notes,
          'recurrence': recurrence.jsonValue,
          'starts_at': startsAt.toUtc().toIso8601String(),
          'reminder_minutes': reminderMinutes.minutes,
        })
        .select()
        .single();
    final activity = CareActivity.fromJson(row);
    await materialize(activity, DateTime.now());
    return activity;
  }

  /// Applies a planned recurring edit/delete (FR-SCH-12/13).
  Future<void> applyPlan(RecurrenceEditPlan plan) async {
    _requireOnline();
    switch (plan) {
      case UpdateTemplate(:final activity, :final delete):
        if (delete) {
          // Occurrences cascade; storage cleanup happens at the bucket level.
          await _client.from('care_activities').delete().eq('id', activity.id);
        } else {
          await _client
              .from('care_activities')
              .update(activity.toJson()..remove('id'))
              .eq('id', activity.id);
          // FR-SCH-12: the template changed, so its materialised
          // occurrences are stale (editing 13:33 -> 13:45 left the old
          // due_at rows behind — spotted live). Drop the window's
          // non-excluded rows and regenerate from the new template;
          // excluded rows (per-occurrence deletions) survive.
          final now = DateTime.now();
          final window = OccurrenceEngine.defaultWindow(now);
          await _client
              .from('care_occurrences')
              .delete()
              .eq('activity_id', activity.id)
              .gte('due_at', window.from.toUtc().toIso8601String())
              .lte('due_at', window.to.toUtc().toIso8601String())
              .eq('is_excluded', false);
          await materialize(activity, now);
        }
      case PatchSingleOccurrence(
          :final activityId,
          :final petId,
          :final dueAt,
          :final newDueAt,
          :final exclude
        ):
        if (exclude) {
          // pet_id is NOT NULL on care_occurrences — omitting it made the
          // single-occurrence exclude upsert fail with Postgres 23502 (400).
          await _client.from('care_occurrences').upsert({
            'activity_id': activityId,
            'owner_id': _accountId,
            'pet_id': petId,
            'due_at': dueAt.toUtc().toIso8601String(),
            'status': OccurrenceStatus.pending.jsonValue,
            'is_excluded': true,
          }, onConflict: 'activity_id,due_at');
        } else {
          await _client.from('care_occurrences').update({
            'due_at': (newDueAt ?? dueAt).toUtc().toIso8601String(),
          }).match({
            'activity_id': activityId,
            'due_at': dueAt.toUtc().toIso8601String(),
          });
        }
      case SplitTemplate(:final trimmedOriginal, :final replacement):
        await _client
            .from('care_activities')
            .update({
              'ends_at': trimmedOriginal.endsAt!.toUtc().toIso8601String(),
            })
            .eq('id', trimmedOriginal.id);
        // Trimmed-off future occurrences no longer belong to the old series.
        await _client
            .from('care_occurrences')
            .delete()
            .eq('activity_id', trimmedOriginal.id)
            .gte('due_at', trimmedOriginal.endsAt!.toUtc().toIso8601String());
        if (replacement != null) {
          await createActivity(
            petId: replacement.petId,
            type: replacement.type,
            title: replacement.title,
            recurrence: replacement.recurrence,
            startsAt: replacement.startsAt,
            reminderMinutes: replacement.reminderMinutes,
            customType: replacement.customType,
            medicationName: replacement.medicationName,
            notes: replacement.notes,
          );
        }
    }
  }

  /// Occurrence status change: Completed / Missed / Skipped (FR-SCH-06).
  Future<void> markOccurrence({
    required String activityId,
    required DateTime dueAt,
    required OccurrenceStatus status,
  }) async {
    _requireOnline();
    await _client.from('care_occurrences').update({
      'status': status.jsonValue,
    }).match({
      'activity_id': activityId,
      'due_at': dueAt.toUtc().toIso8601String(),
    });
  }

  // -------------------------------------------------------------------------
  // Account deletion hook (FR-OFF-08): wipe this account's schedule cache.
  // -------------------------------------------------------------------------

  Future<void> clearLocalCache() => _cache.clearAccount(_accountId);
}
