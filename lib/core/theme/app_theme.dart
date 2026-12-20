import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// PawPal light design tokens — single source of truth for the light palette.
///
/// Derived from docs/STYLE.md (which derives from the Stitch wireframe
/// design system). Never hardcode hex values in widgets; widgets read the
/// theme-resolved [AppThemeColors] via `context.appColors`, which is built
/// from these (and, in dark mode, [AppDarkColors]) tokens. Where the
/// wireframe and docs/STYLE.md disagree, this file wins — flag
/// discrepancies to the team.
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
}

/// PawPal dark palette — the warm "unlit" counterpart of [AppColors]:
/// deep plum-brown surfaces, softened terracotta, light warm text.
/// Contrast targets mirror the light palette (WCAG AA 4.5:1 for text).
abstract final class AppDarkColors {
  /// Decorative terracotta accent (non-text use).
  static const Color primary = Color(0xFFF2997A);

  /// Button/link terracotta: dark text #4A1F10 on it is 6.4:1; on the dark
  /// surface it is 7.8:1.
  static const Color primaryStrong = Color(0xFFEF9A7B);
  static const Color primaryPressed = Color(0xFFD88163);

  /// Lightened plum for icons and emphasis — 6:1 on cards, 5.4:1 on the
  /// scaffold background.
  static const Color secondary = Color(0xFFC9A2A9);
  static const Color tertiary = Color(0xFF6E4A53);

  /// Sunken/inset surfaces (form fields): one step above the scaffold
  /// background, one below cards.
  static const Color surfacePeach = Color(0xFF2E1B21);

  /// App background — deep warm near-black plum so cards and sheets read
  /// as clearly lighter steps above it.
  static const Color surface = Color(0xFF1F1014);

  /// Raised cards, sheets, dialogs — the lightest surface step (1.35:1
  /// against [surface], plus tonal separation from [surfacePeach]).
  static const Color surfaceCard = Color(0xFF40262F);
  static const Color onSurface = Color(0xFFF6E8E4);

  /// Captions, hints, secondary text: 12.8:1 on the background — muted
  /// hues read dimmer than neutral grays at equal contrast, so this sits
  /// well above the WCAG floor.
  static const Color outline = Color(0xFFE5D2CC);

  /// Borders and dividers: 1.8:1 on cards — visible without glowing.
  static const Color outlineVariant = Color(0xFF5E434D);
  static const Color success = Color(0xFF9CC4A0);
  static const Color successStrong = Color(0xFFA9D2AD);
  static const Color successContainer = Color(0xFF22392A);
  static const Color warning = Color(0xFFE8B96A);
  static const Color warningStrong = Color(0xFFF0C37E);
  static const Color warningContainer = Color(0xFF453117);
  static const Color error = Color(0xFFE88A8A);

  /// Destructive fill: white text on it is 4.9:1.
  static const Color errorStrong = Color(0xFFB84F4F);
  static const Color errorContainer = Color(0xFF4A2226);

  /// Pill text on [errorContainer]: 7.1:1.
  static const Color onErrorContainer = Color(0xFFF2A6A6);

  /// Focus ring for text fields (2px) — visible against the dark inset
  /// field fill.
  static const Color focusRing = primary;

