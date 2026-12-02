import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/features/auth/data/auth_repository.dart';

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
      _run(() => _repo.signInWithPassword(email: email, password: password));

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
      );

  Future<void> sendPasswordReset(String email) =>
      _run(() => _repo.sendPasswordReset(email));

  Future<void> signInWithGoogle() => _run(() => _repo.signInWithGoogle());

  Future<void> signOut() => _run(() => _repo.signOut());

  Future<void> _run(Future<dynamic> Function() action) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(action);
  }
}
