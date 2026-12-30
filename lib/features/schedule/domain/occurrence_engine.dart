import 'package:pawpal/features/schedule/domain/care_activity.dart';

/// Pure recurrence mathematics for care activities (FR-SCH-04/05).
///
/// Activities are templates; this engine materialises the concrete due
/// times inside a read window. Materialisation is idempotent — callers upsert
/// rows and the (activity_id, due_at) unique constraint deduplicates.
///
/// Decisions (team, SRS §12 open item "recurrence materialisation"):
/// - Window-based: occurrences are generated for [windowStart, windowEnd]
///   on demand; [endsAt] (inclusive, from this-and-future splits) truncates.
/// - Monthly recurrences clamp to the last day of shorter months
///   (Jan 31 -> Feb 28/29 -> Mar 31).
/// - One-time activities produce exactly their start time when it falls in
///   the window.
abstract final class OccurrenceEngine {
  /// Sliding window used by the repository: a bit of history plus the
  /// visible future.
  static ({DateTime from, DateTime to}) defaultWindow(
    DateTime now, {
    int daysPast = 30,
    int daysFuture = 60,
  }) =>
      (
        from: DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: daysPast)),
        to: DateTime(now.year, now.month, now.day)
            .add(Duration(days: daysFuture, hours: 23, minutes: 59)),
      );

  /// All due times of [activity] within the window, ascending.
  /// Excludes nothing — filtering of excluded/moved rows happens in storage.
  static List<DateTime> generate({
    required DateTime startsAt,
    required Recurrence recurrence,
    required DateTime windowStart,
    required DateTime windowEnd,
    DateTime? endsAt,
  }) {
    // Recurrence rules are user-local wall-clock times (e.g. 09:00 local every
    // month). startsAt parsed from Supabase timestamptz is UTC-flagged, so
    // normalize all anchors to local DateTime before extracting calendar fields
    // — otherwise addMonthsClamped mixed UTC hour fields into local DateTimes,
    // dropping/shifting monthly occurrences (FR-SCH-04).
    startsAt = startsAt.toLocal();
    windowStart = windowStart.toLocal();
    windowEnd = windowEnd.toLocal();
    endsAt = endsAt?.toLocal();

    final effectiveEnd =
        (endsAt == null || endsAt.isAfter(windowEnd)) ? windowEnd : endsAt;
    if (effectiveEnd.isBefore(windowStart)) return const [];

    if (recurrence == Recurrence.none) {
      if (startsAt.isBefore(windowStart) || startsAt.isAfter(effectiveEnd)) {
        return const [];
      }
      return [startsAt];
    }

    final results = <DateTime>[];
    if (recurrence == Recurrence.monthly) {
      // Anchored: the nth month from the start, clamped per month (Jan 31 ->
      // Feb 28 -> Mar 31). Not stepped from the previous due date, which
      // would drift permanently after the first clamp.
      final monthsDiff =
          (windowStart.year - startsAt.year) * 12 + (windowStart.month - startsAt.month);
      var n = monthsDiff > 0 ? monthsDiff - 1 : 0;
      var candidate = addMonthsClamped(startsAt, n);
      while (candidate.isBefore(windowStart)) {
        candidate = addMonthsClamped(startsAt, ++n);
      }
      while (!candidate.isAfter(effectiveEnd)) {
        if (!candidate.isBefore(startsAt)) results.add(candidate);
        candidate = addMonthsClamped(startsAt, ++n);
      }
      return results;
    }

    var cursor = _firstInWindow(startsAt, recurrence, windowStart);
    while (!cursor.isAfter(effectiveEnd)) {
      if (!cursor.isBefore(startsAt)) results.add(cursor);
      cursor = next(cursor, recurrence);
    }
    return results;
  }

  /// The next due time after [from] for [recurrence].
  static DateTime next(DateTime from, Recurrence recurrence) => switch (recurrence) {
        Recurrence.daily => from.add(const Duration(days: 1)),
        Recurrence.weekly => from.add(const Duration(days: 7)),
        Recurrence.monthly => addMonthsClamped(from, 1),
        Recurrence.none => from,
      };

  /// Adds [months] keeping the day-of-month where possible, clamping to the
  /// target month's last day otherwise (Jan 31 + 1 month = Feb 28/29).
  static DateTime addMonthsClamped(DateTime date, int months) {
    final zeroBasedMonth = date.month - 1 + months;
    final year = date.year + zeroBasedMonth ~/ 12;
    final month = zeroBasedMonth % 12 + 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    final day = date.day <= lastDay ? date.day : lastDay;
    return DateTime(year, month, day, date.hour, date.minute, date.second,
        date.millisecond, date.microsecond);
  }

  static DateTime _firstInWindow(
      DateTime startsAt, Recurrence recurrence, DateTime windowStart) {
    if (!startsAt.isBefore(windowStart)) return startsAt;
    switch (recurrence) {
      case Recurrence.none:
        return startsAt;
      case Recurrence.daily:
        final days = windowStart.difference(startsAt).inDays;
        return startsAt.add(Duration(days: days));
      case Recurrence.weekly:
        final steps =
            (windowStart.difference(startsAt).inDays + 6) ~/ 7;
        var candidate = startsAt.add(Duration(days: steps * 7));
        if (candidate.isBefore(windowStart)) {
          candidate = candidate.add(const Duration(days: 7));
        }
        return candidate;
      case Recurrence.monthly:
        var candidate = startsAt;
        var guard = 0;
        while (candidate.isBefore(windowStart) && guard++ < 1200) {
          candidate = addMonthsClamped(candidate, 1);
        }
        return candidate;
    }
  }
}
