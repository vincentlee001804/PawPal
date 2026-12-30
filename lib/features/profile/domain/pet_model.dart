/// Pet domain model — FR-PET-01..11.
///
/// The Dart fields keep the UI's display values ('Dog', 'Male', dob …),
/// but the JSON mapping follows the database schema exactly
/// (supabase/migrations/20261202000000_initial_schema.sql):
/// `birth_date` + `birth_is_estimate` (an estimated age is stored as an
/// approximate birth_date), lowercase `species`/`gender` behind check
/// constraints, and `photo_path` — a path inside the *private*
/// 'pet-photos' bucket (FR-FILE-06), never a public URL.
library;

class Pet {
  const Pet({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.species,
    this.breed,
    this.dobType = 'exact',
    this.dob,
    this.estimatedAgeMonths,
    this.gender = 'Unknown',
    this.photoPath,
    this.notes,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String name;
  final String species;
  final String? breed;
  final String dobType; // 'exact', 'estimated', 'unknown'
  final DateTime? dob;
  final int? estimatedAgeMonths;
  final String gender; // 'Male', 'Female', 'Unknown'
  final String? photoPath;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Returns a human-readable age string based on DOB, estimated age, or 'Unknown'.
  String get formattedAge {
    if (dobType == 'exact' && dob != null) {
      final now = DateTime.now();
      int months = (now.year - dob!.year) * 12 + (now.month - dob!.month);
      if (now.day < dob!.day) months--;
      if (months < 0) months = 0;

      final years = months ~/ 12;
      final remMonths = months % 12;

      if (years > 0 && remMonths > 0) {
        return '${years}y ${remMonths}m';
      } else if (years > 0) {
        return '$years ${years == 1 ? "Year" : "Years"}';
      } else {
        return '$remMonths ${remMonths == 1 ? "Month" : "Months"}';
      }
    } else if (dobType == 'estimated' && estimatedAgeMonths != null) {
      final years = estimatedAgeMonths! ~/ 12;
      final remMonths = estimatedAgeMonths! % 12;
      if (years > 0 && remMonths > 0) {
        return '~${years}y ${remMonths}m';
      } else if (years > 0) {
        return '~$years ${years == 1 ? "Year" : "Years"}';
      } else {
        return '~$remMonths ${remMonths == 1 ? "Month" : "Months"}';
      }
    }
    return 'Unknown age';
  }

  factory Pet.fromJson(Map<String, dynamic> json) {
    final birthDate =
        json['birth_date'] != null ? DateTime.parse(json['birth_date'] as String) : null;
    final isEstimate = json['birth_is_estimate'] as bool? ?? false;

    final String dobType;
    final int? estimatedAgeMonths;
    if (isEstimate && birthDate != null) {
      dobType = 'estimated';
      final now = DateTime.now();
      var months = (now.year - birthDate.year) * 12 + (now.month - birthDate.month);
      if (now.day < birthDate.day) months--;
      estimatedAgeMonths = months >= 0 ? months : null;
    } else if (birthDate != null) {
      dobType = 'exact';
      estimatedAgeMonths = null;
    } else {
      dobType = 'unknown';
      estimatedAgeMonths = null;
    }

    return Pet(
      id: json['id'] as String,
      ownerId: (json['owner_id'] ?? json['user_id'] ?? '') as String,
      name: json['name'] as String,
      species: _titleCase((json['species'] ?? 'dog') as String),
      breed: json['breed'] as String?,
      dobType: dobType,
      dob: birthDate,
      estimatedAgeMonths: estimatedAgeMonths,
      gender: _titleCase((json['gender'] ?? 'unknown') as String),
      photoPath: json['photo_path'] as String?,
      notes: json['notes'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  /// [now] is injectable for tests; it anchors the approximate
  /// `birth_date` computed from an estimated age in months.
  Map<String, dynamic> toJson({DateTime? now}) {
    DateTime? birthDate = dob;
    if (dobType == 'estimated' && birthDate == null && estimatedAgeMonths != null) {
      birthDate = _monthsAgo(estimatedAgeMonths!, now ?? DateTime.now());
    }
    return {
      'id': id,
      'owner_id': ownerId,
      'name': name,
      'species': species.toLowerCase(),
      'breed': breed,
      'birth_date': birthDate?.toIso8601String().split('T').first,
      'birth_is_estimate': dobType == 'estimated',
      'gender': gender.toLowerCase(),
      'photo_path': photoPath,
      'notes': notes,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  Pet copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? species,
    String? breed,
    String? dobType,
    DateTime? dob,
    int? estimatedAgeMonths,
    String? gender,
    String? photoPath,
    bool clearPhotoPath = false,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Pet(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      species: species ?? this.species,
      breed: breed ?? this.breed,
      dobType: dobType ?? this.dobType,
      dob: dob ?? this.dob,
      estimatedAgeMonths: estimatedAgeMonths ?? this.estimatedAgeMonths,
      gender: gender ?? this.gender,
      photoPath: clearPhotoPath ? null : (photoPath ?? this.photoPath),
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static String _titleCase(String value) =>
      value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

  /// [months] before [now]. Dart's DateTime normalises month
  /// under/overflow (e.g. month 0 rolls into the previous December).
  static DateTime _monthsAgo(int months, DateTime now) =>
      DateTime(now.year, now.month - months, now.day);
}
