import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/records/presentation/appointment_form_screen.dart';
import 'package:pawpal/features/records/presentation/vaccination_form_screen.dart';
import 'package:pawpal/features/schedule/data/pets_repository.dart';

Widget wrap(Widget child) => ProviderScope(
      overrides: [
        petsProvider.overrideWith((ref) async =>
            [const PetSummary(id: 'p1', name: 'Milo')]),
      ],
      child: MaterialApp(home: child),
    );

void main() {
  group('Appointment form (FR-REC-11 exclusions)', () {
    testWidgets('has clinic, date/time and purpose but no contact or notes',
        (tester) async {
      await tester.pumpWidget(wrap(const AppointmentFormScreen()));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextFormField, 'Veterinary clinic name'),
          findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Purpose'), findsOneWidget);
      // FR-REC-11: the form must not offer these fields.
      expect(find.widgetWithText(TextFormField, 'Contact number'), findsNothing);
      expect(find.widgetWithText(TextFormField, 'Notes'), findsNothing);
      expect(find.text('Add Appointment'), findsOneWidget);
    });
  });

  group('Vaccination form (FR-REC-07/09/11)', () {
    testWidgets('has vaccine name and dates but no clinic or notes',
        (tester) async {
      await tester.pumpWidget(wrap(const VaccinationFormScreen()));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextFormField, 'Vaccine name'),
          findsOneWidget);
      expect(find.textContaining('Vaccinated on'), findsOneWidget);
      expect(find.textContaining('Next vaccination date'), findsOneWidget);
      // FR-REC-11: no clinic name, no notes on this form.
      expect(find.widgetWithText(TextFormField, 'Clinic'), findsNothing);
      expect(find.widgetWithText(TextFormField, 'Notes'), findsNothing);
    });

    testWidgets('reminder toggle reveals the offset choices (FR-REC-09)',
        (tester) async {
      await tester.pumpWidget(wrap(const VaccinationFormScreen()));
      await tester.pumpAndSettle();

      // No next date yet → no reminder section.
      expect(find.text('Remind me'), findsNothing);

      // Pick a next date via the picker.
      await tester.tap(find.textContaining('Next vaccination date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('Remind me'), findsOneWidget);
      expect(find.text('7 days before'), findsOneWidget);
      expect(find.text('3 days before'), findsOneWidget);
      expect(find.text('1 day before'), findsOneWidget);
      expect(find.text('On the date'), findsOneWidget);
    });
  });
}
