import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/widgets/pill_badge.dart';
import 'package:pawpal/core/widgets/pressable_scale.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/records/presentation/appointment_form_screen.dart';
import 'package:pawpal/features/schedule/data/pets_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/domain/recurrence_scope_planner.dart';
import 'package:pawpal/features/schedule/presentation/add_activity_screen.dart';
import 'package:pawpal/features/schedule/presentation/widgets/appointment_tile.dart';
import 'package:pawpal/features/schedule/presentation/widgets/occurrence_tile.dart';
import 'package:pawpal/features/schedule/presentation/widgets/pet_identity.dart';
import 'package:pawpal/features/schedule/presentation/widgets/scope_dialog.dart';
import 'package:pawpal/features/schedule/view_model/schedule_controller.dart';

/// One entry in the Home vertical timeline (wireframe:
/// home_pet_daily_activities). [isNext] highlights the next upcoming
/// pending task of today in Chocolate Plum ("Up Next"). Pending tasks whose
/// due time has already passed show "Past due" instead.
class TimelineTile extends ConsumerWidget {
  const TimelineTile({
    super.key,
    required this.occurrence,
    required this.activity,
    required this.isNext,
    required this.isLast,
    this.pet,
    this.onTap,
  });

  final CareOccurrence occurrence;
  final CareActivity activity;
  final bool isNext;
  final bool isLast;
  final Pet? pet;
  final VoidCallback? onTap;

