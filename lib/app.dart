import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/router/app_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/theme/theme_controller.dart';

class PawPalApp extends ConsumerWidget {
  const PawPalApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: 'PawPal',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: AppRouter.router,
      // Device-appropriate date/time formats (agent testers: en-GB
      // phones saw US MM/DD/YYYY and en-US phones saw DD/MM + 24h).
      // UI stays English-only per SRS; formats follow the locale.
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en', 'GB'),
        Locale('en', 'US'),
        Locale('en'),
      ],
    );
  }
}
