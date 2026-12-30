import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/media/image_compress.dart';
import 'package:pawpal/core/network/network_failure.dart';
import 'package:pawpal/core/offline/offline_cache_service.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/core/supabase_provider.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Appointment & vaccination records (FR-REC-01..11) plus image attachments
/// (FR-FILE-08). Online-only writes (FR-OFF-02); read paths can fall back to
/// the cache the same way the schedule repository does.
final recordsRepositoryProvider =
    Provider<RecordsRepository>((ref) => RecordsRepository(ref));

class RecordsRepository {
  RecordsRepository(this._ref);

  /// Null in tests.
  final Ref? _ref;

  static const pageSize = 20; // FR-REC-05/08: latest 20, then progressive

  static const _appointmentCacheType = 'appointments';
  static const _vaccinationCacheType = 'vaccinations';

  SupabaseClient get _client {
    final client = _ref?.read(supabaseClientProvider);
    if (client == null) throw StateError('Backend not configured.');
    return client;
  }

  String get _accountId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Not signed in.');
    return id;
  }

  OfflineCacheService get _cache => _ref!.read(offlineCacheProvider);

  bool get _isOffline {
    final ref = _ref;
    return ref != null && ref.read(isOfflineProvider);
  }

  // -------------------------------------------------------------------------
  // Appointments (FR-REC-01..05)
  // -------------------------------------------------------------------------

  /// Newest first; [offset] pages older records progressively.
  Future<List<Appointment>> fetchAppointments({
    String? petId,
    int offset = 0,
    int? limit,
  }) async {
    if (_isOffline) {
      return _cachedAppointments(petId: petId, offset: offset, limit: limit);
    }
    final size = limit ?? pageSize;
    try {
      var query = _client
          .from('appointments')
          .select()
          .eq('owner_id', _accountId);
      if (petId != null) query = query.eq('pet_id', petId);
      final rows = await query
          .order('appointment_date', ascending: false)
          .range(offset, offset + size - 1);
      final items = (rows as List<dynamic>)
          .map((r) => Appointment.fromJson(r as Map<String, dynamic>))
          .toList();
      for (final item in items) {
        await _cache.put(
          accountId: _accountId,
          entityType: _appointmentCacheType,
          entityId: item.id,
          payload: item.toJson(),
        );
      }
      return items;
    } catch (e) {
      if (isNetworkFailure(e)) {
        return _cachedAppointments(petId: petId, offset: offset, limit: limit);
      }
      rethrow;
    }
  }

  Future<List<Appointment>> _cachedAppointments({
    String? petId,
    int offset = 0,
    int? limit,
  }) async {
    final cached = await _cache.list(
        accountId: _accountId, entityType: _appointmentCacheType);
    final all = cached
        .map((c) => Appointment.fromJson(c.payload))
        .where((a) => petId == null || a.petId == petId)
        .toList()
      ..sort((a, b) {
        final byDate = b.appointmentDate.compareTo(a.appointmentDate);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
    return all.skip(offset).take(limit ?? all.length).toList();
  }

  /// Unpaged appointments for reminder rebuilds (FR-REC-06, FR-NOT-02).
  /// ReminderSpecBuilder filters active status and future alert times, so
  /// paging by newest-20 here would drop valid future reminders.
  Future<List<Appointment>> fetchAppointmentsForReminders() async {
    final rows = await _client
        .from('appointments')
        .select()
        .eq('owner_id', _accountId)
        .order('appointment_date', ascending: true);
    return (rows as List<dynamic>)
        .map((r) => Appointment.fromJson(r as Map<String, dynamic>))
        .toList();
  }

  /// Unpaged vaccinations for reminder rebuilds (FR-REC-09/10, FR-NOT-02).
  /// RecordReminderSpecBuilder filters reminderEnabled, next date and past
  /// fire times, so reminders beyond the newest-20 page are not lost.
  Future<List<VaccinationRecord>> fetchVaccinationsForReminders() async {
    final rows = await _client
        .from('vaccination_records')
        .select()
        .eq('owner_id', _accountId)
        .order('vaccination_date', ascending: false);
    return (rows as List<dynamic>)
        .map((r) => VaccinationRecord.fromJson(r as Map<String, dynamic>))
        .toList();
  }

  /// All appointments with [appointmentDate] inside [from]..[to], oldest
  /// first — feeds the Scheduler's calendar window, where pagination would
  /// hide days (FR-REC-02 surfaced in FR-SCH UI).
  Future<List<Appointment>> fetchAppointmentsBetween({
    required DateTime from,
    required DateTime to,
  }) async {
    final rows = await _client
        .from('appointments')
        .select()
        .eq('owner_id', _accountId)
        .gte('appointment_date', from.toIso8601String().substring(0, 10))
        .lte('appointment_date', to.toIso8601String().substring(0, 10))
        .order('appointment_date', ascending: true);
    final appointments = (rows as List<dynamic>)
        .map((r) => Appointment.fromJson(r as Map<String, dynamic>))
        .toList();

    final fromDay = from.toIso8601String().substring(0, 10);
    final toDay = to.toIso8601String().substring(0, 10);
    final ids = {for (final a in appointments) a.id};
    await _cache.removeWhere(
      accountId: _accountId,
      entityType: _appointmentCacheType,
      test: (c) {
        final d = c.payload['appointment_date'];
        return d is String &&
            d.compareTo(fromDay) >= 0 &&
            d.compareTo(toDay) <= 0 &&
            !ids.contains(c.entityId);
      },
    );
    for (final appointment in appointments) {
      await _cache.put(
        accountId: _accountId,
        entityType: _appointmentCacheType,
        entityId: appointment.id,
        payload: appointment.toJson(),
      );
    }
    return appointments;
  }

  /// Unexpired cached appointments with [appointmentDate] inside
  /// [from]..[to] (FR-OFF-01); fallback for offline reads and
  /// unreachable-backend reads.
  Future<List<Appointment>> fetchCachedAppointmentsBetween({
    required DateTime from,
    required DateTime to,
  }) async {
    bool inWindow(Appointment a) {
      final d = a.appointmentDate;
      return !d.isBefore(from) && !d.isAfter(to);
    }

    final cached = await _cache.list(
        accountId: _accountId, entityType: _appointmentCacheType);
    return cached
        .map((c) => Appointment.fromJson(c.payload))
        .where(inWindow)
        .toList()
      ..sort((a, b) => a.reminderAnchor.compareTo(b.reminderAnchor));
  }

  Future<Appointment> createAppointment({
    required String petId,
    required String clinicName,
    required DateTime appointmentDate,
    String? appointmentTime,
    String? purpose,
  }) async {
    final row = await _client
        .from('appointments')
        .insert(Appointment(
          id: '',
          ownerId: _accountId,
          petId: petId,
          clinicName: clinicName,
          appointmentDate: appointmentDate,
          appointmentTime: appointmentTime,
          purpose: purpose,
          status: AppointmentStatus.upcoming,
        ).toJson()
          ..remove('id'))
        .select()
        .single();
    return Appointment.fromJson(row);
  }

  Future<void> updateAppointment(Appointment appointment) =>
      _client.from('appointments').update(appointment.toJson()..remove('id'))
          .eq('id', appointment.id);

  Future<void> deleteAppointment(String id) async {
    await _deleteRecordWithAttachments(RecordType.appointment, id);
    await _client.from('appointments').delete().eq('id', id);
  }

  // -------------------------------------------------------------------------
  // Vaccinations (FR-REC-07..10)
  // -------------------------------------------------------------------------

  Future<List<VaccinationRecord>> fetchVaccinations({
    String? petId,
    int offset = 0,
    int? limit,
  }) async {
    if (_isOffline) {
      return _cachedVaccinations(petId: petId, offset: offset, limit: limit);
    }
    final size = limit ?? pageSize;
    try {
      var query = _client
          .from('vaccination_records')
          .select()
          .eq('owner_id', _accountId);
      if (petId != null) query = query.eq('pet_id', petId);
      final rows = await query
          .order('vaccination_date', ascending: false)
          .range(offset, offset + size - 1);
      final items = (rows as List<dynamic>)
          .map((r) => VaccinationRecord.fromJson(r as Map<String, dynamic>))
          .toList();
      for (final item in items) {
        await _cache.put(
          accountId: _accountId,
          entityType: _vaccinationCacheType,
          entityId: item.id,
          payload: item.toJson(),
        );
      }
      return items;
    } catch (e) {
      if (isNetworkFailure(e)) {
        return _cachedVaccinations(petId: petId, offset: offset, limit: limit);
      }
      rethrow;
    }
  }

  Future<List<VaccinationRecord>> _cachedVaccinations({
    String? petId,
    int offset = 0,
    int? limit,
  }) async {
    final cached = await _cache.list(
        accountId: _accountId, entityType: _vaccinationCacheType);
    final all = cached
        .map((c) => VaccinationRecord.fromJson(c.payload))
        .where((v) => petId == null || v.petId == petId)
        .toList()
      ..sort((a, b) {
        final byDate = b.vaccinationDate.compareTo(a.vaccinationDate);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
    return all.skip(offset).take(limit ?? all.length).toList();
  }

  Future<VaccinationRecord> createVaccination(VaccinationRecord record) async {
    final row = await _client
        .from('vaccination_records')
        .insert(record.toJson()
          ..remove('id')
          ..['owner_id'] = _accountId)
        .select()
        .single();
    return VaccinationRecord.fromJson(row);
  }

  Future<void> updateVaccination(VaccinationRecord record) =>
      _client.from('vaccination_records').update(record.toJson()..remove('id'))
          .eq('id', record.id);

  Future<void> deleteVaccination(String id) async {
    await _deleteRecordWithAttachments(RecordType.vaccination, id);
    await _client.from('vaccination_records').delete().eq('id', id);
  }

  // -------------------------------------------------------------------------
  // Attachments (FR-FILE-03/05/08) — images only in MVP
  // -------------------------------------------------------------------------

  Future<List<RecordAttachment>> fetchAttachments({
    required RecordType recordType,
    required String recordId,
  }) async {
    final rows = await _client
        .from('record_attachments')
        .select()
        .eq('record_type', recordType.jsonValue)
        .eq('record_id', recordId)
        .order('created_at', ascending: false);
    return (rows as List<dynamic>)
        .map((r) => RecordAttachment.fromJson(r as Map<String, dynamic>))
        .toList();
  }

  /// Compresses and uploads an image, then records the attachment row.
  /// [sourcePath] is the picked file; [fileName]/[mimeType] describe it.
  Future<RecordAttachment> uploadAttachment({
    required RecordType recordType,
    required String recordId,
    required String sourcePath,
    required String fileName,
    required String mimeType,
  }) async {
    final bytes = await ImageCompressor.compressFile(sourcePath);
    ImageCompressor.validate(mimeType: mimeType, sizeBytes: bytes.length);

    final path =
        '$_accountId/${recordType.jsonValue}/$recordId/${DateTime.now().millisecondsSinceEpoch}_$fileName';
    await _client.storage.from('record-attachments').uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );

    final row = await _client
        .from('record_attachments')
        .insert({
          'owner_id': _accountId,
          'record_type': recordType.jsonValue,
          'record_id': recordId,
          'file_path': path,
          'file_name': fileName,
          'mime_type': 'image/jpeg',
          'size_bytes': bytes.length,
        })
        .select()
        .single();
    return RecordAttachment.fromJson(row);
  }

  // Hard Rule 8: deleting a record must delete its attachments too.
  // record_attachments.record_id is polymorphic and has no FK cascade, so
  // both the rows and the Storage objects are removed explicitly here.
  Future<void> _deleteRecordWithAttachments(
      RecordType recordType, String recordId) async {
    final attachments =
        await fetchAttachments(recordType: recordType, recordId: recordId);
    if (attachments.isEmpty) return;
    await _client.storage.from('record-attachments').remove(
          attachments.map((a) => a.filePath).toList(),
        );
    await _client
        .from('record_attachments')
        .delete()
        .eq('record_type', recordType.jsonValue)
        .eq('record_id', recordId);
  }

  Future<void> deleteAttachment(RecordAttachment attachment) async {
    await _client.storage
        .from('record-attachments')
        .remove([attachment.filePath]);
    await _client.from('record_attachments').delete().eq('id', attachment.id);
  }
}
