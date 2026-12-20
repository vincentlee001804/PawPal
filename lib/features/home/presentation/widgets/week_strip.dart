import 'package:flutter/material.dart';
import 'package:pawpal/core/theme/app_theme.dart';

/// Week date strip for the Home dashboard (STYLE.md §6: week date strip,
/// selected day = plum pill; today ringed). Pure UI — the ViewModel
/// supplies [selectedDay] and owns the state change.
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.selectedDay,
    required this.onSelectDay,
  });

  final DateTime selectedDay;
  final ValueChanged<DateTime> onSelectDay;

  static const _weekdayInitials = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final monday =
        selectedDay.subtract(Duration(days: selectedDay.weekday - 1));
    final today = DateTime.now();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: _DayCell(
                date: monday.add(Duration(days: i)),
                selected: _sameDay(monday.add(Duration(days: i)), selectedDay),
                isToday: _sameDay(monday.add(Duration(days: i)), today),
                weekdayInitial: _weekdayInitials[i],
                onTap: () => onSelectDay(monday.add(Duration(days: i))),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.selected,
    required this.isToday,
    required this.weekdayInitial,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final bool isToday;
  final String weekdayInitial;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9999),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            Text(weekdayInitial,
                style: textStyle.labelSmall
                    ?.copyWith(color: context.appColors.outline)),
            const SizedBox(height: 4),
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? context.appColors.secondary : Colors.transparent,
                borderRadius: BorderRadius.circular(9999),
                border: !selected && isToday
                    ? Border.all(color: context.appColors.primary, width: 1.5)
                    : null,
              ),
              child: Text(
                '${date.day}',
                style: textStyle.labelLarge?.copyWith(
                  color: selected
                      ? Theme.of(context).colorScheme.onSecondary
                      : context.appColors.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