  /// Higher-luminance versions of [AppColors.petAccents] so pet
  /// colour-coding stays distinguishable on dark cards.
  static const List<Color> petAccents = [
    Color(0xFFE88A66), // terracotta
    Color(0xFF8BB492), // sage
    Color(0xFFB08590), // dusty plum
    Color(0xFFE0A94F), // amber
    Color(0xFFD48FA0), // rose
  ];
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

/// Light tinted ambient shadows (STYLE.md §4) — soft plum/terracotta
/// diffusion, never harsh black. Prefer tonal layering over stacking
/// shadows.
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

/// Dark shadows (STYLE.md §4/§7): depth on dark surfaces comes from tonal
/// contrast, so card shadows disappear; the FAB keeps a soft terracotta
/// glow.
abstract final class AppDarkShadows {
  static const List<BoxShadow> card = [];
  static const List<BoxShadow> compact = [];
  static const List<BoxShadow> fab = [
    BoxShadow(color: Color(0x66F2997A), blurRadius: 20, offset: Offset(0, 8)),
  ];
}

/// Theme-resolved PawPal semantic colors, registered as a ThemeExtension on
/// both [AppTheme.light] and [AppTheme.dark]. Widgets read colors through
/// `context.appColors` (never the static [AppColors]/[AppDarkColors]
/// classes) so they follow the active theme.
@immutable
class AppThemeColors extends ThemeExtension<AppThemeColors> {
  const AppThemeColors({
    required this.primary,
    required this.primaryStrong,
    required this.primaryPressed,
    required this.secondary,
    required this.tertiary,
    required this.surfacePeach,
    required this.surface,
    required this.surfaceCard,
    required this.onSurface,
    required this.outline,
    required this.outlineVariant,
    required this.focusRing,
    required this.success,
    required this.successStrong,
    required this.successContainer,
    required this.warning,
    required this.warningStrong,
    required this.warningContainer,
    required this.error,
    required this.errorStrong,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.petAccents,
    required this.shadowCard,
    required this.shadowCompact,
    required this.shadowFab,
  });

  final Color primary;
  final Color primaryStrong;
  final Color primaryPressed;
  final Color secondary;
  final Color tertiary;
  final Color surfacePeach;
  final Color surface;
  final Color surfaceCard;
  final Color onSurface;
  final Color outline;
  final Color outlineVariant;
  final Color focusRing;
  final Color success;
  final Color successStrong;
  final Color successContainer;
  final Color warning;
  final Color warningStrong;
  final Color warningContainer;
  final Color error;
  final Color errorStrong;
  final Color errorContainer;
  final Color onErrorContainer;
  final List<Color> petAccents;
  final List<BoxShadow> shadowCard;
  final List<BoxShadow> shadowCompact;
  final List<BoxShadow> shadowFab;

  static const AppThemeColors light = AppThemeColors(
    primary: AppColors.primary,
    primaryStrong: AppColors.primaryStrong,
    primaryPressed: AppColors.primaryPressed,
    secondary: AppColors.secondary,
    tertiary: AppColors.tertiary,
    surfacePeach: AppColors.surfacePeach,
    surface: AppColors.surface,
    surfaceCard: AppColors.surfaceCard,
    onSurface: AppColors.onSurface,
    outline: AppColors.outline,
    outlineVariant: AppColors.outlineVariant,
    focusRing: AppColors.focusRing,
    success: AppColors.success,
    successStrong: AppColors.successStrong,
    successContainer: AppColors.successContainer,
    warning: AppColors.warning,
    warningStrong: AppColors.warningStrong,
    warningContainer: AppColors.warningContainer,
    error: AppColors.error,
    errorStrong: AppColors.errorStrong,
    errorContainer: AppColors.errorContainer,
    onErrorContainer: AppColors.onErrorContainer,
    petAccents: AppColors.petAccents,
    shadowCard: AppShadows.card,
    shadowCompact: AppShadows.compact,
    shadowFab: AppShadows.fab,
  );

  static const AppThemeColors dark = AppThemeColors(
    primary: AppDarkColors.primary,
    primaryStrong: AppDarkColors.primaryStrong,
    primaryPressed: AppDarkColors.primaryPressed,
    secondary: AppDarkColors.secondary,
    tertiary: AppDarkColors.tertiary,
    surfacePeach: AppDarkColors.surfacePeach,
    surface: AppDarkColors.surface,
    surfaceCard: AppDarkColors.surfaceCard,
    onSurface: AppDarkColors.onSurface,
    outline: AppDarkColors.outline,
    outlineVariant: AppDarkColors.outlineVariant,
    focusRing: AppDarkColors.focusRing,
    success: AppDarkColors.success,
    successStrong: AppDarkColors.successStrong,
    successContainer: AppDarkColors.successContainer,
    warning: AppDarkColors.warning,
    warningStrong: AppDarkColors.warningStrong,
    warningContainer: AppDarkColors.warningContainer,
    error: AppDarkColors.error,
    errorStrong: AppDarkColors.errorStrong,
    errorContainer: AppDarkColors.errorContainer,
    onErrorContainer: AppDarkColors.onErrorContainer,
    petAccents: AppDarkColors.petAccents,
    shadowCard: AppDarkShadows.card,
    shadowCompact: AppDarkShadows.compact,
    shadowFab: AppDarkShadows.fab,
  );

