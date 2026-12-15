import 'package:flutter/material.dart';

/// Shared shell for the four root tabs (Home / Scheduler / Services /
/// Profile): themed AppBar plus one consistent content inset, so every tab
/// inherits the same header-to-content spacing instead of hand-rolling its
/// own (STYLE.md §3).
///
/// Sub-screens reached by navigation (forms, records, history) keep
/// building their own AppBar with a back arrow.
class PawPalScaffold extends StatelessWidget {
  const PawPalScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.floatingActionButton,
  });

  /// Side margins match the app's card margins (20); 8px separates the
  /// app bar from the first content block (STYLE.md §3: 8–16px within a
  /// group). The Material 3 AppBar already leaves breathing room below the
  /// title, so keep this at the low end. Scroll views inside [body] should
  /// not repeat these insets.
  static const contentPadding = EdgeInsets.fromLTRB(20, 8, 20, 0);

  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: Padding(padding: contentPadding, child: body),
      floatingActionButton: floatingActionButton,
    );
  }
}
