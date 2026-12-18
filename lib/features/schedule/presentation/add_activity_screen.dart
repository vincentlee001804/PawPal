import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/schedule/data/pets_repository.dart';
import 'package:pawpal/features/schedule/domain/care_activity.dart';
import 'package:pawpal/features/schedule/domain/recurrence_scope_planner.dart';
import 'package:pawpal/features/schedule/presentation/widgets/occurrence_tile.dart';
import 'package:pawpal/features/schedule/presentation/widgets/scope_dialog.dart';
import 'package:pawpal/features/schedule/view_model/schedule_controller.dart';

/// Passed via `context.push(AddActivityScreen.path, extra: ...)` when editing.
class EditActivityArgs {
  const EditActivityArgs({required this.activity, this.pivotDueAt});
  final CareActivity activity;

  /// The occurrence the user tapped (pivot for this-occurrence scopes).
  final DateTime? pivotDueAt;
}

/// Add or edit a care activity (FR-SCH-01..09, FR-SCH-12/13).
class AddActivityScreen extends ConsumerStatefulWidget {
  const AddActivityScreen({super.key, this.args});

  static const path = '/schedule/edit';
  final EditActivityArgs? args;

  bool get isEditing => args != null;

  @override
  ConsumerState<AddActivityScreen> createState() => _AddActivityScreenState();
}

