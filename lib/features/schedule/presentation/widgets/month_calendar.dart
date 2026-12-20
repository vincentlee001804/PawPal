import 'package:flutter/material.dart';
import 'package:pawpal/core/theme/app_theme.dart';

/// Hand-rolled month grid (no third-party dependency — 2 GB target, SRS
/// hardware constraint). Monday-first, six rows, selected day as a
/// terracotta pill, today ringed, occurrence dots under marked days
/// (wireframe: pet_schedule_bookings).
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    super.key,
    required this.month,
    required this.selectedDay,
    required this.markedDayKeys,
    required this.onSelectDay,
    required this.onChangeMonth,
    this.dayColors = const {},
  });

  /// Any DateTime within the displayed month.
  final DateTime month;
  final DateTime selectedDay;

  /// Day keys ('y-M-d') that have at least one occurrence.
  final Set<String> markedDayKeys;

  /// Optional per-pet accent colors for a day's marker dots (up to 3 shown).
  final Map<String, List<Color>> dayColors;
  final ValueChanged<DateTime> onSelectDay;
  final ValueChanged<DateTime> onChangeMonth;

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static String dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final firstOfMonth = DateTime(month.year, month.month);
    final leadingBlanks = firstOfMonth.weekday - 1; // Monday-first
    final gridStart = firstOfMonth.subtract(Duration(days: leadingBlanks));
    final today = DateTime.now();
    final isDisplayMonth =
        selectedDay.year == month.year && selectedDay.month == month.month;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: context.appColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadii.panel),
        boxShadow: context.appColors.shadowCard,
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                icon: const Icon(Icons.chevron_left),
                onPressed: () =>
                    onChangeMonth(DateTime(month.year, month.month - 1)),
              ),
              Expanded(
                child: Text(
                  '${_monthNames[month.month - 1]} ${month.year}',
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                icon: const Icon(Icons.chevron_right),
                onPressed: () =>
                    onChangeMonth(DateTime(month.year, month.month + 1)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final d in _weekdays)
                Expanded(
                  child: Center(
                    child: Text(d,
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: context.appColors.outline)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var row = 0; row < 6; row++)
            Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(
                    child: _DayCell(
                      date: gridStart.add(Duration(days: row * 7 + col)),
                      displayMonth: month.month,
                      selected: isDisplayMonth &&
                          selectedDay.year ==
                              gridStart.add(Duration(days: row * 7 + col)).year &&
                          selectedDay.month ==
                              gridStart.add(Duration(days: row * 7 + col)).month &&
                          selectedDay.day ==
                              gridStart.add(Duration(days: row * 7 + col)).day,
                      isToday: _isSameDay(
                          gridStart.add(Duration(days: row * 7 + col)), today),
                      dotColors: dayColors[dayKey(
                              gridStart.add(Duration(days: row * 7 + col)))] ??
                          (markedDayKeys.contains(dayKey(
                                  gridStart.add(Duration(days: row * 7 + col))))
                              ? [context.appColors.primary]
                              : const []),
                      onTap: onSelectDay,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.displayMonth,
    required this.selected,
    required this.isToday,
    required this.dotColors,
    required this.onTap,
  });

  final DateTime date;
  final int displayMonth;
  final bool selected;
  final bool isToday;
  final List<Color> dotColors;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final inMonth = date.month == displayMonth;
    return Semantics(
      button: true,
      selected: selected,
      label: '${date.day}/${date.month}/${date.year}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(date),
        child: SizedBox(
          height: 48,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? context.appColors.primaryStrong : Colors.transparent,
                  border: isToday && !selected
                      ? Border.all(color: context.appColors.secondary, width: 1.5)
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  '${date.day}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: !inMonth
                            ? context.appColors.outlineVariant
                            : selected
                                ? Theme.of(context).colorScheme.onPrimary
                                : context.appColors.onSurface,
                      ),
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 6,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!selected)
                      for (var i = 0; i < dotColors.length && i < 3; i++) ...[
                        if (i > 0) const SizedBox(width: 2),
                        Container(
                          key: i == 0 ? const Key('calendar-dot') : null,
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: dotColors[i],
                          ),
                        ),
                      ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