  /// Accent for pet [index] — distinct hues for telling pets apart when
  /// "All Pets" is selected (card edge bar, avatar ring, calendar dots).
  Color petAccent(int index) => petAccents[index.abs() % petAccents.length];

  @override
  AppThemeColors copyWith({
    Color? primary,
    Color? primaryStrong,
    Color? primaryPressed,
    Color? secondary,
    Color? tertiary,
    Color? surfacePeach,
    Color? surface,
    Color? surfaceCard,
    Color? onSurface,
    Color? outline,
    Color? outlineVariant,
    Color? focusRing,
    Color? success,
    Color? successStrong,
    Color? successContainer,
    Color? warning,
    Color? warningStrong,
    Color? warningContainer,
    Color? error,
    Color? errorStrong,
    Color? errorContainer,
    Color? onErrorContainer,
    List<Color>? petAccents,
    List<BoxShadow>? shadowCard,
    List<BoxShadow>? shadowCompact,
    List<BoxShadow>? shadowFab,
  }) {
    return AppThemeColors(
      primary: primary ?? this.primary,
      primaryStrong: primaryStrong ?? this.primaryStrong,
      primaryPressed: primaryPressed ?? this.primaryPressed,
      secondary: secondary ?? this.secondary,
      tertiary: tertiary ?? this.tertiary,
      surfacePeach: surfacePeach ?? this.surfacePeach,
      surface: surface ?? this.surface,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      onSurface: onSurface ?? this.onSurface,
      outline: outline ?? this.outline,
      outlineVariant: outlineVariant ?? this.outlineVariant,
      focusRing: focusRing ?? this.focusRing,
      success: success ?? this.success,
      successStrong: successStrong ?? this.successStrong,
      successContainer: successContainer ?? this.successContainer,
      warning: warning ?? this.warning,
      warningStrong: warningStrong ?? this.warningStrong,
      warningContainer: warningContainer ?? this.warningContainer,
      error: error ?? this.error,
      errorStrong: errorStrong ?? this.errorStrong,
      errorContainer: errorContainer ?? this.errorContainer,
      onErrorContainer: onErrorContainer ?? this.onErrorContainer,
      petAccents: petAccents ?? this.petAccents,
      shadowCard: shadowCard ?? this.shadowCard,
      shadowCompact: shadowCompact ?? this.shadowCompact,
      shadowFab: shadowFab ?? this.shadowFab,
    );
  }

