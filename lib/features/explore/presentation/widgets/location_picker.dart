import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/explore/data/explore_repository.dart';
import 'package:pawpal/features/explore/view_model/explore_location_controller.dart';

/// Location pill for the Explore header (STYLE.md §6: top-left beside the
/// List/Map toggle). Shows the active location basis; tapping opens the
/// picker — one-shot GPS (FR-EXP-04) with the predefined Sarawak town
/// list as the manual fallback (FR-EXP-05/06).
class LocationPill extends ConsumerWidget {
  const LocationPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = ref.watch(exploreLocationProvider);
    final label = switch (location) {
      LocationUnset() => 'Choose location',
      LocationGps() => 'Near me',
      LocationTown(:final town) => town.town,
    };

    return Material(
      color: context.appColors.surfacePeach,
      borderRadius: BorderRadius.circular(9999),
      child: InkWell(
        onTap: () => _showPicker(context, ref),
        borderRadius: BorderRadius.circular(9999),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9999),
            border: Border.all(color: context.appColors.tertiary, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                location is LocationGps ? Icons.my_location : Icons.place,
                size: 18,
                color: context.appColors.secondary,
              ),
              const SizedBox(width: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 130),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: context.appColors.onSurface,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showPicker(BuildContext context, WidgetRef ref) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: context.appColors.surfacePeach,
                child: Icon(Icons.my_location, color: context.appColors.primary),
              ),
              title: const Text('Use my current location'),
              subtitle: const Text('Used just this once — PawPal never '
                  'tracks your location.'),
              onTap: () => Navigator.pop(context, '__gps__'),
            ),
            const Divider(height: 1),
            Flexible(
              child: Consumer(
                builder: (context, ref, _) {
                  final townsAsync = ref.watch(townsListProvider);
                  return townsAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                    error: (e, _) => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Could not load towns.'),
                    ),
                    data: (towns) => ListView(
                      shrinkWrap: true,
                      children: [
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                          child: Text('Or choose a Sarawak town:'),
                        ),
                        for (final town in _alphabetical(towns))
                          ListTile(
                            dense: true,
                            title: Text(town.town),
                            onTap: () => Navigator.pop(context, town.town),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (choice == null || !context.mounted) return;
    final controller = ref.read(exploreLocationProvider.notifier);
    if (choice == '__gps__') {
      final error = await controller.useGps();
      if (error != null && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error)));
      }
    } else {
      final towns = ref.read(townsListProvider).value ?? const [];
      final town = towns.where((t) => t.town == choice);
      if (town.isNotEmpty) controller.selectTown(town.first);
    }
  }
}

/// Towns A–Z regardless of the order the backend returns them in.
List<ServiceTown> _alphabetical(List<ServiceTown> towns) => [...towns]
  ..sort((a, b) => a.town.toLowerCase().compareTo(b.town.toLowerCase()));
