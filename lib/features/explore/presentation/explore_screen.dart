import 'package:flutter/material.dart';
import 'package:pawpal/core/theme/app_theme.dart';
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

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Text('Service', style: text.headlineLarge),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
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
      ),
    );
  }
}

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
    final style = Theme.of(context).textTheme.labelLarge;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        labelStyle: style?.copyWith(
          color: selected ? Colors.white : AppColors.onSurface,
        ),
        selected: selected,
        showCheckmark: false,
        backgroundColor: AppColors.surfaceCard,
        selectedColor: AppColors.primary,
        onSelected: (_) => onTap(),
      ),
    );
  }
}