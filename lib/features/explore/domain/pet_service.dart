/// Explore directory entry (FR-EXP-11): one row of `pet_services` joined
/// with its category name and town. Text-based only — no images
/// (FR-EXP-12).
library;

class PetService {
  const PetService({
    required this.id,
    required this.name,
    required this.categoryName,
    required this.town,
    required this.address,
    this.phone,
    this.whatsapp,
    this.hours,
    this.description,
    this.websiteUrl,
    this.socialUrl,
    this.latitude,
    this.longitude,
    this.isRecommended = false,
  });

  final String id;
  final String name;
  final String categoryName;
  final String town;
  final String address;
  final String? phone;
  final String? whatsapp;
  final String? hours;
  final String? description;
  final String? websiteUrl;
  final String? socialUrl;
  final double? latitude;
  final double? longitude;
  final bool isRecommended;

  bool get hasCoordinates => latitude != null && longitude != null;

  factory PetService.fromJson(Map<String, dynamic> json) {
    final category = json['service_categories'] as Map<String, dynamic>?;
    final location = json['locations'] as Map<String, dynamic>?;
    return PetService(
      id: json['id'] as String,
      name: json['name'] as String,
      categoryName: (category?['name'] ?? '') as String,
      town: (location?['town'] ?? '') as String,
      address: json['address'] as String,
      phone: json['phone'] as String?,
      whatsapp: json['whatsapp'] as String?,
      hours: json['hours'] as String?,
      description: json['description'] as String?,
      websiteUrl: json['website_url'] as String?,
      socialUrl: json['social_url'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      isRecommended: json['is_recommended'] as bool? ?? false,
    );
  }
}
