/// FR-EXP-01: the five Explore service categories.
///
/// [label] is the short chip text; [dbName] is the matching row name in the
/// `service_categories` table (seeded in supabase/migrations), used to
/// filter the loaded directory (FR-EXP-07).
enum ServiceCategory {
  veterinary('Veterinary', 'Veterinary Clinics'),
  petShop('Pet shop', 'Pet Shops'),
  grooming('Grooming', 'Grooming Centres'),
  boarding('Boarding', 'Boarding & Pet Hotels'),
  park('Pet parks', 'Pet Parks & Pet-Friendly Facilities');

  const ServiceCategory(this.label, this.dbName);

  final String label;
  final String dbName;
}
