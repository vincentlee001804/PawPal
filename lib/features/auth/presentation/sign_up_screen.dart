import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/auth/presentation/sign_in_screen.dart';
import 'package:pawpal/features/auth/presentation/widgets/auth_error_banner.dart';
import 'package:pawpal/features/auth/view_model/auth_controller.dart';

/// Register with email/password (FR-AUTH-01). Email is the account identifier
/// (FR-AUTH-05); display name is optional and editable later (FR-AUTH-07).
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  static const path = '/sign-up';

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _agreed = false;
  TapGestureRecognizer? _termsTap;

  @override
  void dispose() {
    _termsTap?.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _showTerms() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('PawPal Care Terms',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              Text(
                'PawPal helps you organise your pets\u2019 schedules, '
                'reminders and records. It is an organisational tool, not '
                'veterinary advice \u2014 always consult a licensed '
                'veterinarian about your pet\u2019s health.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Your data belongs to your account and is removed when you '
                'delete your account.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please accept the PawPal Care Terms')),
      );
      return;
    }
    await ref.read(authControllerProvider.notifier).signUp(
          email: _email.text.trim(),
          password: _password.text,
          displayName: _name.text.trim().isEmpty ? null : _name.text.trim(),
        );
    if (!mounted) return;
    final state = ref.read(authControllerProvider);
    if (state.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sign up failed: ${friendlyAuthError(state.error!)}')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account created — check your email to verify.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Sign Up')),
      body: SafeArea(
        // The min-height ConstrainedBox + spaceBetween pair anchors the
        // footer switch link to the bottom safe area while the page stays
        // scrollable (the body shrinks when the keyboard opens, moving the
        // footer up instead of covering the form).
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 16),
                        Text('Join the PawPal family today! 🐾',
                            style: theme.textTheme.headlineSmall),
                        const SizedBox(height: 4),
                        Text(
                          'Create an account to manage schedules and vet records.',
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: context.appColors.outline),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: context.appColors.surfaceCard,
                            borderRadius: BorderRadius.circular(AppRadii.panel),
                            boxShadow: context.appColors.shadowCard,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (authState.hasError)
                                AuthErrorBanner(error: authState.error!),
                              TextFormField(
                                controller: _name,
                                decoration: const InputDecoration(
                                  hintText: 'Display name (optional)',
                                  prefixIcon: Icon(Icons.person_outline),
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                decoration: const InputDecoration(
                                  hintText: 'Email',
                                  prefixIcon: Icon(Icons.alternate_email),
                                ),
                                validator: (v) =>
                                    v != null && v.contains('@') && v.contains('.')
                                        ? null
                                        : 'Enter a valid email',
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _password,
                                obscureText: _obscure,
                                decoration: InputDecoration(
                                  hintText: 'Create password',
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  suffixIcon: IconButton(
                                    tooltip:
                                        _obscure ? 'Show password' : 'Hide password',
                                    icon: Icon(_obscure
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined),
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                  ),
                                ),
                                validator: (v) =>
                                    v != null && v.length >= 6 ? null : 'Min 6 characters',
                              ),
                              const SizedBox(height: 16),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Checkbox(
                                    value: _agreed,
                                    onChanged: (v) =>
                                        setState(() => _agreed = v ?? false),
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 12),
                                      child: Text.rich(
                                        TextSpan(
                                          text: 'I agree to the ',
                                          children: [
                                            TextSpan(
                                              text: 'PawPal Care Terms',
                                              recognizer: _termsTap ??=
                                                  TapGestureRecognizer()
                                                    ..onTap = _showTerms,
                                              style: TextStyle(
                                                color: context.appColors.secondary,
                                                decoration:
                                                    TextDecoration.underline,
                                                decorationColor:
                                                    context.appColors.secondary,
                                              ),
                                            ),
                                            const TextSpan(
                                                text: ' and promise endless treats!'),
                                          ],
                                        ),
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  onPressed: authState.isLoading ? null : _submit,
                                  child: authState.isLoading
                                      ? SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onPrimary),
                                        )
                                      : const Text('Sign Up'),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  const Expanded(child: Divider()),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: Text('or continue with',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: context.appColors.outline)),
                                  ),
                                  const Expanded(child: Divider()),
                                ],
                              ),
                              const SizedBox(height: 16),
                              OutlinedButton(
                                onPressed: authState.isLoading
                                    ? null
                                    : () => ref
                                        .read(authControllerProvider.notifier)
                                        .signInWithGoogle(),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: context.appColors.surfacePeach,
                                  side: BorderSide.none,
                                ),
                                // Centered row so the monochrome G sits
                                // squarely on the label's vertical centre.
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Icon(Icons.g_mobiledata, size: 28),
                                    SizedBox(width: 12),
                                    Text('Google'),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push(SignInScreen.path),
                    child: const Text('Already have an account? Sign In'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
