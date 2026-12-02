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
  });

  /// Any DateTime within the displayed month.
  final DateTime month;
  final DateTime selectedDay;

  /// Day keys ('y-M-d') that have at least one occurrence.
  final Set<String> markedDayKeys;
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

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              IconButton(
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
                icon: const Icon(Icons.chevron_right),
                onPressed: () =>
                    onChangeMonth(DateTime(month.year, month.month + 1)),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final d in _weekdays)
                Expanded(
                  child: Center(
                    child: Text(d,
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: AppColors.outline)),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        for (var row = 0; row < 6; row++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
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
                      marked: markedDayKeys
                          .contains(dayKey(gridStart.add(Duration(days: row * 7 + col)))),
                      onTap: onSelectDay,
                    ),
                  ),
              ],
            ),
          ),
      ],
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
    required this.marked,
    required this.onTap,
  });

  final DateTime date;
  final int displayMonth;
  final bool selected;
  final bool isToday;
  final bool marked;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final inMonth = date.month == displayMonth;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(date),
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? AppColors.primary : Colors.transparent,
              border: isToday && !selected
                  ? Border.all(color: AppColors.secondary, width: 1.5)
                  : null,
            ),
            alignment: Alignment.center,
            child: Text(
              '${date.day}',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: !inMonth
                        ? AppColors.outlineVariant
                        : selected
                            ? Colors.white
                            : AppColors.onSurface,
                  ),
            ),
          ),
          const SizedBox(height: 2),
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: marked && !selected ? AppColors.primary : Colors.transparent,
            ),
          ),
        ],
      ),
    );
  }
}
