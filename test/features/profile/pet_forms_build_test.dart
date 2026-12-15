import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/profile/presentation/add_pet_screen.dart';
import 'package:pawpal/features/profile/presentation/edit_pet_screen.dart';

void main() {
  final pet = Pet(
    id: 'p1',
    ownerId: 'u1',
    name: 'Buddy',
    species: 'Dog',
    breed: 'Golden Retriever',
    dobType: 'exact',
    dob: DateTime(2020, 5, 1),
    gender: 'Male',
  );

  testWidgets('EditPetScreen builds without crashing', (tester) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(home: EditPetScreen(pet: pet)),
    ));
    await tester.pump();

    expect(find.text('Edit Pet Profile'), findsOneWidget);
    expect(find.text('Buddy'), findsWidgets);
    expect(find.text('Exact Date'), findsOneWidget);
  });

  testWidgets('AddPetScreen builds without crashing', (tester) async {
    await tester.pumpWidget(const ProviderScope(
      child: MaterialApp(home: AddPetScreen()),
    ));
    await tester.pump();

    expect(find.text('Add New Pet'), findsOneWidget);
    expect(find.text('Exact Date'), findsOneWidget);
  });
}
