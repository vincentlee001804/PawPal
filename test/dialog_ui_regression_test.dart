import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/domain/recurrence_scope_planner.dart';
import 'package:pawpal/features/schedule/presentation/widgets/scope_dialog.dart';

CareActivity _activity(Recurrence recurrence) => CareActivity(
      id: 'a1',
      ownerId: 'u1',
      petId: 'p1',
      type: CareActivityType.feeding,
      title: 'qqq',
      recurrence: recurrence,
      startsAt: DateTime(2026, 12, 30, 13, 48),
      reminderMinutes: ReminderMinutes.tenBefore,
    );

Future<void> _openScope(BuildContext context, CareActivity a) async {
  await resolveActivityDeleteScope(context, a);
}

void main() {
  testWidgets(
      'Dark theme dialog FilledButton is compact, side-by-side with Cancel, and white text on red',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Delete "qqq"?'),
                    content: const Text('Cannot be undone.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              dialogContext.appColors.errorStrong,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final cancelRect = tester.getRect(find.widgetWithText(TextButton, 'Cancel'));
    final deleteRect =
        tester.getRect(find.widgetWithText(FilledButton, 'Delete'));
    final dialogRect = tester.getRect(find.byType(AlertDialog));

    expect(cancelRect.right <= deleteRect.left + 1, isTrue,
        reason: 'Buttons should sit side-by-side, not stacked');
    expect(deleteRect.width, lessThan(dialogRect.width * 0.6),
        reason: 'FilledButton must not force full dialog width');
    final style = tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Delete'))
        .style;
    expect(style?.foregroundColor?.resolve({}), Colors.white);
  });

  testWidgets('Exact alarm dialog Not now + Open Settings fit on one row',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Exact alarm timing (optional)'),
                  content: const Text('Reminders are ON.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Not now'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Open Settings'),
                    ),
                  ],
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final notNow = tester.getRect(find.widgetWithText(TextButton, 'Not now'));
    final settings =
        tester.getRect(find.widgetWithText(FilledButton, 'Open Settings'));
    expect(notNow.right <= settings.left + 1, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'One-time activity shows clear copy and Cancel+Delete; recurring opens scope directly',
      (tester) async {
    EditScope? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: () async {
                      result = await resolveActivityDeleteScope(
                          context, _activity(Recurrence.none));
                    },
                    child: const Text('OneTime'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      await _openScope(context, _activity(Recurrence.daily));
                    },
                    child: const Text('Recurring'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('OneTime'));
    await tester.pumpAndSettle();
    expect(
      find.text(
          'This cannot be undone. This activity and its reminders will be removed.'),
      findsOneWidget,
    );
    expect(find.text('This occurrence only'), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(result, isNull);

    await tester.tap(find.text('OneTime'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(result, EditScope.allOccurrences);

    await tester.tap(find.text('Recurring'));
    await tester.pumpAndSettle();
    expect(find.text('Delete "qqq"?'), findsOneWidget);
    expect(find.text('This occurrence only'), findsOneWidget);
    expect(find.text('All occurrences'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Cancel'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Delete'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
