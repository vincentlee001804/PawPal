import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/core/notifications/notification_service.dart';
import 'package:pawpal/features/schedule/data/reminder_spec_builder.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';

CareActivity activity({
  Recurrence recurrence = Recurrence.daily,
  ReminderMinutes reminder = ReminderMinutes.tenBefore,
  CareActivityType type = CareActivityType.feeding,
  String? medicationName,
  String? notes,
}) =>
    CareActivity(
      id: 'a1',
      ownerId: 'u1',
      petId: 'p1',
      type: type,
      title: 'Morning feeding',
      medicationName: medicationName,
      notes: notes,
      recurrence: recurrence,
      startsAt: DateTime(2026, 12, 1, 8),
      reminderMinutes: reminder,
    );

CareOccurrence occurrence(DateTime dueAt,
        {OccurrenceStatus status = OccurrenceStatus.pending,
        bool excluded = false}) =>
    CareOccurrence(
      id: 'o-${dueAt.millisecondsSinceEpoch}',
      activityId: 'a1',
      ownerId: 'u1',
      petId: 'p1',
      dueAt: dueAt,
      status: status,
      isExcluded: excluded,
    );

void main() {
  final now = DateTime(2026, 12, 2, 12);

  test('schedules pending occurrences at dueAt minus reminder (FR-SCH-14)',
      () {
    final specs = ReminderSpecBuilder.build(
      activity: activity(reminder: ReminderMinutes.thirtyBefore),
      occurrences: [occurrence(DateTime(2026, 12, 3, 8))],
      petName: 'Milo',
      now: now,
    );
    expect(specs, hasLength(1));
    expect(specs.single.scheduledFor, DateTime(2026, 12, 3, 7, 30));
    expect(specs.single.title, 'Milo · Morning feeding');
  });

  test('skips completed, missed, skipped, excluded and past occurrences', () {
    final specs = ReminderSpecBuilder.build(
      activity: activity(),
      occurrences: [
        occurrence(DateTime(2026, 12, 3, 8), status: OccurrenceStatus.completed),
        occurrence(DateTime(2026, 12, 3, 9), status: OccurrenceStatus.missed),
        occurrence(DateTime(2026, 12, 3, 10), status: OccurrenceStatus.skipped),
        occurrence(DateTime(2026, 12, 3, 11), excluded: true),
        occurrence(DateTime(2026, 12, 1, 8)), // before now
      ],
      petName: 'Milo',
      now: now,
    );
    expect(specs, isEmpty);
  });

  test('skips occurrences whose reminder anchor already passed (live bug: '
      'a past zonedSchedule date aborted the whole batch)', () {
    final specs = ReminderSpecBuilder.build(
      activity: activity(), // 10-min-before reminder, now = Dec 2 12:00
      occurrences: [
        occurrence(DateTime(2026, 12, 2, 12, 5)), // anchor 11:55 — past
        occurrence(DateTime(2026, 12, 2, 13)), // anchor 12:50 — future
      ],
      petName: 'Milo',
      now: now,
    );
    expect(specs, hasLength(1));
    expect(specs.single.scheduledFor, DateTime(2026, 12, 2, 12, 50));
  });

  test('medication alerts show pet, medication name and notes (FR-NOT-08)',
      () {
    final specs = ReminderSpecBuilder.build(
      activity: activity(
        type: CareActivityType.medication,
        medicationName: 'Ear drops',
        notes: '2 drops, right ear',
      ),
      occurrences: [occurrence(DateTime(2026, 12, 3, 8))],
      petName: 'Milo',
      now: now,
    );
    expect(specs.single.title, 'Milo · Morning feeding');
    expect(specs.single.body, contains('Ear drops'));
    expect(specs.single.body, contains('2 drops, right ear'));
  });

  test('care alerts show pet, activity and scheduled time (FR-NOT-07)', () {
    final specs = ReminderSpecBuilder.build(
      activity: activity(notes: 'Use the new kibble'),
      occurrences: [occurrence(DateTime(2026, 12, 3, 8))],
      petName: 'Milo',
      now: now,
    );
    expect(specs.single.title, 'Milo · Morning feeding');
    expect(specs.single.body, contains('08:00'));
    expect(specs.single.body, contains('Use the new kibble'));
  });

  test('caps alarms per activity (hardware constraint)', () {
    final occurrences = [
      for (var i = 1; i <= 100; i++)
        occurrence(now.add(Duration(days: i, hours: 8))),
    ];
    final specs = ReminderSpecBuilder.build(
      activity: activity(),
      occurrences: occurrences,
      petName: 'Milo',
      now: now,
    );
    expect(specs.length, ReminderSpecBuilder.perActivityCap);
  });

  test('notification ids are deterministic and distinct per occurrence', () {
    final id1 = NotificationService.stableId('a|1|2026-12-03T08:00:00');
    final id2 = NotificationService.stableId('a|1|2026-12-03T08:00:00');
    final id3 = NotificationService.stableId('a|1|2026-12-04T08:00:00');
    expect(id1, id2);
    expect(id1, isNot(id3));
    expect(id1, isNonZero);
  });
}
