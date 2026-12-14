import 'package:flutter/material.dart';
import 'package:pawpal/core/widgets/pawpal_scaffold.dart';
import 'package:pawpal/features/explore/domain/service_category.dart';

/// Service tab (Explore: nearby pet services).
/// Note (AGENTS.md #10/#11): listings are text-based — no ratings,
/// no verified badges, no cover photos.
///
/// Step 1 (FR-EXP-01): the five category chips only. Listings come later.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  static const path = '/explore';

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  ServiceCategory? _selected; // null = All

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return PawPalScaffold(
      title: 'Service',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
            child: Center(
              child: Text(
                'Showing: ${_selected?.label ?? 'All'}',
                style: text.bodyMedium,
              ),
            ),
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