  @override
  AppThemeColors lerp(ThemeExtension<AppThemeColors>? other, double t) {
    if (other is! AppThemeColors) return this;
    Color lerpColor(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppThemeColors(
      primary: lerpColor(primary, other.primary),
      primaryStrong: lerpColor(primaryStrong, other.primaryStrong),
      primaryPressed: lerpColor(primaryPressed, other.primaryPressed),
      secondary: lerpColor(secondary, other.secondary),
      tertiary: lerpColor(tertiary, other.tertiary),
      surfacePeach: lerpColor(surfacePeach, other.surfacePeach),
      surface: lerpColor(surface, other.surface),
      surfaceCard: lerpColor(surfaceCard, other.surfaceCard),
      onSurface: lerpColor(onSurface, other.onSurface),
      outline: lerpColor(outline, other.outline),
      outlineVariant: lerpColor(outlineVariant, other.outlineVariant),
      focusRing: lerpColor(focusRing, other.focusRing),
      success: lerpColor(success, other.success),
      successStrong: lerpColor(successStrong, other.successStrong),
      successContainer: lerpColor(successContainer, other.successContainer),
      warning: lerpColor(warning, other.warning),
      warningStrong: lerpColor(warningStrong, other.warningStrong),
      warningContainer: lerpColor(warningContainer, other.warningContainer),
      error: lerpColor(error, other.error),
      errorStrong: lerpColor(errorStrong, other.errorStrong),
      errorContainer: lerpColor(errorContainer, other.errorContainer),
      onErrorContainer: lerpColor(onErrorContainer, other.onErrorContainer),
      petAccents: t < 0.5 ? petAccents : other.petAccents,
      shadowCard: t < 0.5 ? shadowCard : other.shadowCard,
      shadowCompact: t < 0.5 ? shadowCompact : other.shadowCompact,
      shadowFab: t < 0.5 ? shadowFab : other.shadowFab,
    );
  }
}

/// Convenience accessor so widgets read `context.appColors` instead of
/// `Theme.of(context).extension<AppThemeColors>()`.
extension AppThemeColorsX on BuildContext {
  AppThemeColors get appColors =>
      Theme.of(this).extension<AppThemeColors>() ?? AppThemeColors.light;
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
      extensions: const [AppThemeColors.light],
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

  static ThemeData get dark {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppDarkColors.primaryStrong,
      onPrimary: Color(0xFF4A1F10),
      primaryContainer: Color(0xFF6B3A2C),
      onPrimaryContainer: Color(0xFFFFD9C8),
      secondary: AppDarkColors.secondary,
      onSecondary: Color(0xFF3A2327),
      secondaryContainer: Color(0xFF544047),
      onSecondaryContainer: Color(0xFFF3DDE0),
      tertiary: AppDarkColors.outline,
      onTertiary: Color(0xFF2A1519),
      tertiaryContainer: Color(0xFF4A3036),
      onTertiaryContainer: Color(0xFFF3DDE0),
      error: AppDarkColors.errorStrong,
      onError: Colors.white,
      errorContainer: AppDarkColors.errorContainer,
      onErrorContainer: AppDarkColors.onErrorContainer,
      surface: AppDarkColors.surface,
      onSurface: AppDarkColors.onSurface,
      surfaceContainerLowest: AppDarkColors.surfaceCard,
      surfaceContainerLow: Color(0xFF2A1820),
      surfaceContainer: AppDarkColors.surfacePeach,
      surfaceContainerHigh: Color(0xFF462B35),
      surfaceContainerHighest: Color(0xFF50303B),
      outline: AppDarkColors.outline,
      outlineVariant: AppDarkColors.outlineVariant,
      shadow: Color(0x66000000),
      scrim: Color(0xE614090B),
      inverseSurface: Color(0xFFF6E8E4),
      onInverseSurface: Color(0xFF2A1519),
      inversePrimary: Color(0xFFBF4F34),
      surfaceTint: Colors.transparent,
    );

    final base = ThemeData.dark(useMaterial3: true);

