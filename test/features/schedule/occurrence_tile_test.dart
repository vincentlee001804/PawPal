import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/schedule/data/pets_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/presentation/widgets/occurrence_tile.dart';

void main() {
  testWidgets('shows the pet name so All-Pets lists stay distinguishable',
      (tester) async {
    final activity = CareActivity(
      id: 'a1',
      ownerId: 'u1',
      petId: 'p2',
      type: CareActivityType.groomingBathing,
      title: 'Bath',
      recurrence: Recurrence.daily,
      startsAt: DateTime(2026, 12, 1, 20),
      reminderMinutes: ReminderMinutes.atTime,
    );
    final occurrence = CareOccurrence(
      id: 'o1',
      activityId: 'a1',
      ownerId: 'u1',
      petId: 'p2',
      dueAt: DateTime(2026, 12, 16, 20),
      status: OccurrenceStatus.pending,
      isExcluded: false,
    );

    await tester.pumpWidget(ProviderScope(
      overrides: [
        // Same activity id for Buddy and Mochi: only the pet name
        // distinguishes the two tiles under the All Pets filter.
        petsProvider.overrideWith((ref) async => const [
              PetSummary(id: 'p1', name: 'Buddy'),
              PetSummary(id: 'p2', name: 'Mochi'),
            ]),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: OccurrenceTile(
            occurrence: occurrence,
            activity: activity,
            onTap: () {},
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('20:00 · Grooming / Bath · Mochi'), findsOneWidget);
    expect(find.text('20:00 · Grooming / Bath · Buddy'), findsNothing);
  });
}
