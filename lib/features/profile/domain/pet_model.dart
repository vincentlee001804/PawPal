/// Pet domain model — FR-PET-01..11.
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
    this.photoUrl,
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
  final String? photoUrl;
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

  factory Pet.fromJson(Map<String, dynamic> json) => Pet(
        id: json['id'] as String,
        ownerId: (json['owner_id'] ?? json['user_id'] ?? '') as String,
        name: json['name'] as String,
        species: (json['species'] ?? 'Dog') as String,
        breed: json['breed'] as String?,
        dobType: (json['dob_type'] ?? 'exact') as String,
        dob: json['dob'] != null ? DateTime.parse(json['dob'] as String) : null,
        estimatedAgeMonths: json['estimated_age_months'] as int?,
        gender: (json['gender'] ?? 'Unknown') as String,
        photoUrl: json['photo_url'] as String?,
        notes: json['notes'] as String?,
        createdAt: json['created_at'] != null
            ? DateTime.parse(json['created_at'] as String)
            : null,
        updatedAt: json['updated_at'] != null
            ? DateTime.parse(json['updated_at'] as String)
            : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'owner_id': ownerId,
        'name': name,
        'species': species,
        'breed': breed,
        'dob_type': dobType,
        'dob': dob?.toIso8601String().split('T').first,
        'estimated_age_months': estimatedAgeMonths,
        'gender': gender,
        'photo_url': photoUrl,
        'notes': notes,
        if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
        if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
      };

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
    String? photoUrl,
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
      photoUrl: photoUrl ?? this.photoUrl,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
