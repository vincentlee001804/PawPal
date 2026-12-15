import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';

void main() {
  group('Pet model tests', () {
    test('Pet serialization and deserialization', () {
      final pet = Pet(
        id: 'pet-123',
        ownerId: 'user-456',
        name: 'Amber',
        species: 'Dog',
        breed: 'Golden Retriever',
        dobType: 'exact',
        dob: DateTime(2022, 2, 21),
        gender: 'Male',
        photoUrl: 'https://example.com/amber.jpg',
        notes: 'Loves belly rubs',
      );

      final json = pet.toJson();
      expect(json['id'], 'pet-123');
      expect(json['name'], 'Amber');
      expect(json['species'], 'Dog');
      expect(json['dob'], '2022-02-21');

      final fromJson = Pet.fromJson(json);
      expect(fromJson.id, pet.id);
      expect(fromJson.name, pet.name);
      expect(fromJson.species, pet.species);
      expect(fromJson.breed, pet.breed);
      expect(fromJson.gender, pet.gender);
    });

    test('Pet formattedAge with exact dob', () {
      final now = DateTime.now();
      final twoYearsAgo = DateTime(now.year - 2, now.month, now.day);
      final pet = Pet(
        id: '1',
        ownerId: 'u1',
        name: 'Milo',
        species: 'Dog',
        dobType: 'exact',
        dob: twoYearsAgo,
      );

      expect(pet.formattedAge, '2 Years');
    });

    test('Pet formattedAge with estimated age in months', () {
      final pet = Pet(
        id: '2',
        ownerId: 'u1',
        name: 'Luna',
        species: 'Cat',
        dobType: 'estimated',
        estimatedAgeMonths: 18,
      );

      expect(pet.formattedAge, '~1y 6m');
    });

    test('Pet formattedAge with unknown dobType', () {
      final pet = Pet(
        id: '3',
        ownerId: 'u1',
        name: 'Buddy',
        species: 'Other',
        dobType: 'unknown',
      );

      expect(pet.formattedAge, 'Unknown age');
    });
  });
}
