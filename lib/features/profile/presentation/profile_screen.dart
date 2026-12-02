import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/config/app_config.dart';
import 'package:pawpal/features/auth/view_model/auth_controller.dart';

/// Placeholder for the Profile tab (pet profiles, account settings).
/// Owner: Jia Jin (#12) — this only adds the logout action (FR-AUTH-04/07).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  static const path = '/profile';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          if (AppConfig.hasSupabase)
            IconButton(
              tooltip: 'Log out',
              icon: const Icon(Icons.logout),
              onPressed: () =>
                  ref.read(authControllerProvider.notifier).signOut(),
            ),
        ],
      ),
      body: const Center(child: Text('Profile — pets & account (coming soon)')),
    );
  }
}
