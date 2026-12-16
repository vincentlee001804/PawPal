import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/supabase_provider.dart';
import 'package:pawpal/features/schedule/data/pets_repository.dart';
import 'package:pawpal/features/schedule/data/schedule_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A delivered-reminder record for the notification centre (FR-NOT-04/05).
class NotificationHistoryEntry {
  const NotificationHistoryEntry({
    required this.id,
    required this.title,
    required this.message,
    required this.createdAt,
    this.relatedType,
    this.relatedId,
  });

  final String id;
  final String title;
  final String message;
  final DateTime createdAt;

  /// What the reminder was about (FR-NOT-05/09 deep link):
  /// 'care_occurrence', 'appointment' or 'vaccination'; null for rows
  /// written before the columns were populated.
  final String? relatedType;

  /// id of the related occurrence/appointment/record, when known.
  final String? relatedId;

  factory NotificationHistoryEntry.fromJson(Map<String, dynamic> json) =>
      NotificationHistoryEntry(
        id: json['id'] as String,
        title: json['title'] as String,
        message: json['message'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
        relatedType: json['related_type'] as String?,
        relatedId: json['related_id'] as String?,
      );
}

/// History persistence (FR-NOT-04: keep 30 days, auto-remove older).
final notificationHistoryProvider =
    Provider<NotificationHistoryRepository>((ref) {
  return NotificationHistoryRepository(ref);
});

class NotificationHistoryRepository {
  NotificationHistoryRepository(this._ref);

  final Ref _ref;

  static const _retention = Duration(days: 30);

  SupabaseClient get _client {
    final client = _ref.read(supabaseClientProvider);
    if (client == null) throw StateError('Backend not configured.');
    return client;
  }

  String get _accountId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Not signed in.');
    return id;
  }

  Future<List<NotificationHistoryEntry>> fetchHistory({int limit = 50}) async {
    final rows = await _client
        .from('mobile_notification_history')
        .select()
        .eq('owner_id', _accountId)
        .order('created_at', ascending: false)
        .limit(limit);
    return (rows as List<dynamic>)
        .map((r) => NotificationHistoryEntry.fromJson(r as Map<String, dynamic>))
        .toList();
  }

  /// App-open sync (FR-NOT-05): occurrences whose alert time has passed are
  /// recorded as delivered reminders. Idempotent via the unique constraint;
  /// also prunes entries older than 30 days (FR-NOT-04).
  Future<void> syncFromOccurrences() async {
    final scheduleRepo = _ref.read(scheduleRepositoryProvider);
    final now = DateTime.now();
    final windowStart = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 30));

    final activities = await scheduleRepo.fetchActivities();
    final occurrences = await scheduleRepo.fetchOccurrences(
        from: windowStart, to: now.add(const Duration(minutes: 1)));
    final petNames = {
      for (final p in await _ref.read(petsRepositoryProvider).fetchPets())
        p.id: p.name,
    };

    final rows = <Map<String, dynamic>>[];
    for (final occurrence in occurrences) {
      if (occurrence.dueAt.isAfter(now) || occurrence.isExcluded) continue;
      final activity = activities
          .where((a) => a.id == occurrence.activityId)
          .firstOrNull;
      if (activity == null) continue;
      final petName = petNames[activity.petId] ?? 'Your pet';
      rows.add({
        'owner_id': _accountId,
        'title': '$petName · ${activity.title}',
        'message': activity.type == CareActivityType.medication
            ? 'Medication: ${activity.medicationName ?? '—'}'
            : 'Care reminder',
        'related_type': 'care_occurrence',
        'related_id': occurrence.id,
      });
    }
    if (rows.isNotEmpty) {
      await _client
          .from('mobile_notification_history')
          .upsert(rows, onConflict: 'owner_id,related_type,related_id');
    }
    await _client
        .from('mobile_notification_history')
        .delete()
        .eq('owner_id', _accountId)
        .lt('created_at',
            now.subtract(_retention).toUtc().toIso8601String());
  }
}

/// Newest-first history stream for the notification centre screen.
final notificationHistoryListProvider =
    FutureProvider<List<NotificationHistoryEntry>>(
        (ref) => ref.watch(notificationHistoryProvider).fetchHistory());
