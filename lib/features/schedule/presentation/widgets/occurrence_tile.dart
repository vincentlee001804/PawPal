import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/widgets/pill_badge.dart';
import 'package:pawpal/core/widgets/pressable_scale.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/schedule/data/pets_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/presentation/widgets/pet_identity.dart';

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
  const StatusPill({super.key, required this.status, this.dueAt});

  final OccurrenceStatus status;

  /// Due time of the occurrence; when [status] is pending and this is in
  /// the past, the pill reads "Past due" instead of "Upcoming".
  final DateTime? dueAt;

  static String label(OccurrenceStatus status) => switch (status) {
    OccurrenceStatus.pending => 'Upcoming',
    OccurrenceStatus.completed => 'Done',
    OccurrenceStatus.missed => 'Missed',
    OccurrenceStatus.skipped => 'Skipped',
  };

  static bool isPastDue(OccurrenceStatus status, DateTime? dueAt) =>
      status == OccurrenceStatus.pending &&
      dueAt != null &&
      dueAt.isBefore(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final pastDue = isPastDue(status, dueAt);
    final (bg, fg, icon) = switch (status) {
      OccurrenceStatus.pending =>
        pastDue
            ? (
                context.appColors.warningContainer,
                context.appColors.warningStrong,
                Icons.history_toggle_off,
              )
            : (context.appColors.tertiary, context.appColors.secondary, Icons.schedule),
      OccurrenceStatus.completed => (
        context.appColors.successContainer,
        context.appColors.successStrong,
        Icons.check_circle_outline,
      ),
      OccurrenceStatus.missed => (
        context.appColors.errorContainer,
        context.appColors.errorStrong,
        Icons.error_outline,
      ),
      OccurrenceStatus.skipped => (
        context.appColors.warningContainer,
        context.appColors.warningStrong,
        Icons.skip_next_outlined,
      ),
    };
    return PillBadge(
      label: pastDue ? 'Past due' : label(status),
      background: bg,
      foreground: fg,
      icon: icon,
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
    this.pet,
  });

  final CareOccurrence occurrence;
  final CareActivity activity;
  final VoidCallback onTap;

  /// When shown under "All Pets", renders an overlapping pet avatar badge
  /// on the activity icon.
  final Pet? pet;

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
    final typeLabel =
        activity.type == CareActivityType.medication &&
            activity.medicationName?.isNotEmpty == true
        ? 'Med: ${activity.medicationName}'
        : ActivityTypeStyle.label(
            activity.type,
            customType: activity.customType,
          );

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
      ?petName,
    ].join(' · ');

    return PressableScale(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: context.appColors.surfaceCard,
          borderRadius: BorderRadius.circular(AppRadii.panel),
          boxShadow: context.appColors.shadowCompact,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.panel),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppRadii.panel),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: context.appColors.surfacePeach,
                          child: Icon(
                            ActivityTypeStyle.icon(activity.type),
                            color: context.appColors.secondary,
                            size: 20,
                          ),
                        ),
                        if (pet != null)
                          Positioned(
                            right: -4,
                            bottom: -4,
                            child: PetIdentityBadge(pet: pet!),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  activity.title,
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                              const SizedBox(width: 8),
                              StatusPill(
                                status: occurrence.status,
                                dueAt: occurrence.dueAt,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: context.appColors.outline,
                            ),
                          ),
                          if (activity.notes?.isNotEmpty == true) ...[
                            const SizedBox(height: 4),
                            Text(
                              activity.notes!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
