import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/supabase_provider.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/widgets/empty_state.dart';
import 'package:pawpal/core/widgets/pawpal_scaffold.dart';
import 'package:pawpal/core/widgets/pill_badge.dart';
import 'package:pawpal/features/home/presentation/widgets/pet_progress_bar.dart';
import 'package:pawpal/features/home/presentation/widgets/pet_switcher.dart';
import 'package:pawpal/features/home/presentation/widgets/timeline_tile.dart';
import 'package:pawpal/features/home/presentation/widgets/week_strip.dart';
import 'package:pawpal/features/home/view_model/home_controller.dart';
import 'package:pawpal/features/profile/view_model/profile_controller.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/presentation/add_activity_screen.dart';
import 'package:pawpal/features/schedule/presentation/notification_history_screen.dart';
import 'package:pawpal/features/schedule/presentation/schedule_screen.dart';
import 'package:pawpal/features/schedule/view_model/schedule_controller.dart';

/// Home dashboard (FR-DASH-01/05/06). The data comes from
/// [scheduleControllerProvider] — Home is a second view onto it, so
/// edits made in the Scheduler appear here without a manual refresh.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const path = '/home';

  static String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  static String? _displayName(WidgetRef ref) {
    final meta = ref
        .watch(supabaseClientProvider)
        ?.auth
        .currentUser
        ?.userMetadata;
    final raw = meta?['display_name'] ?? meta?['full_name'];
    final name = raw is String ? raw.trim() : '';
    if (name.isEmpty) return null;
    final first = name.split(RegExp(r'\s+')).first;
    return first.toUpperCase() == first && first.length > 1
        ? first[0] + first.substring(1).toLowerCase()
        : first;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final asyncState = ref.watch(scheduleControllerProvider);
    final petsAsync = ref.watch(petsListProvider);
    final pets = petsAsync.value ?? const [];
    final selectedDay = ref.watch(homeSelectedDayProvider);
    final selectedPetId = ref.watch(homeSelectedPetIdProvider);
    final effectivePetId = pets.any((p) => p.id == selectedPetId)
        ? selectedPetId
        : null;
    final name = _displayName(ref);

    return PawPalScaffold(
      title: 'Home',
      actions: [
        // FR-DASH-03: notification shortcut (history screen).
        IconButton(
          tooltip: 'Notification history',
          icon: const Icon(Icons.notifications_outlined),
          onPressed: () => context.push(NotificationHistoryScreen.path),
        ),
      ],
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(scheduleControllerProvider.notifier).refresh(),
        child: asyncState.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: SingleChildScrollView(
              child: EmptyState(
                icon: Icons.cloud_off_outlined,
                title: "Couldn't load your day",
                message: 'Check your connection and try again.',
                actionLabel: 'Retry',
                actionIcon: Icons.refresh,
                onAction: () =>
                    ref.read(scheduleControllerProvider.notifier).refresh(),
              ),
            ),
          ),
          data: (state) {
            final petById = {for (final p in pets) p.id: p};
            final entries = state.entriesFor(
              selectedDay,
              petId: effectivePetId,
            );
            final appointments = state.appointmentsFor(
              selectedDay,
              petId: effectivePetId,
            );
            final dayItems = <({DateTime at, DayEntry? entry, Widget tile})>[
              for (final entry in entries)
                (
                  at: entry.occurrence.dueAt,
                  entry: entry,
                  tile: const SizedBox(),
                ),
              for (final a in appointments)
                (
                  at: a.reminderAnchor,
                  entry: null,
                  tile: AppointmentTimelineTile(
                    appointment: a,
                    isLast: false,
                    pet: petById[a.petId],
                  ),
                ),
            ]..sort((x, y) => x.at.compareTo(y.at));

            final now = DateTime.now();
            final isToday =
                selectedDay.year == now.year &&
                selectedDay.month == now.month &&
                selectedDay.day == now.day;
            final completedCount = entries
                .where((e) => e.occurrence.status == OccurrenceStatus.completed)
                .length;
            final totalCount = entries.length;
            final nextUpIndex = isToday
                ? dayItems.indexWhere(
                    (item) =>
                        item.entry?.occurrence.status ==
                            OccurrenceStatus.pending &&
                        item.entry!.occurrence.dueAt.isAfter(now),
                  )
                : -1;

            final selectedPet = effectivePetId == null
                ? null
                : pets.firstWhere((p) => p.id == effectivePetId);
            final progressEmoji = switch (selectedPet?.species.toLowerCase()) {
              'dog' => '🐶',
              'cat' => '🐱',
              _ => '🐾',
            };

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              // Insets come from PawPalScaffold.contentPadding.
              padding: EdgeInsets.zero,
              children: [
                if (state.fromCache)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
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
                            "Can't reach the server — showing your saved data.",
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${_greeting()}${name == null ? '' : ', $name'}!',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: 24,
                          height: 32 / 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text('🐾', style: TextStyle(fontSize: 22)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  isToday
                      ? 'Here is what your pets need today.'
                      : 'Care plan for ${_dayLabel(selectedDay)}.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: context.appColors.outline,
                  ),
                ),
                const SizedBox(height: 16),
                if (pets.isNotEmpty) ...[
                  PetSwitcher(
                    pets: pets,
                    selectedPetId: effectivePetId,
                    onSelect: (id) =>
                        ref.read(homeSelectedPetIdProvider.notifier).select(id),
                  ),
                  const SizedBox(height: 16),
                ],
                WeekStrip(
                  selectedDay: selectedDay,
                  onSelectDay: (day) =>
                      ref.read(homeSelectedDayProvider.notifier).select(day),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        selectedPet == null
                            ? 'Daily Tasks'
                            : 'Daily Tasks for ${selectedPet.name}',
                        style: theme.textTheme.headlineSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    // Hidden on an empty day so "+ Add Activity" stays the
                    // single call-to-action. When tasks exist this is a
                    // navigation link to the Scheduler, not an editor.
                    if (dayItems.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => context.go(ScheduleScreen.path),
                        icon: const Icon(Icons.calendar_month_outlined,
                            size: 16),
                        label: const Text('View Schedule'),
                      ),
                  ],
                ),
                if (totalCount > 0) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      PillBadge(
                        label: '$completedCount of $totalCount Completed',
                        background: completedCount == totalCount
                            ? context.appColors.successContainer
                            : context.appColors.tertiary,
                        foreground: completedCount == totalCount
                            ? context.appColors.successStrong
                            : context.appColors.secondary,
                        icon: Icons.pets,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: PetProgressBar(
                          progress: completedCount / totalCount,
                          emoji: progressEmoji,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                if (dayItems.isEmpty)
                  EmptyState(
                    icon: Icons.event_available_outlined,
                    title: 'Nothing scheduled this day',
                    message: 'Tap below to add a feeding, walk, or vet visit.',
                    actionLabel: 'Add Activity',
                    onAction: () => context.push(AddActivityScreen.path),
                  )
                else
                  for (var i = 0; i < dayItems.length; i++)
                    if (dayItems[i].entry case final entry?)
                      TimelineTile(
                        key: ValueKey(entry.occurrence.id),
                        occurrence: entry.occurrence,
                        activity: entry.activity,
                        isNext: i == nextUpIndex,
                        isLast: i == dayItems.length - 1,
                        pet: petById[entry.occurrence.petId],
                        onTap: () =>
                            showHomeTaskActions(context, ref, entry: entry),
                      )
                    else
                      dayItems[i].tile,
                // The quick-add card is the single primary add action when
                // the day has tasks; an empty day's EmptyState already
                // carries its own "+ Add Activity" CTA.
                if (dayItems.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _QuickAddCard(
                    onTap: () => context.push(AddActivityScreen.path),
                  ),
                ],
                const SizedBox(height: 24),
              ],
            );
          },
        ),
      ),
    );
  }

  static String _dayLabel(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${d.day} ${months[d.month - 1]}';
  }
}

class _QuickAddCard extends StatelessWidget {
  const _QuickAddCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.panel),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.appColors.surfacePeach,
          borderRadius: BorderRadius.circular(AppRadii.panel),
          border: Border.all(color: context.appColors.tertiary),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: context.appColors.tertiary,
              child: Icon(
                Icons.edit_calendar_outlined,
                color: context.appColors.secondary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Need to log something new?',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(
                    'Add meals, walks, meds, or vet visits',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: context.appColors.outline),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: onTap,
              icon: const Icon(Icons.add),
              tooltip: 'Add care activity',
            ),
          ],
        ),
      ),
    );
  }
}
