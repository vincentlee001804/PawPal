import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/auth/presentation/sign_in_screen.dart';
import 'package:pawpal/features/auth/presentation/sign_up_screen.dart';

/// Onboarding landing (wireframe: welcome_to_pawpal). Fixed-height,
/// non-scrolling: the content fits the viewport and the leftover height
/// is spread evenly between the groups.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const path = '/welcome';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          // spaceBetween spreads the leftover height evenly between the
          // content groups instead of pooling it into one large blank gap.
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // The paw and the brand name form one visual group — fixed
              // 12px gap, no flexible slack between them.
              Column(
                children: [
                  Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.appColors.surfacePeach,
                      border: Border.all(color: context.appColors.tertiary, width: 14),
                    ),
                    child: Center(
                      child: CircleAvatar(
                        radius: 72,
                        backgroundColor: context.appColors.primary,
                        child: Icon(
                          Icons.pets,
                          size: 72,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // PawPal is the biggest, boldest text on the screen.
                  Text('PawPal',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                      )),
                  Text('WELLNESS & CARE',
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: context.appColors.outline)),
                ],
              ),
              Column(
                children: [
                  // The tagline — deliberately smaller/lighter than the
                  // brand name so it reads as a subtitle.
                  Text('Happy Tails & Paws',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontSize: 23,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  Text(
                    'All-in-one gentle health, feeding & daily tracking '
                    'for your beloved dogs & cats.',
                    style: theme.textTheme.bodyLarge
                        ?.copyWith(color: context.appColors.outline),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: const [
                  _FeatureChip(icon: Icons.vaccines, label: 'Vaccine & Med Alerts'),
                  _FeatureChip(icon: Icons.directions_walk, label: 'Daily Walks & Meals'),
                  _FeatureChip(icon: Icons.monitor_weight_outlined, label: 'Weight & Vet Logs'),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: context.appColors.surfaceCard,
                  borderRadius: BorderRadius.circular(AppRadii.panel),
                  boxShadow: context.appColors.shadowCard,
                ),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => context.push(SignUpScreen.path),
                        icon: const Icon(Icons.pets),
                        label: const Text('Get Started Free'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => context.push(SignInScreen.path),
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              Theme.of(context).colorScheme.primaryContainer,
                          foregroundColor:
                              Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                        child: const Text('I already have an account'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 16, color: context.appColors.secondary),
      label: Text(label),
    );
  }
}
