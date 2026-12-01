import 'package:flutter/material.dart';

/// Placeholder for the Service tab (Explore: nearby pet services).
/// Owner: whoever takes the explore feature area.
/// Note (AGENTS.md #10/#11): listings are text-based — no ratings,
/// no verified badges, no cover photos.
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  static const path = '/explore';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Service')),
      body: const Center(child: Text('Explore — nearby pet services (coming soon)')),
    );
  }
}
