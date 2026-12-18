import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// PawPal design tokens — single source of truth.
///
/// Derived from docs/STYLE.md (which derives from the Stitch wireframe
/// design system). Never hardcode hex values in widgets; extend this file
/// and reference tokens instead. Where the wireframe and docs/STYLE.md
/// disagree, this file wins — flag discrepancies to the team.
abstract final class AppColors {
  static const Color primary = Color(0xFFE57C58);

  /// Accessible terracotta for white-text buttons/links (4.79:1 on white,
  /// 4.59:1 on cream). [primary] alone is 2.85:1 and only suits large
  /// graphics, progress fills, and non-text accents (STYLE.md §1).
  static const Color primaryStrong = Color(0xFFBF4F34);
  static const Color primaryPressed = Color(0xFFA8432A);
  static const Color secondary = Color(0xFF6B3A43);
  static const Color tertiary = Color(0xFFFCD9CC);
  static const Color surfacePeach = Color(0xFFFDE8E1);
  static const Color surface = Color(0xFFFFF9F6);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF542B32);

  /// Captions, hints, and secondary text: 5.76:1 on cream, 5.09:1 on peach.
  static const Color outline = Color(0xFF755E57);
  static const Color outlineVariant = Color(0xFFDCC1B9);
  static const Color success = Color(0xFF6DA073);
  static const Color successStrong = Color(0xFF3E7344);
  static const Color successContainer = Color(0xFFE3EFE3);
  static const Color warning = Color(0xFFEBA846);
  static const Color warningStrong = Color(0xFF8A5A10);
  static const Color warningContainer = Color(0xFFFBF0DC);
  static const Color error = Color(0xFFD65A5A);
  static const Color errorStrong = Color(0xFFA83838);
  static const Color errorContainer = Color(0xFFFFDFDD);
  static const Color onErrorContainer = Color(0xFF93000A);

  /// Focus ring for text fields (2px), per docs/STYLE.md §5.
  static const Color focusRing = primary;

  /// Distinct warm accents for telling pets apart when "All Pets" is
  /// selected in the Scheduler (card edge bar, avatar ring, calendar dots).
  static const List<Color> petAccents = [
    Color(0xFFD96B47), // terracotta
    Color(0xFF5E8F66), // sage
    Color(0xFF8A5560), // dusty plum
    Color(0xFFC98A2E), // amber
    Color(0xFFB86B7D), // rose
  ];

  static Color petAccent(int index) =>
      petAccents[index.abs() % petAccents.length];
}

/// Corner-radius tokens (STYLE.md §5: two families — controls are pills,
/// containers use fixed tiers). Controls (fixed height ≤ ~56dp: chips,
/// buttons, single-line fields, pills, segmented control) are stadium,
/// i.e. radius = height/2. Containers use fixed radii by size tier.
/// Multi-line inputs are CONTAINERS, not controls: a stadium notes field
/// reads as a bloated capsule (see AppTheme.notesInputDecoration).
abstract final class AppRadii {
  static const double cardCompact = 16;
  static const double panel = 24;
  static const double sheet = 28;
}

/// Tinted ambient shadows (STYLE.md §4) — soft plum/terracotta diffusion,
/// never harsh black. Prefer tonal layering over stacking shadows.
abstract final class AppShadows {
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x146B3A43), blurRadius: 24, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x0A6B3A43), blurRadius: 6, offset: Offset(0, 2)),
  ];
  static const List<BoxShadow> compact = [
    BoxShadow(color: Color(0x146B3A43), blurRadius: 12, offset: Offset(0, 4)),
  ];
  static const List<BoxShadow> fab = [
    BoxShadow(color: Color(0x47BF4F34), blurRadius: 20, offset: Offset(0, 8)),
  ];
}

abstract final class AppTheme {
  static ThemeData get light {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primaryStrong,
      onPrimary: Colors.white,
      primaryContainer: AppColors.tertiary,
      onPrimaryContainer: AppColors.secondary,
      secondary: AppColors.secondary,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.surfacePeach,
      onSecondaryContainer: AppColors.onSurface,
      tertiary: AppColors.outline,
      onTertiary: Colors.white,
      tertiaryContainer: AppColors.surfacePeach,
      onTertiaryContainer: AppColors.onSurface,
      error: AppColors.errorStrong,
      onError: Colors.white,
      errorContainer: AppColors.errorContainer,
      onErrorContainer: AppColors.onErrorContainer,
      surface: AppColors.surface,
      onSurface: AppColors.onSurface,
      surfaceContainerLowest: AppColors.surfaceCard,
      surfaceContainerLow: Color(0xFFFFF0F1),
      surfaceContainer: AppColors.surfacePeach,
      surfaceContainerHigh: Color(0xFFFFE1E4),
      surfaceContainerHighest: Color(0xFFFFD9DD),
      outline: AppColors.outline,
      outlineVariant: AppColors.outlineVariant,
      shadow: Color(0x146B3A43),
      scrim: Color(0xFF331017),
      inverseSurface: Color(0xFF4C242B),
      onInverseSurface: Color(0xFFFFECED),
      inversePrimary: Color(0xFFFFB59D),
      surfaceTint: Colors.transparent,
    );

    final base = ThemeData.light(useMaterial3: true);

