import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/config/app_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The shared Supabase client; null in dev mode (no --dart-define).
/// Single source of truth — feature repositories watch this provider.
final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  if (!AppConfig.hasSupabase) return null;
  return Supabase.instance.client;
});

/// Cold-start / hot-restart guard: the session gate can pass while gotrue is
/// still restoring the persisted session, so an immediate fetch can see a
/// null [SupabaseClient.auth.currentUser]. Waits briefly for the first auth
/// event before reading (FR-AUTH-04, FR-OFF-07).
Future<void> settleInitialAuth(SupabaseClient? client) async {
  if (client == null || client.auth.currentUser != null) return;
  try {
    await client.auth.onAuthStateChange.first
        .timeout(const Duration(seconds: 4));
  } catch (_) {}
}
