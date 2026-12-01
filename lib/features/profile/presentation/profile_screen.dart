import 'package:flutter/material.dart';

/// Placeholder for the Profile tab (pet profiles, account settings).
/// Owner: whoever takes the profile/pets feature area.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const path = '/profile';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: const Center(child: Text('Profile — pets & account (coming soon)')),
    );
  }
}
