import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/offline/offline_providers.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/widgets/empty_state.dart';
import 'package:pawpal/features/explore/data/explore_repository.dart';
import 'package:pawpal/features/explore/domain/service_category.dart';
import 'package:pawpal/features/explore/presentation/widgets/service_card.dart';
import 'package:pawpal/features/explore/view_model/explore_list_controller.dart';
import 'package:pawpal/features/explore/view_model/explore_location_controller.dart';

/// Text-based directory list (FR-EXP-11/12) driven by [servicesListProvider].
///
/// Filtered by the category chip, the chosen location and the name search
/// (FR-EXP-07), ordered by the sort menu (FR-EXP-08/09/16; no radius filter,
/// FR-EXP-10). Pull to refresh.
///
/// Shows the first [exploreListPageSize] entries, then loads more as the
/// user scrolls (FR-EXP-15). The directory is fetched once, so paging is
/// done on the already-arranged list.
///
/// A later step adds contact actions (FR-EXP-13/14).
class ExploreListView extends ConsumerStatefulWidget {
  const ExploreListView({super.key, this.category});

  /// null = All categories.
  final ServiceCategory? category;

  @override
  ConsumerState<ExploreListView> createState() => _ExploreListViewState();
}

class _ExploreListViewState extends ConsumerState<ExploreListView> {
  int _visible = exploreListPageSize;
  bool _loadScheduled = false;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _query = value;
    _resetPaging();
  }

  @override
  void didUpdateWidget(ExploreListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A different category starts again from the first page.
    if (oldWidget.category != widget.category) _visible = exploreListPageSize;
  }

  void _resetPaging() => setState(() => _visible = exploreListPageSize);

  /// Called when the end-of-list marker is built, i.e. the user has
  /// scrolled near the end. Reveals the next page after this frame.
  void _loadMore(int total) {
    if (_loadScheduled) return;
    _loadScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadScheduled = false;
      if (!mounted) return;
      setState(() => _visible = math.min(_visible + exploreListPageSize, total));
    });
  }

  @override
  Widget build(BuildContext context) {
    // A new location or sort order also starts again from the first page.
    ref.listen(exploreLocationProvider, (previous, next) => _resetPaging());
    ref.listen(exploreSortProvider, (previous, next) => _resetPaging());

    final category = widget.category;
    final servicesAsync = ref.watch(servicesListProvider);
    final offline = ref.watch(isOfflineProvider);
    final location = ref.watch(exploreLocationProvider);
    final hasBasis = locationBasis(location) != null;
    final sort = effectiveSort(ref.watch(exploreSortProvider),
        hasBasis: hasBasis);
    final townName = location is LocationTown ? location.town.town : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: _SearchField(
            controller: _searchController,
            onChanged: _onQueryChanged,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Pet-friendly places',
                  style: Theme.of(context).textTheme.headlineSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              _SortMenu(
                current: sort,
                nearestEnabled: hasBasis,
                onSelected: ref.read(exploreSortProvider.notifier).choose,
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () {
              _resetPaging();
              return ref.refresh(servicesListProvider.future);
            },
            child: servicesAsync.when(
              loading: () => offline
                  ? _Message(
                      text: 'Service listings need internet — pet directory '
                          'listings are not cached offline. Your saved pets '
                          'and care schedules are still available offline.',
                      onRetry: () => ref.invalidate(servicesListProvider),
                    )
                  : const Center(child: CircularProgressIndicator()),
              error: (error, stack) => _Message(
                text: offline
                    ? 'Service listings need internet. Your saved pets and '
                        'care schedules are still available offline.'
                    : "Couldn't load services.",
                onRetry: () => ref.invalidate(servicesListProvider),
              ),
              data: (services) {
                final listed = arrangeServices(
                  services,
                  category: category,
                  location: location,
                  sort: sort,
                  query: _query,
                );

                if (listed.isEmpty) {
                  final where = townName == null ? '' : ' in $townName';
                  return ListView(
                    children: [
                      const SizedBox(height: 48),
                      EmptyState(
                        icon: Icons.storefront_outlined,
                        title: 'No services found',
                        message: category == null
                            ? 'No services listed$where yet.'
                            : 'No services in this category$where yet.',
                      ),
                    ],
                  );
                }

                final shown = math.min(_visible, listed.length);
                final hasMore = shown < listed.length;

                return ListView.separated(
                  padding: const EdgeInsets.only(top: 8, bottom: 24),
                  itemCount: shown + (hasMore ? 1 : 0),
                  separatorBuilder: (context, index) =>
                  const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    if (index >= shown) {
                      // End-of-page marker: reveal the next page.
                      _loadMore(listed.length);
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      );
                    }
                    return ServiceCard(
                      service: listed[index].service,
                      distanceKm: listed[index].distanceKm,
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Name search (FR-EXP-07): filters the directory client-side as the user
/// types. Styled like the sort pill — rounded, surfacePeach — with a clear
/// button once a query is entered.
class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search by name',
        prefixIcon: Icon(Icons.search,
            size: 20, color: context.appColors.secondary),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.clear, size: 20),
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
              ),
        filled: true,
        fillColor: context.appColors.surfacePeach,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9999),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

/// "Sort: …" pill with the three orders (FR-EXP-08). "Nearest" needs a
/// location basis, so it is disabled until one is chosen.
class _SortMenu extends StatelessWidget {
  const _SortMenu({
    required this.current,
    required this.nearestEnabled,
    required this.onSelected,
  });

  final ExploreSort current;
  final bool nearestEnabled;
  final ValueChanged<ExploreSort> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<ExploreSort>(
      tooltip: 'Sort',
      initialValue: current,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final option in ExploreSort.values)
          PopupMenuItem(
            value: option,
            enabled: option != ExploreSort.nearest || nearestEnabled,
            child: Text(
              option == ExploreSort.nearest && !nearestEnabled
                  ? 'Nearest — choose a location first'
                  : option.label,
            ),
          ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Center(
          widthFactor: 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: context.appColors.surfacePeach,
              borderRadius: BorderRadius.circular(9999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.sort, size: 18, color: context.appColors.secondary),
                const SizedBox(width: 6),
                Text(
                  'Sort: ${current.label}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: context.appColors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Empty / error notice. A ListView so pull-to-refresh still works.
class _Message extends StatelessWidget {
  const _Message({required this.text, this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 96),
        Text(
          text,
          style: Theme.of(context).textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        if (onRetry != null) ...[
          const SizedBox(height: 16),
          Center(
            child: FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ),
        ],
      ],
    );
  }
}
