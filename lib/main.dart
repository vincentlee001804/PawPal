import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/app.dart';

void main() {
  // TODO(FR-AUTH-01): initialise Supabase before runApp, e.g.
  //   await Supabase.initialize(
  //     url: const String.fromEnvironment('SUPABASE_URL'),
  //     anonKey: const String.fromEnvironment('SUPABASE_ANON_KEY'),
  //   );
  // Hard rule (AGENTS.md #1): the service-role key must NEVER appear here —
  // anon key only, passed via --dart-define, never committed.
  runApp(const ProviderScope(child: PawPalApp()));
}
