import 'package:flutter/material.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/auth/view_model/auth_controller.dart';

/// Inline error notice above auth CTAs so failures are visible without
/// relying solely on a transient SnackBar (Nielsen #9, FR-AUTH-01..03).
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: context.appColors.errorContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.appColors.errorStrong.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline,
              size: 18, color: context.appColors.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              friendlyAuthError(error),
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: context.appColors.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}
