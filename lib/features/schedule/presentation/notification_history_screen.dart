import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/records/presentation/records_screen.dart';
import 'package:pawpal/features/schedule/data/notification_history_repository.dart';
import 'package:pawpal/features/schedule/presentation/schedule_screen.dart';
import 'package:pawpal/features/schedule/view_model/schedule_controller.dart';

/// Notification centre (FR-NOT-05): last 30 days of delivered reminders,
/// newest first. No read/unread state, no per-item deletion (FR-NOT-06);
/// tapping opens the related activity/record (FR-NOT-09).
class NotificationHistoryScreen extends ConsumerWidget {
  const NotificationHistoryScreen({super.key});

  static const path = '/notifications';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final history = ref.watch(notificationHistoryListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: history.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load history: $e')),
        data: (entries) => entries.isEmpty
            ? Center(
                child: Text(
                  'No reminders in the last 30 days.\nScheduled alerts will '
                  'show up here.',
                  style: theme.textTheme.bodyLarge
                      ?.copyWith(color: AppColors.outline),
                  textAlign: TextAlign.center,
                ),
              )
            : RefreshIndicator(
                onRefresh: () =>
                    ref.refresh(notificationHistoryListProvider.future),
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 5),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.surfacePeach,
                          child: Icon(Icons.notifications_outlined,
                              color: AppColors.secondary, size: 20),
                        ),
                        title: Text(entry.title,
                            style: theme.textTheme.titleSmall),
                        subtitle: Text(entry.message,
                            style: theme.textTheme.bodySmall),
                        trailing: Text(
                          _timeAgo(entry.createdAt),
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: AppColors.outline),
                        ),
                        onTap: () => _openRelated(context, ref, entry),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }

  /// FR-NOT-05/09: open the related activity/record. Vaccination rows go
  /// to Records; occurrence/appointment rows select the day containing
  /// the related item (exact when the loaded schedule state has the row,
  /// otherwise the reminder's own timestamp — which shares the day in
  /// practice, since reminders anchor to the same day) and open the
  /// Scheduler.
  void _openRelated(
      BuildContext context, WidgetRef ref, NotificationHistoryEntry entry) {
    if (entry.relatedType == 'vaccination') {
      context.go(RecordsScreen.path);
      return;
    }

    final state = ref.read(scheduleControllerProvider).value;
    var day = entry.createdAt;
    if (entry.relatedType == 'appointment') {
      for (final a in state?.appointments ?? const []) {
        if (a.id == entry.relatedId) {
          day = a.appointmentDate;
          break;
        }
      }
    } else if (entry.relatedType == 'care_occurrence') {
      for (final o in state?.occurrences ?? const []) {
        if (o.id == entry.relatedId) {
          day = o.dueAt;
          break;
        }
      }
    }
    ref.read(scheduleControllerProvider.notifier).selectDay(day);
    context.go(ScheduleScreen.path);
  }

  static String _timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }
}
