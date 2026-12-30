import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/notifications/notification_service.dart';
import 'package:pawpal/features/schedule/data/reminder_scheduler.dart';

void _showSnack(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.clearSnackBars();
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

/// Shared enable/disable flow for care reminders (FR-NOT-03), used by both
/// the Scheduler app-bar bell and the Profile settings switch.
Future<void> setCareRemindersEnabled(
  BuildContext context,
  WidgetRef ref, {
  required bool enabled,
}) async {
  if (enabled) {
    // Ask for notification permission first — without it reminders cannot
    // display, so the switch must NOT turn on when denied (FR-NOT-03).
    final granted = await NotificationService.requestPermission();
    if (!context.mounted) return;
    if (!granted) {
      await ref.read(remindersEnabledProvider.notifier).setEnabled(false);
      if (!context.mounted) return;
      _showSnack(
        context,
        'Notification permission is required — reminders stay off. '
        'Allow notifications in Settings to turn them on.',
      );
      return;
    }

    // Notifications are granted, so reminders are active (exact or inexact).
    // Switch flips immediately; alarm resync runs in the background.
    await ref.read(remindersEnabledProvider.notifier).setEnabled(true);
    if (!context.mounted) return;

    // Exact alarm special access is OPTIONAL (SRS §12 inexact fallback).
    // Ask AFTER reminders are ON without a competing snackbar behind dialog.
    final exactAllowed = await NotificationService.canScheduleExact();
    if (exactAllowed || !context.mounted) {
      if (context.mounted) _showSnack(context, 'Care reminders enabled');
      return;
    }
    final openExact = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Exact alarm timing (optional)'),
        content: const Text(
          'Reminders are ON. Without exact-alarm access they use approximate '
          'timing and may arrive a few minutes late. You can allow exact '
          'alarms in Settings now, or keep approximate timing.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
    if (openExact == true && context.mounted) {
      await NotificationService.requestExactAlarmsPermission();
    }
    if (context.mounted) _showSnack(context, 'Care reminders enabled');
    return;
  }
  await ref.read(remindersEnabledProvider.notifier).setEnabled(false);
  if (context.mounted) {
    _showSnack(context, 'Reminders disabled');
  }
}
