/// Schedule domain models — FR-SCH-01..14.
library;

enum CareActivityType {
  feeding('feeding'),
  groomingBathing('grooming_bathing'),
  medication('medication'),
  exerciseWalking('exercise_walking'),
  generalCare('general_care'),
  custom('custom');

  const CareActivityType(this.jsonValue);
  final String jsonValue;

  static CareActivityType fromJson(String value) =>
      CareActivityType.values.firstWhere((t) => t.jsonValue == value,
          orElse: () => CareActivityType.custom);
}

enum Recurrence {
  none('none'),
  daily('daily'),
  weekly('weekly'),
  monthly('monthly');

  const Recurrence(this.jsonValue);
  final String jsonValue;

  static Recurrence fromJson(String value) => Recurrence.values
      .firstWhere((r) => r.jsonValue == value, orElse: () => Recurrence.none);
}

enum ReminderMinutes {
  atTime(0),
  tenBefore(10),
  thirtyBefore(30);

  const ReminderMinutes(this.minutes);
  final int minutes;

  static ReminderMinutes fromJson(int value) => ReminderMinutes.values
      .firstWhere((r) => r.minutes == value, orElse: () => ReminderMinutes.atTime);
}

enum OccurrenceStatus {
  pending('pending'),
  completed('completed'),
  missed('missed'),
  skipped('skipped');

  const OccurrenceStatus(this.jsonValue);
  final String jsonValue;

  static OccurrenceStatus fromJson(String value) => OccurrenceStatus.values
      .firstWhere((s) => s.jsonValue == value, orElse: () => OccurrenceStatus.pending);
}

/// A care activity template (FR-SCH-03): linked to a pet, with recurrence
/// settings. Concrete due times live in [CareOccurrence] rows, materialised
/// by the occurrence engine.
class CareActivity {
  const CareActivity({
    required this.id,
    required this.ownerId,
    required this.petId,
    required this.type,
    required this.title,
    required this.recurrence,
    required this.startsAt,
    required this.reminderMinutes,
    this.customType,
    this.medicationName,
    this.notes,
    this.endsAt,
  });

  final String id;
  final String ownerId;
  final String petId;
  final CareActivityType type;

  /// User-created label when [type] is [CareActivityType.custom] (FR-SCH-02).
  final String? customType;
  final String title;

  /// Medication name, only for medication activities (FR-SCH-09).
  final String? medicationName;
  final String? notes;
  final Recurrence recurrence;
  final DateTime startsAt;

  /// Inclusive recurrence stop; null = continues until manually deleted
  /// (FR-SCH-05).
  final DateTime? endsAt;
  final ReminderMinutes reminderMinutes;

  factory CareActivity.fromJson(Map<String, dynamic> json) => CareActivity(
        id: json['id'] as String,
        ownerId: json['owner_id'] as String,
        petId: json['pet_id'] as String,
        type: CareActivityType.fromJson(json['type'] as String),
        customType: json['custom_type'] as String?,
        title: json['title'] as String,
        medicationName: json['medication_name'] as String?,
        notes: json['notes'] as String?,
        recurrence: Recurrence.fromJson(json['recurrence'] as String),
        startsAt: DateTime.parse(json['starts_at'] as String),
        endsAt: json['ends_at'] == null
            ? null
            : DateTime.parse(json['ends_at'] as String),
        reminderMinutes:
            ReminderMinutes.fromJson(json['reminder_minutes'] as int? ?? 0),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'owner_id': ownerId,
        'pet_id': petId,
        'type': type.jsonValue,
        'custom_type': customType,
        'title': title,
        'medication_name': medicationName,
        'notes': notes,
        'recurrence': recurrence.jsonValue,
        'starts_at': startsAt.toUtc().toIso8601String(),
        'ends_at': endsAt?.toUtc().toIso8601String(),
        'reminder_minutes': reminderMinutes.minutes,
      };

  CareActivity copyWith({
    String? id,
    String? ownerId,
    String? petId,
    CareActivityType? type,
    String? customType,
    String? title,
    String? medicationName,
    String? notes,
    Recurrence? recurrence,
    DateTime? startsAt,
    DateTime? endsAt,
    ReminderMinutes? reminderMinutes,
  }) =>
      CareActivity(
        id: id ?? this.id,
        ownerId: ownerId ?? this.ownerId,
        petId: petId ?? this.petId,
        type: type ?? this.type,
        customType: customType ?? this.customType,
        title: title ?? this.title,
        medicationName: medicationName ?? this.medicationName,
        notes: notes ?? this.notes,
        recurrence: recurrence ?? this.recurrence,
        startsAt: startsAt ?? this.startsAt,
        endsAt: endsAt ?? this.endsAt,
        reminderMinutes: reminderMinutes ?? this.reminderMinutes,
      );
}

/// One concrete due instance of a [CareActivity] (FR-SCH-06). Status changes
/// happen here, never on the template. [isExcluded] is a deletion tombstone
/// for "delete this occurrence only" (FR-SCH-13).
class CareOccurrence {
  const CareOccurrence({
    required this.id,
    required this.activityId,
    required this.ownerId,
    required this.petId,
    required this.dueAt,
    required this.status,
    required this.isExcluded,
  });

  final String id;
  final String activityId;
  final String ownerId;
  final String petId;
  final DateTime dueAt;
  final OccurrenceStatus status;
  final bool isExcluded;

  factory CareOccurrence.fromJson(Map<String, dynamic> json) => CareOccurrence(
        id: json['id'] as String,
        activityId: json['activity_id'] as String,
        ownerId: json['owner_id'] as String,
        petId: json['pet_id'] as String,
        dueAt: DateTime.parse(json['due_at'] as String),
        status: OccurrenceStatus.fromJson(json['status'] as String),
        isExcluded: json['is_excluded'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'activity_id': activityId,
        'owner_id': ownerId,
        'pet_id': petId,
        'due_at': dueAt.toUtc().toIso8601String(),
        'status': status.jsonValue,
        'is_excluded': isExcluded,
      };

  CareOccurrence copyWith({OccurrenceStatus? status, DateTime? dueAt, bool? isExcluded}) =>
      CareOccurrence(
        id: id,
        activityId: activityId,
        ownerId: ownerId,
        petId: petId,
        dueAt: dueAt ?? this.dueAt,
        status: status ?? this.status,
        isExcluded: isExcluded ?? this.isExcluded,
      );
}
