import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/widgets/pawpal_scaffold.dart';
import 'package:pawpal/core/notifications/notification_service.dart';
import 'package:pawpal/features/records/presentation/appointment_form_screen.dart';
import 'package:pawpal/features/schedule/data/pets_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/domain/recurrence_scope_planner.dart';
import 'package:pawpal/features/schedule/presentation/add_activity_screen.dart';
import 'package:pawpal/features/schedule/presentation/notification_history_screen.dart';
import 'package:pawpal/features/schedule/presentation/widgets/appointment_tile.dart';
import 'package:pawpal/features/schedule/presentation/widgets/month_calendar.dart';
import 'package:pawpal/features/schedule/presentation/widgets/occurrence_tile.dart';
import 'package:pawpal/features/schedule/presentation/widgets/scope_dialog.dart';
import 'package:pawpal/features/schedule/data/reminder_scheduler.dart';
import 'package:pawpal/features/schedule/view_model/schedule_controller.dart';

/// The Scheduler tab (FR-DASH-02): month calendar + selected day's care
/// activities with status tracking (FR-SCH-06/10), with vet appointments
/// (FR-REC-02) surfaced alongside them.
class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  static const path = '/schedule';

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  DateTime _displayMonth = DateTime(DateTime.now().year, DateTime.now().month);
  String? _petFilterId;
  OccurrenceStatus? _statusFilter; // null = all statuses (FR-SCH-11)

  void _showError(String? message) {
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _onTileTap(DayEntry entry) async {
    final controller = ref.read(scheduleControllerProvider.notifier);
    final action = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            for (final (label, value) in [
              ('Mark Completed', 'completed'),
              ('Mark Missed', 'missed'),
              ('Mark Skipped', 'skipped'),
            ])
              ListTile(
                leading: const Icon(Icons.check_circle_outline),
                title: Text(label),
                onTap: () => Navigator.pop(context, value),
              ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit activity'),
              onTap: () => Navigator.pop(context, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.error),
              title: const Text('Delete',
                  style: TextStyle(color: AppColors.error)),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;

    switch (action) {
      case 'completed':
        _showError(await controller.markStatus(
            occurrence: entry.occurrence,
            status: OccurrenceStatus.completed));
      case 'missed':
        _showError(await controller.markStatus(
            occurrence: entry.occurrence, status: OccurrenceStatus.missed));
      case 'skipped':
        _showError(await controller.markStatus(
            occurrence: entry.occurrence, status: OccurrenceStatus.skipped));
      case 'edit':
        if (mounted) {
          await context.push(AddActivityScreen.path,
              extra: EditActivityArgs(activity: entry.activity));
        }
      case 'delete':
        await _confirmDelete(entry);
    }
  }

  Future<void> _confirmDelete(DayEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        title: Text('Delete "${entry.activity.title}"?',
            style: Theme.of(context).textTheme.headlineSmall),
        content: const Text(
            'This cannot be undone. For recurring activities you can choose '
            'which occurrences to remove.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final controller = ref.read(scheduleControllerProvider.notifier);
    final activity = entry.activity;
    EditScope scope = EditScope.allOccurrences;
    if (activity.recurrence != Recurrence.none) {
      final chosen =
          await showScopeDialog(context, action: 'Delete');
      if (chosen == null || !mounted) return;
      scope = chosen;
    }
    _showError(await controller.delete(
      activity: activity,
      scope: scope,
      pivotDueAt: entry.occurrence.dueAt,
    ));
  }

  Future<void> _onAdd() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.spa_outlined),
              title: const Text('Care activity'),
              subtitle: const Text('Feeding, grooming, medication…'),
              onTap: () => Navigator.pop(context, 'activity'),
            ),
            ListTile(
              leading: const Icon(Icons.medical_services_outlined),
              title: const Text('Vet appointment'),
              subtitle: const Text('Clinic visit with date, time and purpose'),
              onTap: () => Navigator.pop(context, 'appointment'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'activity') {
      await context.push(AddActivityScreen.path);
    } else {
      await context.push(AppointmentFormScreen.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final asyncState = ref.watch(scheduleControllerProvider);
    final pets = ref.watch(petsProvider).value ?? const [];

    return PawPalScaffold(
      title: 'Scheduler',
      actions: const [_ReminderToggle(), _HistoryButton()],
      floatingActionButton: FloatingActionButton(
        onPressed: _onAdd,
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(scheduleControllerProvider.notifier).refresh(),
        child: asyncState.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_outlined,
                      size: 48, color: AppColors.outline),
                  const SizedBox(height: 12),
                  Text("Couldn't load your schedule",
                      style: theme.textTheme.headlineSmall,
                      textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text(
                    'Check your connection and try again.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: AppColors.outline),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => ref
                        .read(scheduleControllerProvider.notifier)
                        .refresh(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (state) {
            final marked = {
              for (final o in state.occurrences)
                MonthCalendar.dayKey(o.dueAt.toLocal()),
              for (final a in state.appointments)
                MonthCalendar.dayKey(a.appointmentDate),
            };
            final entries = state.entriesFor(state.selectedDay,
                petId: _petFilterId, status: _statusFilter);
            final appointments = state.appointmentsFor(state.selectedDay,
                petId: _petFilterId);
            final dayItems = <({DateTime at, Widget tile})>[
              for (final entry in entries)
                (
                  at: entry.occurrence.dueAt,
                  tile: OccurrenceTile(
                    occurrence: entry.occurrence,
                    activity: entry.activity,
                    onTap: () => _onTileTap(entry),
                  ),
                ),
              for (final a in appointments)
                (
                  at: a.reminderAnchor,
                  tile: AppointmentTile(
                    appointment: a,
                    onTap: () =>
                        context.push(AppointmentFormScreen.path, extra: a),
                  ),
                ),
            ]..sort((x, y) => x.at.compareTo(y.at));

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (state.fromCache)
                  Padding(
                    // Side/top margins come from PawPalScaffold.contentPadding.
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.tertiary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.cloud_off_outlined,
                              size: 20, color: AppColors.secondary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "Can't reach the server — showing your "
                              'saved data.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.secondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                MonthCalendar(
                  month: _displayMonth,
                  selectedDay: state.selectedDay,
                  markedDayKeys: marked,
                  onSelectDay: (day) {
                    ref
                        .read(scheduleControllerProvider.notifier)
                        .selectDay(day);
                    setState(() =>
                        _displayMonth = DateTime(day.year, day.month));
                  },
                  onChangeMonth: (m) => setState(() => _displayMonth = m),
                ),
                if (pets.isNotEmpty)
                  Padding(
                    // Horizontal insets come from PawPalScaffold.contentPadding.
                    padding: const EdgeInsets.only(top: 8),
                    child: SizedBox(
                      height: 48,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _PetChip(
                            label: 'All Pets',
                            selected: _petFilterId == null,
                            onTap: () => setState(() => _petFilterId = null),
                          ),
                          for (final pet in pets)
                            _PetChip(
                              label: pet.name,
                              selected: _petFilterId == pet.id,
                              onTap: () => setState(
                                  () => _petFilterId = pet.id),
                            ),
                        ],
                      ),
                    ),
                  ),
                // Status filter (FR-SCH-11): All / Upcoming / Done /
                // Missed / Skipped. Appointments have their own status
                // model and are not affected by this filter.
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: SizedBox(
                    height: 48,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _PetChip(
                          label: 'All status',
                          selected: _statusFilter == null,
                          onTap: () => setState(() => _statusFilter = null),
                        ),
                        for (final status in OccurrenceStatus.values)
                          _PetChip(
                            label: StatusPill.label(status),
                            selected: _statusFilter == status,
                            onTap: () =>
                                setState(() => _statusFilter = status),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  // Horizontal insets come from PawPalScaffold.contentPadding.
                  padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
                  child: Text(_dayTitle(state.selectedDay),
                      style: theme.textTheme.headlineSmall),
                ),
                if (dayItems.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      'Nothing scheduled this day.\nTap + to add a care '
                      'activity or vet appointment for your furry friend.',
                      style: theme.textTheme.bodyLarge
                          ?.copyWith(color: AppColors.outline),
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  for (final item in dayItems) item.tile,
                // Room for the FAB over the last entry; 96 was not
                // enough at 1.3x text (agent testers: FAB overlaps the
                // filter chips / final card).
                const SizedBox(height: 128),
              ],
            );
          },
        ),
      ),
    );
  }

  static String _dayTitle(DateTime d) {
    const names = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday',
      'Saturday', 'Sunday',
    ];
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return '${names[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
  }
}

