import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/schedule/presentation/widgets/month_calendar.dart';

void main() {
  testWidgets('renders the month header, weekdays and days', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: MonthCalendar(
          month: DateTime(2026, 12),
          selectedDay: DateTime(2026, 12, 10),
          markedDayKeys: const {'2026-12-10', '2026-12-15'},
          onSelectDay: (_) {},
          onChangeMonth: (_) {},
        ),
      ),
    ));

    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('Mon'), findsOneWidget);
    expect(find.text('Wed'), findsOneWidget);
    expect(find.text('Sun'), findsOneWidget);
    expect(find.text('25'), findsWidgets); // trailing days from November
  });

  testWidgets('tapping a day reports it via onSelectDay', (tester) async {
    DateTime? selected;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: MonthCalendar(
          month: DateTime(2026, 12),
          selectedDay: DateTime(2026, 12, 10),
          markedDayKeys: const {},
          onSelectDay: (d) => selected = d,
          onChangeMonth: (_) {},
        ),
      ),
    ));

    await tester.tap(find.text('15').first);
    expect(selected, DateTime(2026, 12, 15));
  });

  testWidgets('month arrows report the new month', (tester) async {
    DateTime? changed;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: MonthCalendar(
          month: DateTime(2026, 12),
          selectedDay: DateTime(2026, 12, 10),
          markedDayKeys: const {},
          onSelectDay: (_) {},
          onChangeMonth: (m) => changed = m,
        ),
      ),
    ));

    await tester.tap(find.byIcon(Icons.chevron_right));
    expect(changed, DateTime(2027, 1));
  });
}
