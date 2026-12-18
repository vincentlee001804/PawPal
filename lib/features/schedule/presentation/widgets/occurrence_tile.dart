import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/schedule/data/pets_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';

/// Type icon + display label (FR-SCH-01/02).
class ActivityTypeStyle {
  const ActivityTypeStyle._();

  static IconData icon(CareActivityType type) => switch (type) {
        CareActivityType.feeding => Icons.set_meal,
        CareActivityType.groomingBathing => Icons.shower,
        CareActivityType.medication => Icons.medication,
        CareActivityType.exerciseWalking => Icons.directions_walk,
        CareActivityType.generalCare => Icons.spa,
        CareActivityType.custom => Icons.edit_note,
      };

  static String label(CareActivityType type, {String? customType}) =>
      type == CareActivityType.custom
          ? (customType?.isNotEmpty == true ? customType! : 'Custom')
          : switch (type) {
              CareActivityType.feeding => 'Feeding',
              CareActivityType.groomingBathing => 'Grooming / Bath',
              CareActivityType.medication => 'Medication',
              CareActivityType.exerciseWalking => 'Walk / Exercise',
              CareActivityType.generalCare => 'General Care',
              CareActivityType.custom => 'Custom',
            };
}

/// Status pill semantics per docs/STYLE.md §5 (status cues not colour alone —
/// FR-SCH-06 labels are always shown).
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status});

  final OccurrenceStatus status;

  static String label(OccurrenceStatus status) => switch (status) {
        OccurrenceStatus.pending => 'Upcoming',
        OccurrenceStatus.completed => 'Done',
        OccurrenceStatus.missed => 'Missed',
        OccurrenceStatus.skipped => 'Skipped',
      };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      OccurrenceStatus.pending => (AppColors.tertiary, AppColors.secondary),
      OccurrenceStatus.completed => (const Color(0xFFE3EFE3), AppColors.success),
      OccurrenceStatus.missed => (AppColors.errorContainer, AppColors.error),
      OccurrenceStatus.skipped => (const Color(0xFFFBF0DC), AppColors.warning),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Text(
        label(status),
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: fg, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// One due instance in the day list: time, title, type, pet, status.
/// The pet name is always shown so entries stay distinguishable when
/// the "All Pets" filter lists the same activity for several pets
/// (wireframe: pet identity inside each schedule pill).
class OccurrenceTile extends ConsumerWidget {
  const OccurrenceTile({
    super.key,
    required this.occurrence,
    required this.activity,
    required this.onTap,
  });

  final CareOccurrence occurrence;
  final CareActivity activity;
  final VoidCallback onTap;

  static String _timeLabel(DateTime d) {
    // Occurrence times are parsed from UTC ISO strings; .hour/.minute
    // would read UTC components on non-UTC devices (a real-device bug:
    // 08:05 local rendered as 00:05). Always format the local instant.
    final local = d.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final typeLabel = activity.type == CareActivityType.medication &&
            activity.medicationName?.isNotEmpty == true
        ? 'Med: ${activity.medicationName}'
        : ActivityTypeStyle.label(activity.type,
            customType: activity.customType);

    final pets = ref.watch(petsProvider).value ?? const [];
    String? petName;
    for (final pet in pets) {
      if (pet.id == occurrence.petId) {
        petName = pet.name;
        break;
      }
    }

    final subtitle = <String>[
      _timeLabel(occurrence.dueAt),
      typeLabel,
      if (petName != null) petName,
    ].join(' · ');

    return Card(
      // Horizontal insets come from the screen (PawPalScaffold 20) — a
      // second margin here left the card floating narrower than the
      // headers it sits under (owner-flagged).
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: AppColors.surfacePeach,
          child: Icon(ActivityTypeStyle.icon(activity.type),
              color: AppColors.secondary, size: 20),
        ),
        title: Text(activity.title,
            style: theme.textTheme.titleSmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis),
        subtitle: Text(subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall),
        trailing: StatusPill(status: occurrence.status),
      ),
    );
  }
}
