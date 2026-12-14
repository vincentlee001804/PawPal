import 'package:flutter/material.dart';
import 'package:pawpal/core/widgets/pawpal_scaffold.dart';

/// Placeholder for the Home tab (daily activities dashboard).
/// Owner: whoever takes FR-DASH / home flow — see docs/GitHub_Team_Workflow.md.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const path = '/home';

  @override
  Widget build(BuildContext context) {
    return const PawPalScaffold(
      title: 'Home',
      body: Center(child: Text('Home — daily activities (coming soon)')),
    );
  }
}
