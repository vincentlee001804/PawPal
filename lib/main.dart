import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/app.dart';
import 'package:pawpal/core/config/app_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // FR-AUTH-01..04: Supabase Auth backs registration, login, sessions.
  // Skipped when --dart-define values are absent so the app (and tests) run
  // in dev mode without a backend.
  if (AppConfig.hasSupabase) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
  } else {
    debugPrint('PawPal: SUPABASE_URL / SUPABASE_ANON_KEY not set — '
        'running in dev mode (no auth gate, no backend).');
  }

  runApp(const ProviderScope(child: PawPalApp()));
}