    // Same type scale as light (STYLE.md §2); only the colors change.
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
      displayColor: AppDarkColors.onSurface,
      bodyColor: AppDarkColors.onSurface,
    );
    final chipLabelStyle = GoogleFonts.nunitoSans(fontSize: 12, fontWeight: FontWeight.w700, color: AppDarkColors.onSurface);
    final chipSelectedLabelStyle = GoogleFonts.nunitoSans(fontSize: 12, fontWeight: FontWeight.w700, color: const Color(0xFF4A1F10));
    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(9999));

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppDarkColors.surface,
      extensions: const [AppThemeColors.dark],
      appBarTheme: AppBarTheme(
        toolbarHeight: 56,
        backgroundColor: AppDarkColors.surface,
        foregroundColor: AppDarkColors.onSurface,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: textTheme.headlineMedium,
      ),
      textTheme: textTheme,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppDarkColors.primaryStrong,
          foregroundColor: const Color(0xFF4A1F10),
          disabledBackgroundColor: AppDarkColors.outlineVariant,
          disabledForegroundColor: AppDarkColors.outline,
          minimumSize: const Size.fromHeight(52),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ).copyWith(
          overlayColor: const WidgetStatePropertyAll(Color(0x1F000000)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppDarkColors.primaryStrong,
          foregroundColor: const Color(0xFF4A1F10),
          disabledBackgroundColor: AppDarkColors.outlineVariant,
          disabledForegroundColor: AppDarkColors.outline,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppDarkColors.onSurface,
          backgroundColor: AppDarkColors.surfaceCard,
          side: const BorderSide(color: AppDarkColors.tertiary, width: 1.5),
          minimumSize: const Size(48, 48),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppDarkColors.primaryStrong,
          minimumSize: const Size(48, 48),
          textStyle: textTheme.labelLarge,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppDarkColors.primaryStrong,
        foregroundColor: Color(0xFF4A1F10),
        elevation: 4,
        shape: CircleBorder(),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: const WidgetStatePropertyAll(AppDarkColors.primaryStrong),
        checkColor: const WidgetStatePropertyAll(Color(0xFF4A1F10)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: const BorderSide(color: AppDarkColors.tertiary, width: 1.5),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainer,
        hintStyle: textTheme.bodyLarge?.copyWith(color: AppDarkColors.outline),
        prefixIconColor: AppDarkColors.secondary,
        suffixIconColor: AppDarkColors.secondary,
        errorStyle: textTheme.bodySmall?.copyWith(color: AppDarkColors.errorStrong),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9999),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9999),
          borderSide: const BorderSide(color: AppDarkColors.focusRing, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9999),
          borderSide: const BorderSide(color: AppDarkColors.errorStrong, width: 1.5),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppDarkColors.surfaceCard,
        selectedColor: AppDarkColors.primaryStrong,
        checkmarkColor: const Color(0xFF4A1F10),
        shape: const StadiumBorder(
          side: BorderSide(color: AppDarkColors.tertiary, width: 1.5),
        ),
        labelStyle: chipLabelStyle,
        secondaryLabelStyle: chipSelectedLabelStyle,
        iconTheme: const IconThemeData(color: AppDarkColors.secondary, size: 18),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      cardTheme: base.cardTheme.copyWith(
        color: AppDarkColors.surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.panel)),
      ),
      dialogTheme: base.dialogTheme.copyWith(
        backgroundColor: AppDarkColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.sheet)),
      ),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(
        backgroundColor: AppDarkColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.sheet)),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppDarkColors.surfaceCard,
        selectedItemColor: AppDarkColors.primaryStrong,
        unselectedItemColor: AppDarkColors.outline,
        type: BottomNavigationBarType.fixed,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: AppDarkColors.surfaceCard,
        indicatorColor: AppDarkColors.tertiary,
        iconTheme: WidgetStatePropertyAll(IconThemeData(color: AppDarkColors.outline)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppDarkColors.primary),
      snackBarTheme: base.snackBarTheme.copyWith(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF544047),
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: const Color(0xFFF3DDE0)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  /// Rounded (NOT pill) decoration for multi-line notes fields. The theme
  /// default is stadium for single-line controls; notes are containers
  /// (STYLE.md §5), and all border variants must be overridden or the
  /// theme's stadium radii would still apply to focused/error states.
  static InputDecoration notesInputDecoration(
    BuildContext context, {
    required String hint,
  }) {
    final colors = context.appColors;
    final radius = BorderRadius.circular(AppRadii.cardCompact);
    return InputDecoration(
      hintText: hint,
      border: OutlineInputBorder(borderRadius: radius),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: colors.focusRing, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: colors.errorStrong, width: 1.5),
      ),
    );
  }
}
