import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide appearance setting: light / dark / follow the system.
///
/// Stored with [SharedPreferencesAsync] under a device-level key. Unlike the
/// offline cache (AGENTS.md rule 4), this preference is device-scoped: it
/// survives logout/login and is never cleared with account data.
final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
    ThemeModeController.new);

class ThemeModeController extends Notifier<ThemeMode> {
  /// Seed read in main() from the persisted preference before runApp so the
  /// first frame already renders in the saved mode (no light flash on a
  /// dark-mode cold start).
  static ThemeMode seed = ThemeMode.system;

  @override
  ThemeMode build() => seed;

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final prefs = SharedPreferencesAsync();
    await prefs.setString(_key, mode.name);
  }

  static const _key = 'pawpal_theme_mode';
}

/// Reads the persisted mode; falls back to following the system.
Future<ThemeMode> loadSavedThemeMode() async {
  final saved = await SharedPreferencesAsync().getString('pawpal_theme_mode');
  return ThemeMode.values.asNameMap()[saved] ?? ThemeMode.system;
}
