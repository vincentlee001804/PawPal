import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/theme/theme_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => ThemeModeController.seed = ThemeMode.system);

  test('build returns the seed set in main() (no cold-start flash)', () {
    ThemeModeController.seed = ThemeMode.dark;
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(themeModeProvider), ThemeMode.dark);
  });

  test('setMode updates state and persists for the next launch', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container
        .read(themeModeProvider.notifier)
        .setMode(ThemeMode.light);

    expect(container.read(themeModeProvider), ThemeMode.light);
    final saved = await SharedPreferencesAsync().getString('pawpal_theme_mode');
    expect(saved, 'light');
    expect(await loadSavedThemeMode(), ThemeMode.light);
  });

  test('loadSavedThemeMode falls back to system for unknown values', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(
            {'pawpal_theme_mode': 'garbage'});
    expect(await loadSavedThemeMode(), ThemeMode.system);
  });

  test('loadSavedThemeMode falls back to system when nothing is saved',
      () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    expect(await loadSavedThemeMode(), ThemeMode.system);
  });

  group('dark theme contrast smoke tests (WCAG AA 4.5:1 for text)', () {
    double luminance(Color c) {
      double channel(double v) {
        v /= 255;
        return v <= 0.03928 ? v / 12.92 : _pow((v + 0.055) / 1.055, 2.4);
      }

      return 0.2126 * channel(c.r * 255) +
          0.7152 * channel(c.g * 255) +
          0.0722 * channel(c.b * 255);
    }

    double contrast(Color a, Color b) {
      final la = luminance(a);
      final lb = luminance(b);
      final (hi, lo) = la > lb ? (la, lb) : (lb, la);
      return (hi + 0.05) / (lo + 0.05);
    }

    void expectAa(Color fg, Color bg, String pair) {
      expect(
        contrast(fg, bg),
        greaterThanOrEqualTo(4.5),
        reason: '$pair should meet WCAG AA on dark',
      );
    }

    test('key dark token pairs', () {
      const dark = AppThemeColors.dark;
      expectAa(dark.onSurface, dark.surface, 'onSurface/surface');
      expectAa(dark.onSurface, dark.surfaceCard, 'onSurface/surfaceCard');
      expectAa(dark.outline, dark.surface, 'outline/surface');
      expectAa(dark.onErrorContainer, dark.errorContainer,
          'onErrorContainer/errorContainer');
      expectAa(dark.successStrong, dark.successContainer,
          'successStrong/successContainer');
      expectAa(dark.warningStrong, dark.warningContainer,
          'warningStrong/warningContainer');
      // Buttons: onPrimary text on the primaryStrong fill.
      const onPrimaryDark = Color(0xFF4A1F10);
      expectAa(onPrimaryDark, dark.primaryStrong, 'onPrimary/primaryStrong');
      expectAa(dark.primaryStrong, dark.surface, 'primaryStrong link/surface');
    });

    test('light theme is unchanged on key pairs', () {
      const light = AppThemeColors.light;
      expectAa(light.onSurface, light.surface, 'onSurface/surface');
      expectAa(light.outline, light.surface, 'outline/surface');
      expectAa(light.onErrorContainer, light.errorContainer,
          'onErrorContainer/errorContainer');
    });
  });
}

double _pow(double base, double exp) {
  var result = 1.0;
  for (var i = 0; i < exp; i++) {
    result *= base;
  }
  return result;
}
