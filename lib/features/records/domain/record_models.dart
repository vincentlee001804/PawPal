/// Records domain models — FR-REC-01..11.
library;

enum AppointmentStatus {
  upcoming('upcoming'),
  confirmed('confirmed'),
  completed('completed'),
  cancelled('cancelled'),
  missed('missed');

  const AppointmentStatus(this.jsonValue);
  final String jsonValue;

  static AppointmentStatus fromJson(String value) => AppointmentStatus.values
      .firstWhere((s) => s.jsonValue == value,
          orElse: () => AppointmentStatus.upcoming);

  bool get isActive => this == upcoming || this == confirmed;
}

/// A veterinary appointment (FR-REC-02). FR-REC-11: no contact number, no
/// extra notes.
class Appointment {
  const Appointment({
    required this.id,
    required this.ownerId,
    required this.petId,
    required this.clinicName,
    required this.appointmentDate,
    required this.status,
    this.appointmentTime,
    this.purpose,
  });

  final String id;
  final String ownerId;
  final String petId;
  final String clinicName;
  final DateTime appointmentDate;

  /// Local wall-clock time; null when only a date was booked.
  final String? appointmentTime; // 'HH:mm' from Postgres `time`
  final String? purpose;
  final AppointmentStatus status;

  factory Appointment.fromJson(Map<String, dynamic> json) => Appointment(
        id: json['id'] as String,
        ownerId: json['owner_id'] as String,
        petId: json['pet_id'] as String,
        clinicName: json['clinic_name'] as String,
        appointmentDate: DateTime.parse(json['appointment_date'] as String),
        appointmentTime: json['appointment_time'] as String?,
        purpose: json['purpose'] as String?,
        status: AppointmentStatus.fromJson(json['status'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'owner_id': ownerId,
        'pet_id': petId,
        'clinic_name': clinicName,
        'appointment_date': appointmentDate.toIso8601String().substring(0, 10),
        'appointment_time': appointmentTime,
        'purpose': purpose,
        'status': status.jsonValue,
      };

  Appointment copyWith({
    String? clinicName,
    DateTime? appointmentDate,
    String? appointmentTime,
    String? purpose,
    AppointmentStatus? status,
  }) =>
      Appointment(
        id: id,
        ownerId: ownerId,
        petId: petId,
        clinicName: clinicName ?? this.clinicName,
        appointmentDate: appointmentDate ?? this.appointmentDate,
        appointmentTime: appointmentTime ?? this.appointmentTime,
        purpose: purpose ?? this.purpose,
        status: status ?? this.status,
      );

  /// Concrete reminder anchor: date at the booked time, or 09:00 when only a
  /// date exists (team decision, 2026-12-04).
  DateTime get reminderAnchor {
    final t = appointmentTime;
    if (t == null) {
      return DateTime(
          appointmentDate.year, appointmentDate.month, appointmentDate.day, 9);
    }
    final parts = t.split(':');
    return DateTime(appointmentDate.year, appointmentDate.month,
        appointmentDate.day, int.parse(parts[0]), int.parse(parts[1]));
  }
}

/// A vaccination record (FR-REC-07) with reminder settings (FR-REC-09).
class VaccinationRecord {
  const VaccinationRecord({
    required this.id,
    required this.ownerId,
    required this.petId,
    required this.vaccineName,
    required this.vaccinationDate,
    required this.reminderEnabled,
    required this.reminderOffsetDays,
    this.nextVaccinationDate,
  });

  final String id;
  final String ownerId;
  final String petId;
  final String vaccineName;
  final DateTime vaccinationDate;
  final DateTime? nextVaccinationDate;
  final bool reminderEnabled;

  /// Days before [nextVaccinationDate] the reminder fires; 0 = on the date
  /// (FR-REC-09).
  final int reminderOffsetDays;

  factory VaccinationRecord.fromJson(Map<String, dynamic> json) =>
      VaccinationRecord(
        id: json['id'] as String,
        ownerId: json['owner_id'] as String,
        petId: json['pet_id'] as String,
        vaccineName: json['vaccine_name'] as String,
        vaccinationDate: DateTime.parse(json['vaccination_date'] as String),
        nextVaccinationDate: json['next_vaccination_date'] == null
            ? null
            : DateTime.parse(json['next_vaccination_date'] as String),
        reminderEnabled: json['reminder_enabled'] as bool? ?? true,
        reminderOffsetDays: json['reminder_offset_days'] as int? ?? 7,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'owner_id': ownerId,
        'pet_id': petId,
        'vaccine_name': vaccineName,
        'vaccination_date': vaccinationDate.toIso8601String().substring(0, 10),
        'next_vaccination_date':
            nextVaccinationDate?.toIso8601String().substring(0, 10),
        'reminder_enabled': reminderEnabled,
        'reminder_offset_days': reminderOffsetDays,
      };

  VaccinationRecord copyWith({
    String? vaccineName,
    DateTime? vaccinationDate,
    DateTime? nextVaccinationDate,
    bool clearNextDate = false,
    bool? reminderEnabled,
    int? reminderOffsetDays,
  }) =>
      VaccinationRecord(
        id: id,
        ownerId: ownerId,
        petId: petId,
        vaccineName: vaccineName ?? this.vaccineName,
        vaccinationDate: vaccinationDate ?? this.vaccinationDate,
        nextVaccinationDate:
            clearNextDate ? null : (nextVaccinationDate ?? this.nextVaccinationDate),
        reminderEnabled: reminderEnabled ?? this.reminderEnabled,
        reminderOffsetDays: reminderOffsetDays ?? this.reminderOffsetDays,
      );
}

enum RecordType {
  appointment('appointment'),
  vaccination('vaccination');

  const RecordType(this.jsonValue);
  final String jsonValue;
}

/// An image attached to a record (FR-FILE-08; documents deferred).
class RecordAttachment {
  const RecordAttachment({
    required this.id,
    required this.ownerId,
    required this.recordType,
    required this.recordId,
    required this.filePath,
    required this.fileName,
    required this.mimeType,
    required this.sizeBytes,
  });

  final String id;
  final String ownerId;
  final RecordType recordType;
  final String recordId;
  final String filePath;
  final String fileName;
  final String mimeType;
  final int sizeBytes;

  factory RecordAttachment.fromJson(Map<String, dynamic> json) =>
      RecordAttachment(
        id: json['id'] as String,
        ownerId: json['owner_id'] as String,
        recordType: RecordType.values.firstWhere(
            (t) => t.jsonValue == json['record_type'],
            orElse: () => RecordType.appointment),
        recordId: json['record_id'] as String,
        filePath: json['file_path'] as String,
        fileName: json['file_name'] as String,
        mimeType: json['mime_type'] as String,
        sizeBytes: json['size_bytes'] as int,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'owner_id': ownerId,
        'record_type': recordType.jsonValue,
        'record_id': recordId,
        'file_path': filePath,
        'file_name': fileName,
        'mime_type': mimeType,
        'size_bytes': sizeBytes,
      };
}
