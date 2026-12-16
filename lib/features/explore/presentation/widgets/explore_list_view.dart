import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/features/explore/data/explore_repository.dart';
import 'package:pawpal/features/explore/domain/service_category.dart';
import 'package:pawpal/features/explore/presentation/widgets/service_card.dart';

/// Text-based directory list (FR-EXP-11/12) driven by [servicesListProvider],
/// filtered by the selected category chip (FR-EXP-07). Pull to refresh.
///
/// Later steps add: pagination (FR-EXP-15), sorting (FR-EXP-08/09/16) and
/// contact actions (FR-EXP-13/14).
class ExploreListView extends ConsumerWidget {
  const ExploreListView({super.key, this.category});

  /// null = All categories.
  final ServiceCategory? category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servicesAsync = ref.watch(servicesListProvider);

    return RefreshIndicator(
      onRefresh: () => ref.refresh(servicesListProvider.future),
      child: servicesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _Message(
          text: "Couldn't load services.",
          onRetry: () => ref.invalidate(servicesListProvider),
        ),
        data: (services) {
          final filtered = category == null
              ? services
              : services
              .where((s) => s.categoryName == category!.dbName)
              .toList();

          if (filtered.isEmpty) {
            return _Message(
              text: category == null
                  ? 'No services listed yet.'
                  : 'No services in this category yet.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.only(top: 8, bottom: 24),
            itemCount: filtered.length,
            separatorBuilder: (context, index) => const SizedBox(height: 16),
            itemBuilder: (context, index) =>
                ServiceCard(service: filtered[index]),
          );
        },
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
