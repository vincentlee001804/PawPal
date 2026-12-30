import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/network/network_failure.dart';
import 'package:pawpal/features/auth/data/auth_repository.dart';
import 'package:pawpal/features/explore/data/explore_repository.dart';
import 'package:pawpal/features/profile/view_model/profile_controller.dart';
import 'package:pawpal/features/records/view_model/records_controller.dart';
import 'package:pawpal/features/schedule/data/notification_history_repository.dart';
import 'package:pawpal/features/schedule/data/reminder_scheduler.dart';
import 'package:pawpal/features/schedule/view_model/schedule_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Maps backend auth failures to user-facing messages. Raw
/// AuthApiExceptions (status codes, machine codes) must never reach
/// the UI — spotted by agent testers as "raw AuthApiException shown
/// in snackbars".
String friendlyAuthError(Object error) {
  if (isNetworkFailure(error)) {
    return "Can't reach the server — check your connection and try again.";
  }
  if (error is AuthException) {
    switch (error.code) {
      case 'email_not_confirmed':
        return 'Please confirm your email address first, then sign in.';
      case 'over_email_send_rate_limit':
        return 'Too many attempts — please wait a minute and try again.';
      case 'invalid_credentials':
        return 'Wrong email or password.';
      case 'user_already_exists':
        return 'An account with this email already exists — try signing in.';
      case 'weak_password':
        return 'Password is too weak — use at least 6 characters.';
      case 'invalid_email':
        return 'That email address does not look right.';
      case 'session_expired':
        return 'Your session expired — please sign in again.';
    }
  }
  return 'Something went wrong — please try again.';
}

/// UI-facing auth actions. Each method surfaces failures through [state] so
/// views can show snackbars / inline errors.
final authControllerProvider =
    AsyncNotifierProvider<AuthController, void>(AuthController.new);

class AuthController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  AuthRepository get _repo {
    final repo = ref.read(authRepositoryProvider);
    if (repo == null) {
      throw StateError(
        'Backend not configured. Run with --dart-define=SUPABASE_URL/... '
        '(see README → Run the app).',
      );
    }
    return repo;
  }

  Future<void> signIn({required String email, required String password}) =>
      _run(() => _repo.signInWithPassword(email: email, password: password),
          resetData: true);

  Future<void> signUp({
    required String email,
    required String password,
    String? displayName,
  }) =>
      _run(
        () => _repo.signUp(
          email: email,
          password: password,
          displayName: displayName,
        ),
        resetData: true,
      );

  Future<void> sendPasswordReset(String email) =>
      _run(() => _repo.sendPasswordReset(email));

  /// FR-AUTH-07: returns null on success, or a friendly error message.
  Future<String?> updateDisplayName(String displayName) async {
    try {
      await _repo.updateDisplayName(displayName);
      return null;
    } catch (e) {
      return friendlyAuthError(e);
    }
  }

  Future<void> signInWithGoogle() =>
      _run(() => _repo.signInWithGoogle(), resetData: true);

  Future<void> signOut() async {
    await _run(() => _repo.signOut(), resetData: true);
    if (!state.hasError) {
      // A prior user's local alarms must not keep firing on a shared phone
      // after logout (FR-AUTH-04, FR-NOT-03).
      try {
        await ref.read(reminderSchedulerProvider).cancelAllLocalAlarms();
      } catch (_) {}
    }
  }

  /// Account switches must never show the previous account's data
  /// (FR-OFF-07; spotted by agent testers: "Home briefly shows the
  /// previous account's entry after signing up a new account"). Drop
  /// every cached data provider on auth changes so the next read is a
  /// fresh, account-scoped fetch.
  Future<void> _run(Future<dynamic> Function() action,
      {bool resetData = false}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(action);
    if (!resetData || state.hasError) return;
    ref
      ..invalidate(scheduleControllerProvider)
      ..invalidate(petsListProvider)
      ..invalidate(servicesListProvider)
      ..invalidate(notificationHistoryListProvider)
      ..invalidate(recordsControllerProvider);
  }
}
