import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/notifications/notification_service.dart';
import 'package:pawpal/features/schedule/data/reminder_scheduler.dart';

/// Shared enable/disable flow for care reminders (FR-NOT-03), used by both
/// the Scheduler app-bar bell and the Profile settings switch.
Future<void> setCareRemindersEnabled(
  BuildContext context,
  WidgetRef ref, {
  required bool enabled,
}) async {
  if (enabled) {
    // Ask BEFORE resync so the system dialogs appear on tap, not after
    // network round-trips. Exact alarms are optional (SRS §12); declining
    // keeps the inexact batching fallback.
    final granted = await NotificationService.requestPermission();
    await NotificationService.requestExactAlarmsPermission();
    if (!context.mounted) return;
    await ref.read(remindersEnabledProvider.notifier).setEnabled(true);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          granted
              ? 'Reminders enabled'
              : 'Notifications are blocked — allow them in Settings to '
                  'receive reminders.',
        ),
      ),
    );
    return;
  }
  await ref.read(remindersEnabledProvider.notifier).setEnabled(false);
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reminders disabled')),
    );
  }
}