class _ReminderToggle extends ConsumerWidget {
  const _ReminderToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(remindersEnabledProvider).value ?? true;
    return IconButton(
      tooltip: enabled ? 'Reminders on (tap to disable)' : 'Reminders off',
      icon: Icon(enabled
          ? Icons.notifications_active_outlined
          : Icons.notifications_off_outlined),
      onPressed: () async {
        if (!enabled) {
          // Ask BEFORE the resync so the system dialogs appear on tap,
          // not after the network round-trips. The notification grant is
          // checked at display time and the exact-alarm grant at schedule
          // time, so resyncing afterwards picks both up.
          final granted = await NotificationService.requestPermission();
          // Optional (SRS §12): minute-precise delivery instead of the
          // inexact batching window. Declining keeps the fallback.
          await NotificationService.requestExactAlarmsPermission();
          if (!context.mounted) return;
          await ref
              .read(remindersEnabledProvider.notifier)
              .setEnabled(true);
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(granted
                  ? 'Reminders enabled'
                  : 'Notifications are blocked — allow them in '
                      'Settings to receive reminders.')));
          return;
        }
        await ref.read(remindersEnabledProvider.notifier).setEnabled(false);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Reminders disabled')));
        }
      },
    );
  }
}

class _HistoryButton extends StatelessWidget {
  const _HistoryButton();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Notification history',
      icon: const Icon(Icons.history),
      onPressed: () => context.push(NotificationHistoryScreen.path),
    );
  }
}

class _PetChip extends StatelessWidget {
  const _PetChip(
      {required this.label, required this.selected, required this.onTap});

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
        onSelected: (_) => onTap(),
      ),
    );
  }
}
