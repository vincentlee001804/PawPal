import 'package:flutter/material.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/schedule/domain/recurrence_scope_planner.dart';

/// Asks which occurrences an edit/delete applies to (FR-SCH-12/13).
/// Returns null when cancelled.
Future<EditScope?> showScopeDialog(
  BuildContext context, {
  required String action,
}) =>
    showDialog<EditScope>(
      context: context,
      builder: (_) => _ScopeDialog(action: action),
    );

class _ScopeDialog extends StatefulWidget {
  const _ScopeDialog({required this.action});
  final String action;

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
      title: Text('${widget.action} recurring activity',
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
