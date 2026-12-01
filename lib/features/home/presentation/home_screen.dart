import 'package:flutter/material.dart';

/// Placeholder for the Home tab (daily activities dashboard).
/// Owner: whoever takes FR-DASH / home flow — see docs/GitHub_Team_Workflow.md.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const path = '/home';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: const Center(child: Text('Home — daily activities (coming soon)')),
    );
  }
}
