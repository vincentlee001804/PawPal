import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/config/app_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The shared Supabase client; null in dev mode (no --dart-define).
/// Single source of truth — feature repositories watch this provider.
final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  if (!AppConfig.hasSupabase) return null;
  return Supabase.instance.client;
});
