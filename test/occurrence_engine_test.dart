import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/domain/occurrence_engine.dart';

void main() {
  group('OccurrenceEngine.generate', () {
    test('one-time activity yields its start only when inside the window',
        () {
      final start = DateTime(2026, 12, 10, 9);
      final inWindow = OccurrenceEngine.generate(
        startsAt: start,
        recurrence: Recurrence.none,
        windowStart: DateTime(2026, 12, 1),
        windowEnd: DateTime(2026, 12, 31, 23, 59),
      );
      expect(inWindow, [start]);

      final beforeWindow = OccurrenceEngine.generate(
        startsAt: start,
        recurrence: Recurrence.none,
        windowStart: DateTime(2026, 12, 11),
        windowEnd: DateTime(2026, 12, 31),
      );
      expect(beforeWindow, isEmpty);
    });

    test('daily recurrence covers every day in the window', () {
      final result = OccurrenceEngine.generate(
        startsAt: DateTime(2026, 12, 1, 8),
        recurrence: Recurrence.daily,
        windowStart: DateTime(2026, 12, 1),
        windowEnd: DateTime(2026, 12, 5, 23, 59),
      );
      expect(result, [
        DateTime(2026, 12, 1, 8),
        DateTime(2026, 12, 2, 8),
        DateTime(2026, 12, 3, 8),
        DateTime(2026, 12, 4, 8),
        DateTime(2026, 12, 5, 8),
      ]);
    });

    test('weekly recurrence keeps the weekday and aligns to the window', () {
      // Monday 2026-12-07 07:30, window starts mid-week (Thursday).
      final result = OccurrenceEngine.generate(
        startsAt: DateTime(2026, 12, 7, 7, 30),
        recurrence: Recurrence.weekly,
        windowStart: DateTime(2026, 12, 9),
        windowEnd: DateTime(2027, 1, 10),
      );
      expect(result, [
        DateTime(2026, 12, 14, 7, 30),
        DateTime(2026, 12, 21, 7, 30),
        DateTime(2026, 12, 28, 7, 30),
        DateTime(2027, 1, 4, 7, 30),
      ]);
      expect(result.every((d) => d.weekday == DateTime.monday), isTrue);
    });

    test('monthly recurrence clamps to shorter months (Jan 31 -> Feb 28)',
        () {
      final result = OccurrenceEngine.generate(
        startsAt: DateTime(2026, 1, 31, 18),
        recurrence: Recurrence.monthly,
        windowStart: DateTime(2026, 1, 1),
        windowEnd: DateTime(2026, 5, 31, 23, 59),
      );
      expect(result, [
        DateTime(2026, 1, 31, 18),
        DateTime(2026, 2, 28, 18), // clamped
        DateTime(2026, 3, 31, 18), // back to the 31st
        DateTime(2026, 4, 30, 18), // clamped
        DateTime(2026, 5, 31, 18),
      ]);
    });

    test('ends_at truncates the series inclusively (FR-SCH-12/13 split)', () {
      final result = OccurrenceEngine.generate(
        startsAt: DateTime(2026, 12, 1, 8),
        recurrence: Recurrence.daily,
        windowStart: DateTime(2026, 12, 1),
        windowEnd: DateTime(2026, 12, 10),
        endsAt: DateTime(2026, 12, 3, 8),
      );
      expect(result, [
        DateTime(2026, 12, 1, 8),
        DateTime(2026, 12, 2, 8),
        DateTime(2026, 12, 3, 8),
      ]);
    });

    test('window before the first occurrence yields nothing', () {
      final result = OccurrenceEngine.generate(
        startsAt: DateTime(2027, 3, 1, 9),
        recurrence: Recurrence.daily,
        windowStart: DateTime(2026, 12, 1),
        windowEnd: DateTime(2026, 12, 31),
      );
      expect(result, isEmpty);
    });
  });

  group('OccurrenceEngine.addMonthsClamped', () {
    test('leap year: Jan 31 2028 + 1 month = Feb 29', () {
      expect(
        OccurrenceEngine.addMonthsClamped(DateTime(2028, 1, 31, 10), 1),
        DateTime(2028, 2, 29, 10),
      );
    });
    test('year rollover: Nov 15 + 3 months = Feb 15', () {
      expect(
        OccurrenceEngine.addMonthsClamped(DateTime(2026, 11, 15, 10), 3),
        DateTime(2027, 2, 15, 10),
      );
    });
  });

  group('OccurrenceEngine.defaultWindow', () {
    test('spans past and future around today', () {
      final now = DateTime(2026, 12, 2, 15, 30);
      final window = OccurrenceEngine.defaultWindow(now);
      expect(window.from, DateTime(2026, 11, 2));
      expect(window.to.isAfter(DateTime(2026, 12, 2, 23, 59)), isTrue);
    });
  });
}
