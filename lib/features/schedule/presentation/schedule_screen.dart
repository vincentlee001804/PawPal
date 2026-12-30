import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/widgets/empty_state.dart';
import 'package:pawpal/core/widgets/full_bleed.dart';
import 'package:pawpal/core/widgets/pawpal_scaffold.dart';
import 'package:pawpal/features/profile/presentation/widgets/pet_photo.dart';
import 'package:pawpal/features/profile/view_model/profile_controller.dart';
import 'package:pawpal/features/records/presentation/appointment_form_screen.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/domain/recurrence_scope_planner.dart';
import 'package:pawpal/features/schedule/presentation/add_activity_screen.dart';
import 'package:pawpal/features/schedule/presentation/notification_history_screen.dart';
import 'package:pawpal/features/schedule/presentation/widgets/appointment_tile.dart';
import 'package:pawpal/features/schedule/presentation/widgets/month_calendar.dart';
import 'package:pawpal/features/schedule/presentation/widgets/occurrence_tile.dart';
import 'package:pawpal/features/schedule/presentation/widgets/reminder_actions.dart';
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  entry.activity.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
            ),
            for (final (label, value, icon) in [
              ('Mark Completed', 'completed', Icons.check_circle_outline),
              ('Mark Missed', 'missed', Icons.error_outline),
              ('Mark Skipped', 'skipped', Icons.skip_next_outlined),
            ])
              ListTile(
                leading: Icon(icon, color: context.appColors.secondary),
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
              leading: Icon(
                Icons.delete_outline,
                color: context.appColors.errorStrong,
              ),
              title: Text(
                'Delete',
                style: TextStyle(color: context.appColors.errorStrong),
              ),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;

    switch (action) {
      case 'completed':
        _showError(
          await controller.markStatus(
            occurrence: entry.occurrence,
            status: OccurrenceStatus.completed,
          ),
        );
      case 'missed':
        _showError(
          await controller.markStatus(
            occurrence: entry.occurrence,
            status: OccurrenceStatus.missed,
          ),
        );
      case 'skipped':
        _showError(
          await controller.markStatus(
            occurrence: entry.occurrence,
            status: OccurrenceStatus.skipped,
          ),
        );
      case 'edit':
        if (mounted) {
          await context.push(
            AddActivityScreen.path,
            extra: EditActivityArgs(
              activity: entry.activity,
              pivotDueAt: entry.occurrence.dueAt,
            ),
          );
        }
      case 'delete':
        await _confirmDelete(entry);
    }
  }

  Future<void> _confirmDelete(DayEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.appColors.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        title: Text(
          'Delete "${entry.activity.title}"?',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        content: const Text(
          'This cannot be undone. For recurring activities you can choose '
          'which occurrences to remove.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: context.appColors.errorStrong,
            ),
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
      final chosen = await showScopeDialog(context, action: 'Delete');
      if (chosen == null || !mounted) return;
      scope = chosen;
    }
    _showError(
      await controller.delete(
        activity: activity,
        scope: scope,
        pivotDueAt: entry.occurrence.dueAt,
      ),
    );
  }

  FloatingActionButton _addFab() => FloatingActionButton(
        onPressed: _onAdd,
        child: const Icon(Icons.add),
      );

  Future<void> _onAdd() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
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
    final selectedDay = ref.watch(scheduleSelectedDayProvider);
    final pets = ref.watch(petsListProvider).value ?? const [];

    return PawPalScaffold(
      title: 'Scheduler',
      actions: const [_ReminderToggle(), _HistoryButton()],
      floatingActionButton: asyncState.maybeWhen(
        // When the selected day is empty the empty state already shows an
        // "Add Event" CTA — a second floating + would be redundant and
        // crowds the copy (agent testers).
        data: (state) {
          final hasItems =
              state
                  .entriesFor(
                    selectedDay,
                    petId: _petFilterId,
                    status: _statusFilter,
                  )
                  .isNotEmpty ||
              state
                  .appointmentsFor(
                    selectedDay,
                    petId: _petFilterId,
                  )
                  .isNotEmpty;
          return hasItems ? _addFab() : null;
        },
        orElse: _addFab,
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(scheduleControllerProvider.notifier).refresh(),
        child: asyncState.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: SingleChildScrollView(
              child: EmptyState(
                icon: Icons.cloud_off_outlined,
                title: "Couldn't load your schedule",
                message: 'Check your connection and try again.',
                actionLabel: 'Retry',
                actionIcon: Icons.refresh,
                onAction: () =>
                    ref.read(scheduleControllerProvider.notifier).refresh(),
              ),
            ),
          ),
          data: (state) {
            final showAllPets = _petFilterId == null;
            final petIndex = {
              for (var i = 0; i < pets.length; i++) pets[i].id: i,
            };
            final petById = {for (final p in pets) p.id: p};
            Color accentOf(String petId) =>
                context.appColors.petAccent(petIndex[petId] ?? 0);

            final dayColors = <String, List<Color>>{};
            void addDayColor(DateTime day, String petId) {
              if (!showAllPets) return;
              final key = MonthCalendar.dayKey(day);
              final color = accentOf(petId);
              final list = dayColors.putIfAbsent(key, () => []);
              if (!list.contains(color)) list.add(color);
            }

            for (final o in state.occurrences) {
              addDayColor(o.dueAt.toLocal(), o.petId);
            }
            for (final a in state.appointments) {
              addDayColor(a.appointmentDate, a.petId);
            }
            final marked = {
              for (final o in state.occurrences)
                MonthCalendar.dayKey(o.dueAt.toLocal()),
              for (final a in state.appointments)
                MonthCalendar.dayKey(a.appointmentDate),
            };
            final entries = state.entriesFor(
              selectedDay,
              petId: _petFilterId,
              status: _statusFilter,
            );
            final appointments = state.appointmentsFor(
              selectedDay,
              petId: _petFilterId,
            );
            final dayItems = <({DateTime at, Widget tile})>[
              for (final entry in entries)
                (
                  at: entry.occurrence.dueAt,
                  tile: OccurrenceTile(
                    occurrence: entry.occurrence,
                    activity: entry.activity,
                    pet: showAllPets ? petById[entry.occurrence.petId] : null,
                    onTap: () => _onTileTap(entry),
                  ),
                ),
              for (final a in appointments)
                (
                  at: a.reminderAnchor,
                  tile: AppointmentTile(
                    appointment: a,
                    pet: showAllPets ? petById[a.petId] : null,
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
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: context.appColors.tertiary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.cloud_off_outlined,
                            size: 20,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "Can't reach the server — showing your "
                              'saved data.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                MonthCalendar(
                  month: _displayMonth,
                  selectedDay: selectedDay,
                  markedDayKeys: marked,
                  dayColors: dayColors,
                  onSelectDay: (day) {
                    ref
                        .read(scheduleSelectedDayProvider.notifier)
                        .select(day);
                    setState(
                      () => _displayMonth = DateTime(day.year, day.month),
                    );
                  },
                  onChangeMonth: (m) => setState(() => _displayMonth = m),
                ),
                if (pets.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: SizedBox(
                      height: 44,
                      child: FullBleed(
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          children: [
                            _FilterChip(
                              label: 'All Pets',
                              icon: Icons.pets,
                              selected: _petFilterId == null,
                              onTap: () => setState(() => _petFilterId = null),
                            ),
                            for (final pet in pets)
                              _FilterChip(
                                label: pet.name,
                                accentDot: accentOf(pet.id),
                                avatar: ClipOval(
                                  child: SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: ColoredBox(
                                      color: context.appColors.surfacePeach,
                                      child: PetPhotoImage(
                                        photoPath: pet.photoPath,
                                        fallbackSpecies: pet.species,
                                        emojiSize: 15,
                                      ),
                                    ),
                                  ),
                                ),
                                selected: _petFilterId == pet.id,
                                onTap: () =>
                                    setState(() => _petFilterId = pet.id),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                // Status filter (FR-SCH-11): All / Upcoming / Done /
                // Missed / Skipped. Appointments have their own status
                // model and are not affected by this filter.
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: SizedBox(
                    height: 44,
                    child: FullBleed(
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        children: [
                          _FilterChip(
                            label: 'All Status',
                            icon: Icons.filter_list,
                            selected: _statusFilter == null,
                            onTap: () => setState(() => _statusFilter = null),
                          ),
                          for (final status in OccurrenceStatus.values)
                            _FilterChip(
                              label: StatusPill.label(status),
                              icon: switch (status) {
                                OccurrenceStatus.pending => Icons.schedule,
                                OccurrenceStatus.completed =>
                                  Icons.check_circle_outline,
                                OccurrenceStatus.missed => Icons.error_outline,
                                OccurrenceStatus.skipped =>
                                  Icons.skip_next_outlined,
                              },
                              selected: _statusFilter == status,
                              onTap: () =>
                                  setState(() => _statusFilter = status),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  // Horizontal insets come from PawPalScaffold.contentPadding.
                  padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
                  child: Text(
                    _dayTitle(selectedDay),
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                if (dayItems.isEmpty)
                  EmptyState(
                    icon: Icons.event_available_outlined,
                    title: 'Nothing scheduled this day',
                    message:
                        'Add a care activity or vet appointment for '
                        'your furry friend.',
                    actionLabel: 'Add Event',
                    onAction: _onAdd,
                  )
                else
                  for (final item in dayItems) item.tile,
                // Room for the FAB over the last entry; 96 was not
                // enough at 1.3x text (agent testers: FAB overlaps the
                // filter chips / final card).
                const SizedBox(height: 160),
              ],
            );
          },
        ),
      ),
    );
  }

  static String _dayTitle(DateTime d) {
    const names = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${names[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
  }
}

class _ReminderToggle extends ConsumerWidget {
  const _ReminderToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(remindersEnabledProvider).value ?? false;
    return IconButton(
      tooltip: enabled ? 'Reminders on (tap to disable)' : 'Reminders off',
      icon: Icon(
        enabled
            ? Icons.notifications_active_outlined
            : Icons.notifications_off_outlined,
      ),
      onPressed: () => setCareRemindersEnabled(context, ref, enabled: !enabled),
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.avatar,
    this.accentDot,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget? avatar;
  final Color? accentDot;

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? Theme.of(context).colorScheme.onPrimary
        : context.appColors.onSurface;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        avatar:
            avatar ??
            (icon == null
                ? null
                : Icon(
                    icon,
                    size: 17,
                    color: selected
                        ? Theme.of(context).colorScheme.onPrimary
                        : context.appColors.secondary,
                  )),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label),
            if (accentDot != null) ...[
              const SizedBox(width: 6),
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accentDot,
                  border: selected
                      ? Border.all(
                          color: Theme.of(context)
                              .colorScheme
                              .onPrimary
                              .withValues(alpha: 0.7),
                          width: 1,
                        )
                      : null,
                ),
              ),
            ],
          ],
        ),
        labelStyle: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: fg),
        selected: selected,
        showCheckmark: false,
        visualDensity: VisualDensity.compact,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
