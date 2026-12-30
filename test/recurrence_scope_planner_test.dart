import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/domain/recurrence_scope_planner.dart';

CareActivity activity({
  Recurrence recurrence = Recurrence.daily,
  DateTime? startsAt,
}) =>
    CareActivity(
      id: 'a1',
      ownerId: 'u1',
      petId: 'p1',
      type: CareActivityType.feeding,
      title: 'Morning feeding',
      recurrence: recurrence,
      startsAt: startsAt ?? DateTime(2026, 12, 1, 8),
      reminderMinutes: ReminderMinutes.atTime,
    );

void main() {
  final pivot = DateTime(2026, 12, 10, 8);
  final edited = activity().copyWith(
    title: 'Evening feeding',
    startsAt: DateTime(2026, 12, 10, 18),
  );

  group('RecurrenceScopePlanner — recurring activity', () {
    test('this-occurrence-only edit patches the single occurrence', () {
      final plan = RecurrenceScopePlanner.plan(
        scope: EditScope.thisOccurrenceOnly,
        activity: activity(),
        pivotDueAt: pivot,
        edited: edited,
      );
      expect(plan, isA<PatchSingleOccurrence>());
      final patch = plan as PatchSingleOccurrence;
      expect(patch.activityId, 'a1');
      expect(patch.petId, 'p1');
      expect(patch.dueAt, pivot);
      expect(patch.newDueAt, DateTime(2026, 12, 10, 18));
      expect(patch.exclude, isFalse);
    });

    test('this-occurrence-only delete excludes the occurrence', () {
      final plan = RecurrenceScopePlanner.plan(
        scope: EditScope.thisOccurrenceOnly,
        activity: activity(),
        pivotDueAt: pivot,
      );
      final patch = plan as PatchSingleOccurrence;
      expect(patch.petId, 'p1');
      expect(patch.exclude, isTrue);
      expect(patch.newDueAt, isNull);
    });

    test('this-and-future edit splits the series at the pivot', () {
      final plan = RecurrenceScopePlanner.plan(
        scope: EditScope.thisAndFuture,
        activity: activity(),
        pivotDueAt: pivot,
        edited: edited,
      );
      expect(plan, isA<SplitTemplate>());
      final split = plan as SplitTemplate;
      // Original stops one second before the pivot.
      expect(split.trimmedOriginal.endsAt,
          pivot.subtract(const Duration(seconds: 1)));
      // Replacement starts at the pivot, keeps the edit, id cleared.
      expect(split.replacement, isNotNull);
      expect(split.replacement!.id, '');
      expect(split.replacement!.startsAt, pivot);
      expect(split.replacement!.title, 'Evening feeding');
      expect(split.replacement!.endsAt, isNull);
    });

    test('this-and-future delete only trims the original (no replacement)',
        () {
      final plan = RecurrenceScopePlanner.plan(
        scope: EditScope.thisAndFuture,
        activity: activity(),
        pivotDueAt: pivot,
      );
      final split = plan as SplitTemplate;
      expect(split.trimmedOriginal.endsAt,
          pivot.subtract(const Duration(seconds: 1)));
      expect(split.replacement, isNull);
    });

    test('all-occurrences edit updates the template', () {
      final plan = RecurrenceScopePlanner.plan(
        scope: EditScope.allOccurrences,
        activity: activity(),
        pivotDueAt: pivot,
        edited: edited,
      );
      final update = plan as UpdateTemplate;
      expect(update.delete, isFalse);
      expect(update.activity.title, 'Evening feeding');
    });

    test('all-occurrences delete deletes the template', () {
      final plan = RecurrenceScopePlanner.plan(
        scope: EditScope.allOccurrences,
        activity: activity(),
        pivotDueAt: pivot,
      );
      final update = plan as UpdateTemplate;
      expect(update.delete, isTrue);
    });
  });

  group('RecurrenceScopePlanner — one-time activity', () {
    test('any scope collapses to a template update/delete', () {
      for (final scope in EditScope.values) {
        final editPlan = RecurrenceScopePlanner.plan(
          scope: scope,
          activity: activity(recurrence: Recurrence.none),
          pivotDueAt: pivot,
          edited: edited,
        );
        expect(editPlan, isA<UpdateTemplate>());
        expect((editPlan as UpdateTemplate).delete, isFalse);

        final deletePlan = RecurrenceScopePlanner.plan(
          scope: scope,
          activity: activity(recurrence: Recurrence.none),
          pivotDueAt: pivot,
        );
        expect((deletePlan as UpdateTemplate).delete, isTrue);
      }
    });
  });
}
