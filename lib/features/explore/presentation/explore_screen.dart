import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/widgets/pawpal_scaffold.dart';
import 'package:pawpal/features/explore/domain/service_category.dart';
import 'package:pawpal/features/explore/presentation/widgets/explore_list_view.dart';
import 'package:pawpal/features/explore/presentation/widgets/explore_map_view.dart';
import 'package:pawpal/features/explore/presentation/widgets/location_picker.dart';
import 'package:pawpal/features/explore/view_model/explore_location_controller.dart';

/// FR-EXP-02: the two ways to browse services.
enum _ViewMode { list, map }

/// Service tab (Explore: nearby pet services).
/// Note (AGENTS.md #10/#11): listings are text-based — no ratings,
/// no verified badges, no cover photos.
///
/// Step 1 (FR-EXP-01): the five category chips.
/// Step 2 (FR-EXP-02): List / Map toggle.
/// Step 3 (FR-EXP-11/12/07): text-based list, filtered by the chips.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  static const path = '/explore';

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  ServiceCategory? _selected; // null = All
  _ViewMode _mode = _ViewMode.list;

  @override
  Widget build(BuildContext context) {
    return PawPalScaffold(
      title: 'Services',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // STYLE.md §6: location pill top-left, List/Map toggle top-right.
          Row(
            children: [
              const LocationPill(),
              const SizedBox(width: 8),
              const Spacer(),
              SegmentedButton<_ViewMode>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  backgroundColor: context.appColors.surfacePeach,
                  foregroundColor: context.appColors.onSurface,
                  selectedBackgroundColor: context.appColors.primaryStrong,
                  selectedForegroundColor:
                      Theme.of(context).colorScheme.onPrimary,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                ),
                segments: const [
                  ButtonSegment(value: _ViewMode.list, label: Text('List')),
                  ButtonSegment(value: _ViewMode.map, label: Text('Map')),
                ],
                selected: {_mode},
                onSelectionChanged: (selection) =>
                    setState(() => _mode = selection.first),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              // Side margins come from PawPalScaffold.contentPadding.
              padding: EdgeInsets.zero,
              children: [
                _CategoryChip(
                  label: 'All',
                  selected: _selected == null,
                  onTap: () => setState(() => _selected = null),
                ),
                for (final category in ServiceCategory.values)
                  _CategoryChip(
                    label: category.label,
                    selected: _selected == category,
                    onTap: () => setState(() => _selected = category),
                  ),
              ],
            ),
          ),
          Expanded(
            child: switch (_mode) {
            // Both views are constructed only when selected, so map tiles
            // never load early (NFR-PERF-05).
              _ViewMode.list => ExploreListView(category: _selected),
              _ViewMode.map => ExploreMapView(
                // Rebuild (and thus re-centre) on location, category or
                // revision changes; the revision makes re-tapping "Near
                // me" snap back even when the coordinates barely moved.
                key: ValueKey(
                    '${ref.watch(exploreLocationProvider)}|${_selected?.name}|${ref.watch(exploreLocationRevisionProvider)}'),
                categoryFilter: switch (_selected) {
                  ServiceCategory.veterinary => 'Veterinary Clinics',
                  ServiceCategory.petShop => 'Pet Shops',
                  ServiceCategory.grooming => 'Grooming Centres',
                  ServiceCategory.boarding => 'Boarding & Pet Hotels',
                  ServiceCategory.park =>
                    'Pet Parks & Pet-Friendly Facilities',
                  null => null,
                },
              ),
            },
          ),
        ],
      ),
    );
  }
}

/// Filter chip that inherits everything (pill shape, 1.5px tertiary border,
/// 12px label, selected fill) from [chipTheme] in app_theme.dart —
/// STYLE.md §5 filter-chip spec.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