  static String _timeLabel(DateTime d) {
    final local = d.toLocal();
    final hour = local.hour == 0
        ? 12
        : local.hour > 12
        ? local.hour - 12
        : local.hour;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '${hour.toString().padLeft(2, '0')}:$minute $period';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final appColors = context.appColors;
    final colorScheme = Theme.of(context).colorScheme;
    final isDone = occurrence.status == OccurrenceStatus.completed;
    final isPastDue = StatusPill.isPastDue(occurrence.status, occurrence.dueAt);
    final typeLabel =
        activity.type == CareActivityType.medication &&
            activity.medicationName?.isNotEmpty == true
        ? 'Med: ${activity.medicationName}'
        : ActivityTypeStyle.label(
            activity.type,
            customType: activity.customType,
          );

    final pets = ref.watch(petsProvider).value ?? const [];
    final petName = pets
        .where((p) => p.id == occurrence.petId)
        .map((p) => p.name)
        .firstOrNull;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 54,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                _timeLabel(occurrence.dueAt),
                textAlign: TextAlign.right,
                style: text.labelSmall?.copyWith(
                  color: isNext
                      ? appColors.secondary
                      : isPastDue
                      ? appColors.warningStrong
                      : appColors.outline,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          _TimelineRail(
            node: _Node(
              status: occurrence.status,
              isNext: isNext,
              isPastDue: isPastDue,
            ),
            connectorColor: isLast
                ? null
                : isDone
                ? appColors.success
                : appColors.tertiary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: PressableScale(
                child: Material(
                  color: isNext
                      ? colorScheme.inverseSurface
                      : appColors.surfaceCard,
                  borderRadius: BorderRadius.circular(AppRadii.panel),
                  child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(AppRadii.panel),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.panel),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadii.panel),
                          boxShadow: isNext
                              ? appColors.shadowCard
                              : appColors.shadowCompact,
                          border: isNext
                              ? null
                              : Border.all(
                                  color: isPastDue
                                      ? appColors.warning.withValues(alpha: 0.6)
                                      : isDone
                                      ? appColors.success.withValues(alpha: 0.3)
                                      : Colors.transparent,
                                ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    CircleAvatar(
                                      radius: 15,
                                      backgroundColor: isNext
                                          ? colorScheme.onInverseSurface
                                              .withValues(alpha: 0.16)
                                          : isPastDue
                                          ? appColors.warningContainer
                                          : appColors.surfacePeach,
                                      child: Icon(
                                        ActivityTypeStyle.icon(activity.type),
                                        size: 15,
                                        color: isNext
                                            ? colorScheme.onInverseSurface
                                            : isPastDue
                                            ? appColors.warningStrong
                                            : appColors.secondary,
                                      ),
                                    ),
                                    if (pet != null)
                                      Positioned(
                                        right: -5,
                                        bottom: -5,
                                        child: PetIdentityBadge(
                                          pet: pet!,
                                          radius: 10,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    activity.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.titleMedium?.copyWith(
                                      color: isNext
                                          ? colorScheme.onInverseSurface
                                          : appColors.onSurface,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                if (isNext)
                                  PillBadge(
                                    label: 'Up Next',
                                    background: colorScheme.primaryContainer,
                                    foreground: colorScheme.onPrimaryContainer,
                                    icon: Icons.upcoming_outlined,
                                  )
                                else
                                  StatusPill(
                                    status: occurrence.status,
                                    dueAt: occurrence.dueAt,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              [typeLabel, ?petName].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(
                                color: isNext
                                    ? colorScheme.onInverseSurface
                                        .withValues(alpha: 0.8)
                                    : appColors.outline,
                              ),
                            ),
                            if (activity.notes?.isNotEmpty == true) ...[
                              const SizedBox(height: 4),
                              Text(
                                activity.notes!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall?.copyWith(
                                  color: isNext
                                      ? colorScheme.onInverseSurface
                                          .withValues(alpha: 0.85)
                                      : appColors.onSurface,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Vet appointment entry in the Home timeline (FR-REC-02).
class AppointmentTimelineTile extends StatelessWidget {
  const AppointmentTimelineTile({
    super.key,
    required this.appointment,
    required this.isLast,
    this.pet,
  });

  final Appointment appointment;
  final bool isLast;
  final Pet? pet;

  static String _timeLabel(DateTime d) {
    final hour = d.hour == 0
        ? 12
        : d.hour > 12
        ? d.hour - 12
        : d.hour;
    final minute = d.minute.toString().padLeft(2, '0');
    final period = d.hour >= 12 ? 'PM' : 'AM';
    return '${hour.toString().padLeft(2, '0')}:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final appColors = context.appColors;
    final anchor = appointment.reminderAnchor;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 54,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                _timeLabel(anchor),
                textAlign: TextAlign.right,
                style: text.labelSmall?.copyWith(
                  color: appColors.outline,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          _TimelineRail(
            node: CircleAvatar(
              radius: 11,
              backgroundColor: appColors.secondary,
              child: Icon(
                Icons.medical_services_outlined,
                size: 12,
                color: Colors.white,
              ),
            ),
            connectorColor: isLast ? null : appColors.tertiary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: appColors.surfaceCard,
                borderRadius: BorderRadius.circular(AppRadii.panel),
                child: InkWell(
                  onTap: () => context.push(
                    AppointmentFormScreen.path,
                    extra: appointment,
                  ),
                  borderRadius: BorderRadius.circular(AppRadii.panel),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.panel),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadii.panel),
                        boxShadow: appColors.shadowCompact,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  CircleAvatar(
                                    radius: 15,
                                    backgroundColor: appColors.surfacePeach,
                                    child: Icon(
                                      Icons.medical_services_outlined,
                                      size: 15,
                                      color: appColors.secondary,
                                    ),
                                  ),
                                  if (pet != null)
                                    Positioned(
                                      right: -5,
                                      bottom: -5,
                                      child: PetIdentityBadge(
                                        pet: pet!,
                                        radius: 10,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  appointment.clinicName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.titleMedium,
                                ),
                              ),
                              const SizedBox(width: 8),
                              AppointmentStatusPill(status: appointment.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            appointment.purpose?.isNotEmpty == true
                                ? 'Vet appointment · ${appointment.purpose}'
                                : 'Vet appointment',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall?.copyWith(
                              color: appColors.outline,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Timeline node + vertical connector that extends 12dp past the tile's
/// bottom padding into the next tile's top dot offset so consecutive dots
/// connect seamlessly. The connector is omitted for the last item.
class _TimelineRail extends StatelessWidget {
  const _TimelineRail({required this.node, required this.connectorColor});

  final Widget node;
  final Color? connectorColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Column(
              children: [const SizedBox(height: 12), node, const Spacer()],
            ),
          ),
          if (connectorColor != null)
            Positioned(
              key: const Key('timeline-connector'),
              top: 34, // 12 top offset + 22 node height
              bottom: -12, // bridges the next tile's 12 top offset
              left: 10,
              width: 2,
              child: ColoredBox(color: connectorColor!),
            ),
        ],
      ),
    );
  }
}

class _Node extends StatelessWidget {
  const _Node({
    required this.status,
    required this.isNext,
    required this.isPastDue,
  });

  final OccurrenceStatus status;
  final bool isNext;
  final bool isPastDue;

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    if (status == OccurrenceStatus.completed) {
      return CircleAvatar(
        radius: 11,
        backgroundColor: appColors.successStrong,
        child: Icon(Icons.check, size: 14, color: Colors.white),
      );
    }
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isNext
            ? appColors.tertiary
            : isPastDue
            ? appColors.warningContainer
            : appColors.surfacePeach,
        border: Border.all(
          color: isNext
              ? appColors.primary
              : isPastDue
              ? appColors.warning
              : appColors.tertiary,
          width: 1.5,
        ),
      ),
      child: CircleAvatar(
        radius: 4,
        backgroundColor: isNext
            ? appColors.primaryStrong
            : isPastDue
            ? appColors.warningStrong
            : appColors.outline,
      ),
    );
  }
}

/// Quick-action sheet for a Home timeline entry (FR-DASH-01). Reuses the
/// same [ScheduleController] mutations as the Scheduler tab.
Future<void> showHomeTaskActions(
  BuildContext context,
  WidgetRef ref, {
  required DayEntry entry,
}) async {
  final controller = ref.read(scheduleControllerProvider.notifier);
  final appColors = context.appColors;
  void showResult(String? message) {
    if (message != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  final action = await showModalBottomSheet<String>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                entry.activity.title,
                style: Theme.of(sheetContext).textTheme.headlineSmall,
              ),
            ),
          ),
          for (final (label, value, icon) in [
            ('Mark Completed', 'completed', Icons.check_circle_outline),
            ('Mark Missed', 'missed', Icons.error_outline),
            ('Mark Skipped', 'skipped', Icons.skip_next_outlined),
          ])
            ListTile(
              leading: Icon(icon, color: appColors.secondary),
              title: Text(label),
              onTap: () => Navigator.pop(sheetContext, value),
            ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(
              Icons.edit_outlined,
              color: appColors.secondary,
            ),
            title: const Text('Edit activity'),
            onTap: () => Navigator.pop(sheetContext, 'edit'),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (action == null || !context.mounted) return;

  switch (action) {
    case 'completed':
      showResult(
        await controller.markStatus(
          occurrence: entry.occurrence,
          status: OccurrenceStatus.completed,
        ),
      );
    case 'missed':
      showResult(
        await controller.markStatus(
          occurrence: entry.occurrence,
          status: OccurrenceStatus.missed,
        ),
      );
    case 'skipped':
      showResult(
        await controller.markStatus(
          occurrence: entry.occurrence,
          status: OccurrenceStatus.skipped,
        ),
      );
    case 'edit':
      if (context.mounted) {
        await context.push<void>(
          AddActivityScreen.path,
          extra: EditActivityArgs(
            activity: entry.activity,
            pivotDueAt: entry.occurrence.dueAt,
          ),
        );
      }
  }
}

/// Deletes an activity after the shared recurrence-scope confirmation.
Future<void> confirmDeleteHomeActivity(
  BuildContext context,
  WidgetRef ref, {
  required DayEntry entry,
}) async {
  final controller = ref.read(scheduleControllerProvider.notifier);
  final appColors = context.appColors;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('Delete "${entry.activity.title}"?'),
      content: const Text(
        'This cannot be undone. For recurring activities you can choose '
        'which occurrences to remove.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: FilledButton.styleFrom(backgroundColor: appColors.errorStrong),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  var scope = EditScope.allOccurrences;
  if (entry.activity.recurrence != Recurrence.none) {
    final chosen = await showScopeDialog(context, action: 'Delete');
    if (chosen == null || !context.mounted) return;
    scope = chosen;
  }
  final error = await controller.delete(
    activity: entry.activity,
    scope: scope,
    pivotDueAt: entry.occurrence.dueAt,
  );
  if (error != null && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }
}
