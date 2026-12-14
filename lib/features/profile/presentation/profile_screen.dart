import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/config/app_config.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/widgets/pawpal_scaffold.dart';
import 'package:pawpal/features/auth/view_model/auth_controller.dart';
import 'package:pawpal/features/records/presentation/records_screen.dart';

/// Placeholder for the Profile tab (pet profiles, account settings).
/// Owner: Jia Jin (#12) — replace this with the real profile; keep the
/// records entry (wireframe: "Medical Passport & Records" button).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  static const path = '/profile';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PawPalScaffold(
      title: 'Profile',
      actions: [
        if (AppConfig.hasSupabase)
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
          ),
      ],
      body: ListView(
        // Insets come from PawPalScaffold.contentPadding.
        padding: EdgeInsets.zero,
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.surfacePeach,
                child: Icon(Icons.vaccines,
                    color: AppColors.secondary),
              ),
              title: const Text('Vaccination Records'),
              subtitle: const Text('Vaccine history & next-due reminders'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(RecordsScreen.path),
            ),
          ),
          const SizedBox(height: 24),
          const Center(child: Text('Pet profiles — coming soon')),
        ],
      ),
    );
  }
}
