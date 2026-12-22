import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/features/auth/presentation/sign_in_screen.dart';
import 'package:pawpal/features/auth/presentation/sign_up_screen.dart';
import 'package:pawpal/features/auth/presentation/welcome_screen.dart';

void main() {
  testWidgets('Welcome screen: no premature Forgot password link',
          (tester) async {
        // Fixed (non-scrolling) layout — use a realistic phone surface; the
        // default 800x600 test viewport is shorter than any phone.
        await tester.binding.setSurfaceSize(const Size(412, 915));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));

        expect(find.text('Get Started Free'), findsOneWidget);
        expect(find.text('I already have an account'), findsOneWidget);
        expect(find.text('Forgot password?'), findsNothing);
        // Branding moved under the paw; header row and badge are gone.
        expect(find.text('100% Loving'), findsNothing);
        expect(find.text('PawPal'), findsOneWidget);
        expect(find.text('WELLNESS & CARE'), findsOneWidget);
      });

  testWidgets('Sign In screen: Sign In label, Email hint, multi-color logo',
          (tester) async {
        await tester.pumpWidget(
            const ProviderScope(child: MaterialApp(home: SignInScreen())));
        await tester.pumpAndSettle();

        // 'Sign In' appears in the app bar and on the submit button.
        expect(find.text('Sign In'), findsNWidgets(2));
        // The email placeholder now matches Sign Up.
        expect(find.widgetWithText(TextFormField, 'Email'), findsOneWidget);
        expect(find.text('Log In'), findsNothing);
        // Monochrome G icon, squarely centered with the label.
        expect(find.byIcon(Icons.g_mobiledata), findsOneWidget);
        expect(find.text("Don't have an account? Sign Up"), findsOneWidget);
      });

  testWidgets('Sign Up screen: terms link, unchecked checkbox, logo',
          (tester) async {
        await tester.pumpWidget(
            const ProviderScope(child: MaterialApp(home: SignUpScreen())));
        await tester.pumpAndSettle();

        expect(find.text('Sign Up'), findsNWidgets(2)); // app bar + button
        expect(find.widgetWithText(TextFormField, 'Email'), findsOneWidget);
        expect(find.byIcon(Icons.g_mobiledata), findsOneWidget);

        // Checkbox is unchecked by default (FR-AUTH-01 gate stays explicit).
        final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
        expect(checkbox.value, isFalse);

        // PawPal Care Terms styled as a link and opens the terms sheet.
        // find.text doesn't match TextSpan content, so match the RichText.
        final termsLink = find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText().contains('PawPal Care Terms'),
        );
        expect(termsLink, findsOneWidget);

        // Tap inside the span's boxes (the paragraph's centre may sit on
        // another line once the text wraps).
        final renderParagraph =
            tester.element(termsLink).renderObject! as RenderParagraph;
        final spanIndex = renderParagraph.text
            .toPlainText()
            .indexOf('PawPal Care Terms');
        final box = renderParagraph
            .getBoxesForSelection(TextSelection(
              baseOffset: spanIndex,
              extentOffset: spanIndex + 5,
            ))
            .first;
        final origin = tester.getTopLeft(termsLink);
        await tester.tapAt(origin + box.toRect().center);
        await tester.pumpAndSettle();

        // The terms sheet headline is a plain Text.
        expect(find.text('PawPal Care Terms'), findsOneWidget);
      });
}
