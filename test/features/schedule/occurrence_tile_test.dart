import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/schedule/data/pets_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/presentation/widgets/occurrence_tile.dart';

CareActivity feedingActivity() => CareActivity(
      id: 'a1',
      ownerId: 'u1',
      petId: 'p1',
      type: CareActivityType.feeding,
      title: 'Eat',
      recurrence: Recurrence.daily,
      startsAt: DateTime(2026, 12, 1, 8),
      reminderMinutes: ReminderMinutes.atTime,
    );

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

  testWidgets('renders the local time for UTC-parsed due times '
      '(real-device timezone bug)', (tester) async {
    final occurrence = CareOccurrence(
      id: 'o1',
      activityId: 'a1',
      ownerId: 'u1',
      petId: 'p1',
      // As stored/returned by the API: an explicit UTC instant.
      dueAt: DateTime.utc(2026, 12, 18, 0, 5),
      status: OccurrenceStatus.pending,
      isExcluded: false,
    );

    await tester.pumpWidget(ProviderScope(
      overrides: [
        petsProvider.overrideWith((ref) async => const [
              PetSummary(id: 'p1', name: 'Mochi'),
            ]),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: OccurrenceTile(
            occurrence: occurrence,
            activity: feedingActivity(),
            onTap: () {},
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final local = occurrence.dueAt.toLocal();
    final expected =
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    expect(find.textContaining(expected), findsOneWidget);
  });

  testWidgets('pending pill reads Past due only when dueAt is in the past',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            StatusPill(status: OccurrenceStatus.pending),
            StatusPill(
                status: OccurrenceStatus.pending, dueAt: null),
          ],
        ),
      ),
    ));
    expect(find.text('Upcoming'), findsNWidgets(2));

    final past = DateTime.now().subtract(const Duration(hours: 1));
    final future = DateTime.now().add(const Duration(hours: 1));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            StatusPill(status: OccurrenceStatus.pending, dueAt: past),
            StatusPill(status: OccurrenceStatus.pending, dueAt: future),
          ],
        ),
      ),
    ));
    expect(find.text('Past due'), findsOneWidget);
    expect(find.text('Upcoming'), findsOneWidget);
  });
}
