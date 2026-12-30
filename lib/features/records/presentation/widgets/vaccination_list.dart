import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/widgets/empty_state.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/records/data/records_repository.dart';
import 'package:pawpal/features/records/presentation/vaccination_form_screen.dart';
import 'package:pawpal/features/records/view_model/records_controller.dart';

/// Vaccination record cards + pagination (FR-REC-07..10). When [petId] is
/// provided, the list is scoped to that pet and hides any pet filter bar.
/// Rendered as a plain [Column] so it can embed inside a parent scroll view
/// (e.g. the Pet Details page) without nested scrollables.
class VaccinationCards extends ConsumerStatefulWidget {
  const VaccinationCards({super.key, this.petId});

  final String? petId;

  @override
  ConsumerState<VaccinationCards> createState() => _VaccinationCardsState();
}

class _VaccinationCardsState extends ConsumerState<VaccinationCards> {
  late int _limit = RecordsRepository.pageSize;
  List<VaccinationRecord>? _lastPetItems;

  @override
  void didUpdateWidget(covariant VaccinationCards oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.petId != widget.petId) {
      _limit = RecordsRepository.pageSize;
      _lastPetItems = null;
    }
  }

  Future<void> _openForm(Object? extra) async {
    await context.push(VaccinationFormScreen.path, extra: extra);
    final petId = widget.petId;
    if (petId != null && mounted) {
      ref.invalidate(petVaccinationsProvider((petId, _limit)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final petId = widget.petId;
    if (petId != null) {
      final key = (petId, _limit);
      final asyncItems = ref.watch(petVaccinationsProvider(key));
      final items = asyncItems.value ?? _lastPetItems;
      if (items != null) _lastPetItems = items;

      if (items == null) {
        if (asyncItems.hasError) {
          return EmptyState(
            icon: Icons.cloud_off_outlined,
            title: 'Could not load records',
            message: '${asyncItems.error}',
            actionLabel: 'Retry',
            actionIcon: Icons.refresh,
            onAction: () => ref.invalidate(petVaccinationsProvider(key)),
          );
        }
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(child: CircularProgressIndicator()),
        );
      }

      return _renderList(
        context,
        items,
        onLoadMore: items.length >= _limit
            ? () => setState(() => _limit += RecordsRepository.pageSize)
            : null,
      );
    }

    final state = ref.watch(recordsControllerProvider);
    if (!state.hasValue) {
      return state.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_outlined,
          title: 'Could not load records',
          message: '$e',
          actionLabel: 'Retry',
          actionIcon: Icons.refresh,
          onAction: () =>
              ref.read(recordsControllerProvider.notifier).refresh(),
        ),
        data: (_) => const SizedBox.shrink(),
      );
    }

    final records = state.value!;
    return _renderList(
      context,
      records.vaccinations,
      onLoadMore: records.vaccinations.length >= RecordsRepository.pageSize
          ? () => ref
              .read(recordsControllerProvider.notifier)
              .loadMoreVaccinations()
          : null,
    );
  }

  Widget _renderList(
    BuildContext context,
    List<VaccinationRecord> filtered, {
    VoidCallback? onLoadMore,
  }) {
    final theme = Theme.of(context);
    if (filtered.isEmpty) {
      return EmptyState(
        icon: Icons.vaccines_outlined,
        title: 'No vaccinations yet.',
        message: 'Tap below to log a vaccination and set a booster reminder.',
        actionLabel: 'Add Vaccination',
        onAction: () => _openForm(widget.petId),
      );
    }
    return Column(
      children: [
        for (final v in filtered)
          Container(
            margin: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.panel),
              boxShadow: context.appColors.shadowCompact,
            ),
            child: Material(
              color: context.appColors.surfaceCard,
              borderRadius: BorderRadius.circular(AppRadii.panel),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.panel),
                ),
                leading: CircleAvatar(
                  radius: 20,
                  backgroundColor: context.appColors.surfacePeach,
                  child: Icon(
                    Icons.vaccines,
                    color: context.appColors.secondary,
                    size: 20,
                  ),
                ),
                title: Text(
                  v.vaccineName,
                  style: theme.textTheme.titleMedium,
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Given ${_dateLabel(v.vaccinationDate)}'
                    '${v.nextVaccinationDate != null ? '\nNext: ${_dateLabel(v.nextVaccinationDate!)}' : ''}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: context.appColors.outline,
                    ),
                  ),
                ),
                isThreeLine: v.nextVaccinationDate != null,
                trailing: v.reminderEnabled && v.nextVaccinationDate != null
                    ? Icon(
                        Icons.notifications_active_outlined,
                        size: 20,
                        color: context.appColors.primaryStrong,
                      )
                    : null,
                onTap: () => _openForm(v),
              ),
            ),
          ),
        if (onLoadMore != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: TextButton.icon(
                onPressed: onLoadMore,
                icon: const Icon(Icons.expand_more, size: 18),
                label: const Text('Load older records'),
              ),
            ),
          ),
      ],
    );
  }

  static String _dateLabel(DateTime d) => '${d.day}/${d.month}/${d.year}';
}

/// Standalone scrollable list wrapper used by [RecordsScreen].
class VaccinationList extends ConsumerWidget {
  const VaccinationList({
    super.key,
    this.petId,
    this.padding = const EdgeInsets.only(top: 8, bottom: 32),
  });

  final String? petId;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () => ref.read(recordsControllerProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: padding,
        children: [VaccinationCards(petId: petId)],
      ),
    );
  }
}
