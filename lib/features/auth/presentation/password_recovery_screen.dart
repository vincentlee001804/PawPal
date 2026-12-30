import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/auth/presentation/widgets/auth_error_banner.dart';
import 'package:pawpal/features/auth/view_model/auth_controller.dart';

/// Password reset via email (FR-AUTH-03). The wireframe's SMS/OTP variant is
/// out of SRS scope; Supabase sends a reset link to the registered email.
class PasswordRecoveryScreen extends ConsumerStatefulWidget {
  const PasswordRecoveryScreen({super.key});

  static const path = '/password-recovery';

  @override
  ConsumerState<PasswordRecoveryScreen> createState() =>
      _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState
    extends ConsumerState<PasswordRecoveryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref
        .read(authControllerProvider.notifier)
        .sendPasswordReset(_email.text.trim());
    if (!mounted) return;
    final state = ref.read(authControllerProvider);
    if (state.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Request failed: ${friendlyAuthError(state.error!)}')),
      );
    } else {
      setState(() => _sent = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Forgot Password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: _sent
              ? Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: context.appColors.surfaceCard,
                    borderRadius: BorderRadius.circular(AppRadii.panel),
                    boxShadow: context.appColors.shadowCard,
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: context.appColors.successContainer,
                        child: Icon(Icons.mark_email_read_outlined,
                            size: 32, color: context.appColors.successStrong),
                      ),
                      const SizedBox(height: 16),
                      Text('Check your inbox',
                          style: theme.textTheme.headlineMedium),
                      const SizedBox(height: 8),
                      Text(
                        'If an account exists for ${_email.text.trim()}, a reset '
                        'link is on its way. The link expires after one hour.',
                        style: theme.textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: context.appColors.surfaceCard,
                    borderRadius: BorderRadius.circular(AppRadii.panel),
                    boxShadow: context.appColors.shadowCard,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text("Don't worry, it happens to the best of pet parents.",
                            style: theme.textTheme.headlineSmall),
                        const SizedBox(height: 8),
                        Text(
                          'Enter your registered email and we will send you '
                          'a reset link.',
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: context.appColors.outline),
                        ),
                        const SizedBox(height: 20),
                        if (authState.hasError)
                          AuthErrorBanner(error: authState.error!),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            hintText: 'Registered email',
                            prefixIcon: Icon(Icons.alternate_email),
                          ),
                          validator: (v) =>
                              v != null && v.contains('@') && v.contains('.')
                                  ? null
                                  : 'Enter a valid email',
                        ),
                        const SizedBox(height: 24),
                        FilledButton(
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
                              : const Text('Send Recovery Link'),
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
