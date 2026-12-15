/// FR-EXP-01: the five Explore service categories.
enum ServiceCategory {
  veterinary('Veterinary'),
  petShop('Pet shop'),
  grooming('Grooming'),
  boarding('Boarding'),
  park('Pet parks');

  const ServiceCategory(this.label);

  final String label;
}