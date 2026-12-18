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
  static const Color primaryDark = Color(0xFFD06744);
  static const Color secondary = Color(0xFF6B3A43);
  static const Color tertiary = Color(0xFFFCD9CC);
  static const Color surfacePeach = Color(0xFFFDE8E1);
  static const Color surface = Color(0xFFFFF9F6);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF542B32);
  static const Color outline = Color(0xFF89726B);
  static const Color outlineVariant = Color(0xFFDCC1B9);
  static const Color success = Color(0xFF6DA073);
  static const Color warning = Color(0xFFEBA846);
  static const Color error = Color(0xFFD65A5A);
  static const Color errorContainer = Color(0xFFFFDFDD);
  static const Color onErrorContainer = Color(0xFF93000A);

  /// Focus ring for text fields (2px), per docs/STYLE.md §5.
  static const Color focusRing = primary;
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

abstract final class AppTheme {
  static ThemeData get light {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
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
      error: AppColors.error,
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
      titleSmall: GoogleFonts.nunitoSans(fontSize: 14, fontWeight: FontWeight.w600, height: 20 / 14),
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

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.surface,
      // M3's default 64 leaves a tall blank band under the title; 56 keeps
      // the header compact and content-first (STYLE.md §6, and the 2 GB
      // target device shows less content per screen).
      appBarTheme: const AppBarTheme(toolbarHeight: 56),
      textTheme: textTheme,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: const StadiumBorder(),
          textStyle: textTheme.labelLarge,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: const StadiumBorder(),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainer,
        hintStyle: textTheme.bodyLarge?.copyWith(color: AppColors.outline),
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
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(
          side: BorderSide(color: AppColors.tertiary, width: 1.5),
        ),
        selectedColor: AppColors.primary,
        labelStyle: chipLabelStyle,
        secondaryLabelStyle: chipSelectedLabelStyle,        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      cardTheme: base.cardTheme.copyWith(
        color: AppColors.surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      ),
      dialogTheme: base.dialogTheme.copyWith(
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      ),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(
        backgroundColor: AppColors.surfaceCard,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surfaceCard,
        selectedItemColor: AppColors.primary,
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
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }
}
