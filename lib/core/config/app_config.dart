/// Build-time configuration. Secrets are passed via --dart-define and never
/// committed (see .env.template). When no values are supplied the app runs in
/// dev mode: no auth gate, features that need the backend show an error.
///
/// Hard rule (AGENTS.md #1, NFR-SEC-03): only the anon key may appear here —
/// never the service-role key.
abstract final class AppConfig {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  static final bool hasSupabase =
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// Deep-link scheme for OAuth callbacks (Google Sign-In, FR-AUTH-02).
  /// Must match the intent-filter in android/app/src/main/AndroidManifest.xml.
  static const String oauthCallback = 'io.supabase.pawpal://login-callback';
}