class _AddActivityScreenState extends ConsumerState<AddActivityScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _customType;
  late final TextEditingController _medication;
  late final TextEditingController _notes;

  late CareActivityType _type;
  late DateTime _startsAt;
  late Recurrence _recurrence;
  late ReminderMinutes _reminder;

  /// Add mode supports selecting several pets — the save fans out into
  /// one care_activities row per pet (the schema is one-pet-per-row).
  /// Edit mode stays single-pet: each created row is independent.
  final Set<String> _petIds = {};

  @override
  void initState() {
    super.initState();
    final a = widget.args?.activity;
    _title = TextEditingController(text: a?.title ?? '');
    _customType = TextEditingController(text: a?.customType ?? '');
    _medication = TextEditingController(text: a?.medicationName ?? '');
    _notes = TextEditingController(text: a?.notes ?? '');
    _type = a?.type ?? CareActivityType.feeding;
    // .toLocal(): startsAt may be UTC-flagged when editing (parsed from
    // the API response); the pickers and labels must work in local time
    // (a real-device bug: edits showed shifted hours on non-UTC devices).
    _startsAt = (a?.startsAt ?? DateTime.now().add(const Duration(hours: 1)))
        .toLocal();
    _recurrence = a?.recurrence ?? Recurrence.none;
    _reminder = a?.reminderMinutes ?? ReminderMinutes.atTime;
    if (a != null) _petIds.add(a.petId);
  }

  @override
  void dispose() {
    _title.dispose();
    _customType.dispose();
    _medication.dispose();
    _notes.dispose();
    super.dispose();
  }

  bool _isSaving = false;

  void _showError(String? message) {
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  CareActivity get _edited => CareActivity(
        id: widget.args?.activity.id ?? '',
        ownerId: widget.args?.activity.ownerId ?? '',
        petId: _petIds.first,
        type: _type,
        customType:
            _type == CareActivityType.custom ? _customType.text.trim() : null,
        title: _title.text.trim(),
        medicationName: _type == CareActivityType.medication
            ? _medication.text.trim()
            : null,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        recurrence: _recurrence,
        startsAt: _startsAt,
        reminderMinutes: _reminder,
      );

  Future<void> _save() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;
    if (_petIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Choose a pet for this activity.')));
      return;
    }

    final controller = ref.read(scheduleControllerProvider.notifier);
    setState(() => _isSaving = true);
    try {
      if (!widget.isEditing) {
        _showError(await controller.createForPets(
          petIds: _petIds.toList(growable: false),
          type: _type,
          title: _title.text.trim(),
          recurrence: _recurrence,
          startsAt: _startsAt,
          reminderMinutes: _reminder,
          customType: _type == CareActivityType.custom
              ? _customType.text.trim()
              : null,
          medicationName: _type == CareActivityType.medication
              ? _medication.text.trim()
              : null,
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        ));
        if (mounted) context.pop();
        return;
      }

      final original = widget.args!.activity;
      var scope = EditScope.allOccurrences;
      if (original.recurrence != Recurrence.none) {
        final chosen = await showScopeDialog(context, action: 'Save');
        if (chosen == null || !mounted) return;
        scope = chosen;
      }
      _showError(await controller.edit(
        original: original,
        edited: _edited,
        scope: scope,
        pivotDueAt: widget.args!.pivotDueAt ?? original.startsAt,
      ));
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _delete() async {
    final original = widget.args!.activity;
    var scope = EditScope.allOccurrences;
    if (original.recurrence != Recurrence.none) {
      final chosen = await showScopeDialog(context, action: 'Delete');
      if (chosen == null || !mounted) return;
      scope = chosen;
    }
    setState(() => _isSaving = true);
    try {
      _showError(await ref.read(scheduleControllerProvider.notifier).delete(
            activity: original,
            scope: scope,
            pivotDueAt: widget.args!.pivotDueAt ?? original.startsAt,
          ));
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startsAt,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _startsAt =
          DateTime(picked.year, picked.month, picked.day, _startsAt.hour, _startsAt.minute));
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startsAt),
    );
    if (picked != null) {
      setState(() => _startsAt = DateTime(_startsAt.year, _startsAt.month,
          _startsAt.day, picked.hour, picked.minute));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pets = ref.watch(petsProvider).value ?? const [];
    final isEditing = widget.isEditing;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit Activity' : 'New Activity')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Activity type', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final type in CareActivityType.values)
                  ChoiceChip(
                    avatar: Icon(ActivityTypeStyle.icon(type), size: 18),
                    label: Text(ActivityTypeStyle.label(type)),
                    selected: _type == type,
                    onSelected: (_) => setState(() => _type = type),
                  ),
              ],
            ),
            if (_type == CareActivityType.custom) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _customType,
                decoration: const InputDecoration(hintText: 'Custom type name'),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Name the custom type'
                    : null,
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(hintText: 'Title'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Title is required' : null,
            ),
            if (_type == CareActivityType.medication) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _medication,
                decoration:
                    const InputDecoration(hintText: 'Medication name'),
              ),
            ],
            const SizedBox(height: 16),
            Text('For', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              isEditing
                  ? 'Activities are per-pet; each created schedule stays '
                      'independent.'
                  : 'Select one or more pets — a schedule is created for '
                      'each.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: AppColors.outline),
            ),
            const SizedBox(height: 8),
            if (pets.isEmpty)
              Text(
                'No pets yet — add a pet from the Profile tab first.',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: AppColors.outline),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final pet in pets)
                    ChoiceChip(
                      label: Text(pet.name),
                      selected: _petIds.contains(pet.id),
                      onSelected: isEditing
                          ? null
                          : (_) => setState(() => _petIds.contains(pet.id)
                              ? _petIds.remove(pet.id)
                              : _petIds.add(pet.id)),
                    ),
                ],
              ),
            const SizedBox(height: 16),
            Text('Date & time', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_month_outlined, size: 18),
                    label: Text(
                      '${_startsAt.day}/${_startsAt.month}/${_startsAt.year}',
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.onSurface,
                      side: const BorderSide(color: AppColors.tertiary),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.schedule_outlined, size: 18),
                    label: Text(
                      '${_startsAt.hour.toString().padLeft(2, '0')}:${_startsAt.minute.toString().padLeft(2, '0')}',
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.onSurface,
                      side: const BorderSide(color: AppColors.tertiary),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Repeats', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in Recurrence.values)
                  ChoiceChip(
                    label: Text(switch (r) {
                      Recurrence.none => 'One-time',
                      Recurrence.daily => 'Daily',
                      Recurrence.weekly => 'Weekly',
                      Recurrence.monthly => 'Monthly',
                    }),
                    selected: _recurrence == r,
                    onSelected: (_) => setState(() => _recurrence = r),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Reminder', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in ReminderMinutes.values)
                  ChoiceChip(
                    label: Text(switch (r) {
                      ReminderMinutes.atTime => 'At time',
                      ReminderMinutes.tenBefore => '10 min before',
                      ReminderMinutes.thirtyBefore => '30 min before',
                    }),
                    selected: _reminder == r,
                    onSelected: (_) => setState(() => _reminder = r),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              decoration: AppTheme.notesInputDecoration(hint: 'Notes (optional)'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: pets.isEmpty || _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Text(isEditing ? 'Save Changes' : 'Add to Schedule'),
            ),
            if (isEditing) ...[
              const SizedBox(height: 12),
              Center(
                child: TextButton.icon(
                  onPressed: _delete,
                  icon: const Icon(Icons.delete_outline,
                      color: AppColors.error, size: 20),
                  label: const Text('Delete activity',
                      style: TextStyle(color: AppColors.error)),
                ),
              ),
            ],
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
