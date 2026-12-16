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
        photoPath: 'user-456/amber.jpg',
        notes: 'Loves belly rubs',
      );

      final json = pet.toJson();
      expect(json['id'], 'pet-123');
      expect(json['name'], 'Amber');
      // Display values map to the database schema (initial_schema.sql).
      expect(json['species'], 'dog');
      expect(json['gender'], 'male');
      expect(json['birth_date'], '2022-02-21');
      expect(json['birth_is_estimate'], isFalse);
      expect(json['photo_path'], 'user-456/amber.jpg');

      final fromJson = Pet.fromJson(json);
      expect(fromJson.id, pet.id);
      expect(fromJson.name, pet.name);
      expect(fromJson.species, pet.species);
      expect(fromJson.breed, pet.breed);
      expect(fromJson.gender, pet.gender);
      expect(fromJson.dobType, 'exact');
      expect(fromJson.dob, DateTime(2022, 2, 21));
      expect(fromJson.photoPath, pet.photoPath);
    });

    test('Estimated age serialises to an approximate birth_date', () {
      final now = DateTime(2026, 12, 16);
      final pet = Pet(
        id: '1',
        ownerId: 'u1',
        name: 'Luna',
        species: 'Cat',
        dobType: 'estimated',
        estimatedAgeMonths: 18,
      );

      final json = pet.toJson(now: now);
      expect(json['birth_is_estimate'], isTrue);
      expect(json['birth_date'], '2025-06-16'); // 18 months before `now`

      final restored = Pet.fromJson(json);
      expect(restored.dobType, 'estimated');
      expect(restored.estimatedAgeMonths, inInclusiveRange(17, 18));
    });

    test('fromJson maps the database schema back to UI values', () {
      final pet = Pet.fromJson(const {
        'id': 'p1',
        'owner_id': 'u1',
        'name': 'Mochi',
        'species': 'other',
        'gender': 'female',
        'birth_date': '2023-01-15',
        'birth_is_estimate': false,
        'photo_path': 'u1/mochi.png',
      });

      expect(pet.species, 'Other');
      expect(pet.gender, 'Female');
      expect(pet.dobType, 'exact');
      expect(pet.dob, DateTime(2023, 1, 15));
      expect(pet.photoPath, 'u1/mochi.png');
    });

    test('fromJson treats a missing birth_date as unknown age', () {
      final pet = Pet.fromJson(const {
        'id': 'p2',
        'owner_id': 'u1',
        'name': 'Stray',
        'species': 'dog',
        'gender': 'unknown',
      });

      expect(pet.dobType, 'unknown');
      expect(pet.formattedAge, 'Unknown age');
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