    // Sizes and weights per docs/STYLE.md §2. Quicksand = headlines,
    // Nunito Sans = body and labels.
    final textTheme = TextTheme(
      headlineLarge: GoogleFonts.quicksand(fontSize: 28, fontWeight: FontWeight.w700, height: 36 / 28),
      headlineMedium: GoogleFonts.quicksand(fontSize: 20, fontWeight: FontWeight.w600, height: 28 / 20),
      headlineSmall: GoogleFonts.quicksand(fontSize: 18, fontWeight: FontWeight.w600, height: 24 / 18),
      titleLarge: GoogleFonts.quicksand(fontSize: 22, fontWeight: FontWeight.w600, height: 28 / 22),
      titleMedium: GoogleFonts.nunitoSans(fontSize: 16, fontWeight: FontWeight.w700, height: 24 / 16),
      titleSmall: GoogleFonts.nunitoSans(fontSize: 14, fontWeight: FontWeight.w700, height: 20 / 14),
      bodyLarge: GoogleFonts.nunitoSans(fontSize: 16, fontWeight: FontWeight.w400, height: 24 / 16),
      bodyMedium: GoogleFonts.nunitoSans(fontSize: 14, fontWeight: FontWeight.w400, height: 20 / 14),
      bodySmall: GoogleFonts.nunitoSans(fontSize: 12, fontWeight: FontWeight.w400, height: 18 / 12),
      labelLarge: GoogleFonts.nunitoSans(fontSize: 14, fontWeight: FontWeight.w700, height: 20 / 14),
      labelMedium: GoogleFonts.nunitoSans(fontSize: 12, fontWeight: FontWeight.w700, height: 16 / 12),
      labelSmall: GoogleFonts.nunitoSans(fontSize: 11, fontWeight: FontWeight.w600, height: 14 / 11),
    ).apply(
      displayColor: AppColors.onSurface,
      bodyColor: AppColors.onSurface,
    );
    final chipLabelStyle = GoogleFonts.nunitoSans(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.onSurface);
    final chipSelectedLabelStyle = GoogleFonts.nunitoSans(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white);
    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(9999));

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.surface,
      // M3's default 64 leaves a tall blank band under the title; 56 keeps
      // the header compact and content-first (STYLE.md §6, and the 2 GB
      // target device shows less content per screen).
      appBarTheme: AppBarTheme(
        toolbarHeight: 56,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.onSurface,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: textTheme.headlineMedium,
      ),
      textTheme: textTheme,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryStrong,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.outlineVariant,
          disabledForegroundColor: AppColors.outline,
          minimumSize: const Size.fromHeight(52),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ).copyWith(
          overlayColor: const WidgetStatePropertyAll(Color(0x1FFFFFFF)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryStrong,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.outlineVariant,
          disabledForegroundColor: AppColors.outline,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.onSurface,
          backgroundColor: AppColors.surfaceCard,
          side: const BorderSide(color: AppColors.tertiary, width: 1.5),
          minimumSize: const Size(48, 48),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryStrong,
          minimumSize: const Size(48, 48),
          textStyle: textTheme.labelLarge,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primaryStrong,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: CircleBorder(),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: const WidgetStatePropertyAll(AppColors.primaryStrong),
        checkColor: const WidgetStatePropertyAll(Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: const BorderSide(color: AppColors.tertiary, width: 1.5),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainer,
        hintStyle: textTheme.bodyLarge?.copyWith(color: AppColors.outline),
        prefixIconColor: AppColors.secondary,
        suffixIconColor: AppColors.secondary,
        errorStyle: textTheme.bodySmall?.copyWith(color: AppColors.errorStrong),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9999),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9999),
          borderSide: const BorderSide(color: AppColors.focusRing, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9999),
          borderSide: const BorderSide(color: AppColors.errorStrong, width: 1.5),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.surfaceCard,
        selectedColor: AppColors.primaryStrong,
        checkmarkColor: Colors.white,
        shape: const StadiumBorder(
          side: BorderSide(color: AppColors.tertiary, width: 1.5),
        ),
        labelStyle: chipLabelStyle,
        secondaryLabelStyle: chipSelectedLabelStyle,
        iconTheme: const IconThemeData(color: AppColors.secondary, size: 18),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      cardTheme: base.cardTheme.copyWith(
        color: AppColors.surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.panel)),
      ),
      dialogTheme: base.dialogTheme.copyWith(
        backgroundColor: AppColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.sheet)),
      ),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(
        backgroundColor: AppColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.sheet)),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surfaceCard,
        selectedItemColor: AppColors.primaryStrong,
        unselectedItemColor: AppColors.outline,
        type: BottomNavigationBarType.fixed,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: AppColors.surfaceCard,
        indicatorColor: AppColors.tertiary,
        iconTheme: WidgetStatePropertyAll(IconThemeData(color: AppColors.outline)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.primary),
      snackBarTheme: base.snackBarTheme.copyWith(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.secondary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  /// Rounded (NOT pill) decoration for multi-line notes fields. The theme
  /// default is stadium for single-line controls; notes are containers
  /// (STYLE.md §5), and all border variants must be overridden or the
  /// theme's stadium radii would still apply to focused/error states.
  static InputDecoration notesInputDecoration({required String hint}) {
    final radius = BorderRadius.circular(AppRadii.cardCompact);
    return InputDecoration(
      hintText: hint,
      border: OutlineInputBorder(borderRadius: radius),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: AppColors.focusRing, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: AppColors.errorStrong, width: 1.5),
      ),
    );
  }
}
