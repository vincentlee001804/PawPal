import 'package:flutter/material.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/domain/recurrence_scope_planner.dart';

/// Single-step delete confirmation (FR-SCH-12/13): recurring activities pick
/// the scope immediately in one dialog; one-time activities confirm deletion.
/// Returns null when cancelled.
Future<EditScope?> resolveActivityDeleteScope(
  BuildContext context,
  CareActivity activity,
) async {
  if (activity.recurrence != Recurrence.none) {
    return showScopeDialog(
      context,
      action: 'Delete',
      title: 'Delete "${activity.title}"?',
    );
  }
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: context.appColors.surfaceCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      title: Text(
        'Delete "${activity.title}"?',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      content: const Text(
        'This cannot be undone. This activity and its reminders will be removed.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: FilledButton.styleFrom(
            backgroundColor: context.appColors.errorStrong,
            foregroundColor: Colors.white,
          ),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return confirmed == true ? EditScope.allOccurrences : null;
}

/// Asks which occurrences an edit/delete applies to (FR-SCH-12/13).
/// Returns null when cancelled.
Future<EditScope?> showScopeDialog(
  BuildContext context, {
  required String action,
  String? title,
}) =>
    showDialog<EditScope>(
      context: context,
      builder: (_) => _ScopeDialog(action: action, title: title),
    );

class _ScopeDialog extends StatefulWidget {
  const _ScopeDialog({required this.action, this.title});
  final String action;
  final String? title;

  @override
  State<_ScopeDialog> createState() => _ScopeDialogState();
}

class _ScopeDialogState extends State<_ScopeDialog> {
  EditScope _scope = EditScope.thisOccurrenceOnly;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      backgroundColor: context.appColors.surfaceCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      title: Text(widget.title ?? '${widget.action} recurring activity',
          style: theme.textTheme.headlineSmall),
      content: RadioGroup<EditScope>(
        groupValue: _scope,
        onChanged: (v) => setState(() => _scope = v!),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (scope, label) in [
              (EditScope.thisOccurrenceOnly, 'This occurrence only'),
              (EditScope.thisAndFuture, 'This and future occurrences'),
              (EditScope.allOccurrences, 'All occurrences'),
            ])
              RadioListTile<EditScope>(
                value: scope,
                title: Text(label, style: theme.textTheme.bodyMedium),
                activeColor: context.appColors.primary,
                contentPadding: EdgeInsets.zero,
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _scope),
          style: FilledButton.styleFrom(
            backgroundColor: context.appColors.secondary,
            foregroundColor: Theme.of(context).colorScheme.onSecondary,
          ),
          child: Text(widget.action),
        ),
      ],
    );
  }
}
