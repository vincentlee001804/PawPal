import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/widgets/pawpal_scaffold.dart';
import 'package:pawpal/features/home/presentation/widgets/week_strip.dart';
import 'package:pawpal/features/home/view_model/home_controller.dart';
import 'package:pawpal/features/schedule/presentation/widgets/appointment_tile.dart';
import 'package:pawpal/features/schedule/presentation/notification_history_screen.dart';
import 'package:pawpal/features/schedule/presentation/widgets/occurrence_tile.dart';
import 'package:pawpal/features/schedule/view_model/schedule_controller.dart';

/// Home dashboard (FR-DASH-01/05/06). The data comes from
/// [scheduleControllerProvider] — Home is a second view onto it, so
/// edits made in the Scheduler appear here without a manual refresh.
/// Owner (Vincent Sim, #11) owns the visual layer: greeting/display
/// name, pet switcher chips, timeline styling, quick actions.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const path = '/home';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final asyncState = ref.watch(scheduleControllerProvider);
    final selectedDay = ref.watch(homeSelectedDayProvider);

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
                  Text("Couldn't load your day",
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
            final entries = state.entriesFor(selectedDay);
            final appointments = state.appointmentsFor(selectedDay);
            final dayItems = <({DateTime at, Widget tile})>[
              for (final entry in entries)
                (
                  at: entry.occurrence.dueAt,
                  tile: OccurrenceTile(
                    occurrence: entry.occurrence,
                    activity: entry.activity,
                    // Status/editing stays in the Scheduler; the owner
                    // may wire a quick-action sheet here (FR-DASH-01).
                    onTap: () {},
                  ),
                ),
              for (final a in appointments)
                (
                  at: a.reminderAnchor,
                  tile: AppointmentTile(appointment: a, onTap: () {}),
                ),
            ]..sort((x, y) => x.at.compareTo(y.at));

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              // Insets come from PawPalScaffold.contentPadding.
              padding: EdgeInsets.zero,
              children: [
                if (state.fromCache)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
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
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: AppColors.secondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                // FR-DASH-01 greeting: display-name wiring is the owner's
                // polish; no display-name read exists yet.
                Text('Good morning! 🐾', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text('Here is what your pets need today.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: AppColors.outline)),
                WeekStrip(
                  selectedDay: selectedDay,
                  onSelectDay: (day) => ref
                      .read(homeSelectedDayProvider.notifier)
                      .select(day),
                ),
                if (dayItems.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      'Nothing scheduled this day.\nTap + in the Scheduler '
                      'to add a care activity.',
                      style: theme.textTheme.bodyLarge
                          ?.copyWith(color: AppColors.outline),
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  for (final item in dayItems) item.tile,
                const SizedBox(height: 96),
              ],
            );
          },
        ),
      ),
    );
  }
}
