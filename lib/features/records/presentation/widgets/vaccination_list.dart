import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/widgets/empty_state.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/records/presentation/vaccination_form_screen.dart';
import 'package:pawpal/features/records/view_model/records_controller.dart';

/// Vaccination record cards + pagination (FR-REC-07..10). When [petId] is
/// provided, the list is scoped to that pet and hides any pet filter bar.
/// Rendered as a plain [Column] so it can embed inside a parent scroll view
/// (e.g. the Pet Details page) without nested scrollables.
class VaccinationCards extends ConsumerWidget {
  const VaccinationCards({super.key, this.petId});

  final String? petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(recordsControllerProvider);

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
        onAction: () => ref.read(recordsControllerProvider.notifier).refresh(),
      ),
      data: (records) {
        final filtered = petId == null
            ? records.vaccinations
            : records.vaccinations.where((v) => v.petId == petId).toList();
        if (filtered.isEmpty) {
          return EmptyState(
            icon: Icons.vaccines_outlined,
            title: 'No vaccinations yet.',
            message:
                'Tap below to log a vaccination and set a booster reminder.',
            actionLabel: 'Add Vaccination',
            onAction: () =>
                context.push(VaccinationFormScreen.path, extra: petId),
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
                    onTap: () =>
                        context.push(VaccinationFormScreen.path, extra: v),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: TextButton.icon(
                  onPressed: () => ref
                      .read(recordsControllerProvider.notifier)
                      .loadMoreVaccinations(),
                  icon: const Icon(Icons.expand_more, size: 18),
                  label: const Text('Load older records'),
                ),
              ),
            ),
          ],
        );
      },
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
