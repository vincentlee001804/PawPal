import 'package:flutter/material.dart';

/// Breaks out of a horizontally padded parent so a horizontal list can
/// scroll smoothly to the physical screen edges while keeping its first
/// and last items aligned with the parent's inset.
class FullBleed extends StatelessWidget {
  const FullBleed({
    super.key,
    required this.child,
    this.horizontalInset = 20,
  });

  final Widget child;
  final double horizontalInset;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final fullWidth = constraints.maxWidth + horizontalInset * 2;
        return OverflowBox(
          minWidth: fullWidth,
          maxWidth: fullWidth,
          alignment: Alignment.center,
          child: child,
        );
      },
    );
  }
}
