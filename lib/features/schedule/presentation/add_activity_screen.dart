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
    _startsAt = (widget.args?.pivotDueAt ??
            a?.startsAt ??
            DateTime.now().add(const Duration(hours: 1)))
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

  /// True once the user explicitly changed date/time via a picker — used so
  /// prefilling a tapped occurrence's date never shifts "All occurrences".
  bool _timeTouched = false;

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
        final error = await controller.createForPets(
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
        );
        _showError(error);
        if (error == null && mounted) context.pop();
        return;
      }

      final original = widget.args!.activity;
      var scope = EditScope.allOccurrences;
      if (original.recurrence != Recurrence.none) {
        final chosen = await showScopeDialog(context, action: 'Save');
        if (chosen == null || !mounted) return;
        scope = chosen;
      }
      final edited = (scope == EditScope.allOccurrences &&
              !_timeTouched &&
              widget.args!.pivotDueAt != null)
          ? _edited.copyWith(startsAt: original.startsAt.toLocal())
          : _edited;
      final error = await controller.edit(
        original: original,
        edited: edited,
        scope: scope,
        pivotDueAt: widget.args!.pivotDueAt ?? original.startsAt,
      );
      _showError(error);
      if (error == null && mounted) context.pop();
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
      final error =
          await ref.read(scheduleControllerProvider.notifier).delete(
                activity: original,
                scope: scope,
                pivotDueAt: widget.args!.pivotDueAt ?? original.startsAt,
              );
      _showError(error);
      if (error == null && mounted) context.pop();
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
    if (picked != null && mounted) {
      setState(() {
        _timeTouched = true;
        _startsAt = DateTime(picked.year, picked.month, picked.day,
            _startsAt.hour, _startsAt.minute);
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startsAt),
    );
    if (picked != null && mounted) {
      setState(() {
        _timeTouched = true;
        _startsAt = DateTime(_startsAt.year, _startsAt.month,
            _startsAt.day, picked.hour, picked.minute);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pets = ref.watch(petsProvider).value ?? const [];
    final isEditing = widget.isEditing;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit Activity' : 'New Activity')),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: context.appColors.surfaceCard,
          boxShadow: [
            BoxShadow(
              color: context.appColors.outlineVariant.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: pets.isEmpty || _isSaving ? null : _save,
                    icon: _isSaving
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Theme.of(context).colorScheme.onPrimary),
                          )
                        : const Icon(Icons.pets, size: 20),
                    label: Text(
                        _isSaving
                            ? 'Saving...'
                            : isEditing
                                ? 'Save Changes'
                                : 'Add to Schedule',
                        overflow: TextOverflow.ellipsis),
                  ),
                ),
                if (isEditing) ...[
                  const SizedBox(height: 4),
                  TextButton.icon(
                    onPressed: _isSaving ? null : _delete,
                    icon: Icon(Icons.delete_outline,
                        color: context.appColors.errorStrong, size: 20),
                    label: Text('Delete activity',
                        style: TextStyle(color: context.appColors.errorStrong)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _FormSection(
              title: 'Activity details',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _title,
                    decoration: const InputDecoration(
                      hintText: 'Activity title',
                      prefixIcon: Icon(Icons.edit_outlined),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Title is required' : null,
                  ),
                  if (_type == CareActivityType.custom) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _customType,
                      decoration:
                          const InputDecoration(hintText: 'Custom type name'),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Name the custom type'
                          : null,
                    ),
                  ],
                  if (_type == CareActivityType.medication) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _medication,
                      decoration:
                          const InputDecoration(hintText: 'Medication name'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            _FormSection(
              title: 'For',
              subtitle: isEditing
                  ? 'Activities are per-pet; each schedule stays independent.'
                  : 'Select one or more pets — a schedule is created for each.',
              child: pets.isEmpty
                  ? Text(
                      'No pets yet — add a pet from the Profile tab first.',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: context.appColors.outline),
                    )
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final pet in pets)
                          ChoiceChip(
                            avatar: const Icon(Icons.pets, size: 16),
                            label: Text(pet.name),
                            selected: _petIds.contains(pet.id),
                            onSelected: isEditing
                                ? null
                                : (_) => setState(
                                    () => _petIds.contains(pet.id)
                                        ? _petIds.remove(pet.id)
                                        : _petIds.add(pet.id)),
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: 16),
            _FormSection(
              title: 'Schedule & reminders',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Date & time', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon:
                              const Icon(Icons.calendar_month_outlined, size: 18),
                          label: Text(
                            '${_startsAt.day}/${_startsAt.month}/${_startsAt.year}',
                            overflow: TextOverflow.ellipsis,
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
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Repeats', style: theme.textTheme.titleSmall),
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
                  Text('Reminder', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final r in ReminderMinutes.values)
                        ChoiceChip(
                          avatar: const Icon(Icons.notifications_outlined, size: 16),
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
                ],
              ),
            ),
            const SizedBox(height: 16),
            _FormSection(
              title: 'Notes',
              child: TextFormField(
                controller: _notes,
                maxLines: 3,
                decoration: AppTheme.notesInputDecoration(
                  context,
                  hint: 'Optional notes',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormSection extends StatelessWidget {
  const _FormSection({required this.title, required this.child, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.appColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadii.panel),
        boxShadow: context.appColors.shadowCompact,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.headlineSmall),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: text.bodySmall?.copyWith(color: context.appColors.outline),
            ),
          ],
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
