import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/core/theme/app_theme.dart';

/// Offline / read-only indicator (FR-DASH-05). Shown at the top of the shell
/// when connectivity is unavailable; create/edit/delete stay blocked by the
/// repositories, not just the UI (FR-OFF-02).
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(isOfflineProvider);
    if (!offline) return const SizedBox.shrink();

    final theme = Theme.of(context);
    // SafeArea so the banner clears the status bar — the shell Scaffold has
    // no AppBar to consume the top inset.
    return SafeArea(
      bottom: false,
      child: Container(
        width: double.infinity,
        color: context.appColors.tertiary,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(Icons.cloud_off_outlined,
                size: 18, color: Theme.of(context).colorScheme.onSurface),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Offline — showing saved data. Editing needs internet.',
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
