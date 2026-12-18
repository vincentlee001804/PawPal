import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/config/app_config.dart';
import 'package:pawpal/core/supabase_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Repository over Supabase Auth (FR-AUTH-01..04, FR-AUTH-11).
/// Google Sign-In is FR-AUTH-02; email is the account identifier (FR-AUTH-05).
class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  Session? get currentSession => _client.auth.currentSession;
  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) =>
      _client.auth.signInWithPassword(email: email, password: password);

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    String? displayName,
  }) =>
      _client.auth.signUp(
        email: email,
        password: password,
        data: displayName == null ? null : {'display_name': displayName},
      );

  Future<void> sendPasswordReset(String email) =>
      _client.auth.resetPasswordForEmail(email);

  /// FR-AUTH-07: updates the owner's display name in user metadata.
  Future<UserResponse> updateDisplayName(String displayName) =>
      _client.auth.updateUser(
        UserAttributes(data: {'display_name': displayName}),
      );

  /// Opens the Google OAuth flow; the OS returns to [AppConfig.oauthCallback].
  Future<bool> signInWithGoogle() => _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: AppConfig.oauthCallback,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );

  Future<void> signOut() => _client.auth.signOut();
}

final authRepositoryProvider = Provider<AuthRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? null : AuthRepository(client);
});
