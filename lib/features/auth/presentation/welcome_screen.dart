import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/auth/presentation/sign_in_screen.dart';
import 'package:pawpal/features/auth/presentation/sign_up_screen.dart';

/// Onboarding landing (wireframe: welcome_to_pawpal).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const path = '/welcome';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final safeHeight =
        media.size.height - media.padding.top - media.padding.bottom;
    return Scaffold(
      body: SafeArea(
        // The min-height ConstrainedBox + spaceBetween pair pushes the
        // button card down to the safe-area bottom instead of leaving a
        // blank gap under it, while the page stays scrollable on short /
        // large-text screens.
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: safeHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  children: [
                    const SizedBox(height: 16),
                    // Header: on narrow / large-text screens the '100% Loving'
                    // badge moves to its own line instead of truncating
                    // (agent testers: badge clipped to '10...' at 1.3x text).
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final badge = Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.favorite_border,
                                color: theme.colorScheme.primary, size: 20),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text('100% Loving',
                                  style: theme.textTheme.labelMedium
                                      ?.copyWith(color: context.appColors.secondary),
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        );
                        final brand = Row(
                          children: [
                            const _BrandMark(),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('PawPal',
                                    style: theme.textTheme.headlineMedium),
                                Text('WELLNESS & CARE',
                                    style: theme.textTheme.labelSmall
                                        ?.copyWith(color: context.appColors.outline)),
                              ],
                            ),
                          ],
                        );
                        if (constraints.maxWidth < 420) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              brand,
                              const SizedBox(height: 8),
                              Align(
                                  alignment: Alignment.centerRight, child: badge),
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: brand),
                            badge,
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 24),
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
                    const SizedBox(height: 32),
                    Text('Happy Tails & Paws',
                        style: theme.textTheme.headlineLarge,
                        textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    Text(
                      'All-in-one gentle health, feeding & daily tracking '
                      'for your beloved dogs & cats.',
                      style: theme.textTheme.bodyLarge
                          ?.copyWith(color: context.appColors.outline),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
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
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      backgroundColor: context.appColors.secondary,
      child: Icon(Icons.pets, color: Theme.of(context).colorScheme.onSecondary),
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
