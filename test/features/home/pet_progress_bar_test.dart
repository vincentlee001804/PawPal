import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/home/presentation/widgets/pet_progress_bar.dart';

void main() {
  testWidgets('thumb travels from left edge (0%) to midpoint (50%) to right edge (100%)',
      (tester) async {
    Future<void> pumpBar(double progress, String emoji) => tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 200,
                  child: PetProgressBar(
                    progress: progress,
                    emoji: emoji,
                    thumbSize: 30,
                  ),
                ),
              ),
            ),
          ),
        );

    double thumbLeft() => tester
        .widgetList<Positioned>(find.descendant(
          of: find.byType(PetProgressBar),
          matching: find.byType(Positioned),
        ))
        .firstWhere((p) => p.width == 30)
        .left!;
    double fillWidth() =>
        tester.getSize(find.byKey(const Key('pet-progress-fill'))).width;

    await pumpBar(0, '🐾');
    await tester.pumpAndSettle();
    expect(thumbLeft(), 0);
    expect(fillWidth(), 0);
    expect(find.text('🐾'), findsOneWidget);
    expect(find.text('🐶'), findsNothing);

    await pumpBar(0.5, '🐶');
    await tester.pumpAndSettle();
    expect(find.text('🐶'), findsOneWidget);
    expect(find.text('🐾'), findsNothing);
    expect(thumbLeft(), closeTo(85, 0.01));
    expect(fillWidth(), closeTo(100, 0.01));

    await pumpBar(1, '🐱');
    await tester.pumpAndSettle();
    expect(find.text('🐱'), findsOneWidget);
    expect(find.text('🐶'), findsNothing);
    expect(thumbLeft(), closeTo(170, 0.01));
    expect(fillWidth(), closeTo(200, 0.01));
  });
}
