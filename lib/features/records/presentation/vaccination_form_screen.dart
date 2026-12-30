import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/records/presentation/widgets/attachment_section.dart';
import 'package:pawpal/features/records/view_model/records_controller.dart';
import 'package:pawpal/features/schedule/data/pets_repository.dart';

/// Add/edit a vaccination record (FR-REC-07..10). FR-REC-11: no clinic name,
/// no extra notes on this form.
class VaccinationFormScreen extends ConsumerStatefulWidget {
  const VaccinationFormScreen({super.key, this.record, this.initialPetId});

  static const path = '/records/vaccination';
  final VaccinationRecord? record;

  /// Pre-selects the pet when adding a record from a pet's detail page.
  final String? initialPetId;

  @override
  ConsumerState<VaccinationFormScreen> createState() =>
      _VaccinationFormScreenState();
}

class _VaccinationFormScreenState extends ConsumerState<VaccinationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _vaccine;
  late DateTime _vaccinationDate;
  DateTime? _nextDate;
  late bool _reminderEnabled;
  late int _offsetDays;
  String? _petId;

  bool get isEditing => widget.record != null;

  @override
  void initState() {
    super.initState();
    final v = widget.record;
    _vaccine = TextEditingController(text: v?.vaccineName ?? '');
    _vaccinationDate = v?.vaccinationDate ?? DateTime.now();
    _nextDate = v?.nextVaccinationDate;
    _reminderEnabled = v?.reminderEnabled ?? true;
    _offsetDays = v?.reminderOffsetDays ?? 7;
    _petId = v?.petId ?? widget.initialPetId;
  }

  @override
  void dispose() {
    _vaccine.dispose();
    super.dispose();
  }

  void _showError(String? message) {
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    if (_petId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a pet for this record.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final controller = ref.read(recordsControllerProvider.notifier);
      final error = isEditing
          ? await controller.updateVaccination(
              widget.record!.copyWith(
                vaccineName: _vaccine.text.trim(),
                vaccinationDate: _vaccinationDate,
                nextVaccinationDate: _nextDate,
                clearNextDate: _nextDate == null,
                reminderEnabled: _reminderEnabled,
                reminderOffsetDays: _offsetDays,
              ),
            )
          : await controller.createVaccination(
              VaccinationRecord(
                id: '',
                ownerId: '',
                petId: _petId!,
                vaccineName: _vaccine.text.trim(),
                vaccinationDate: _vaccinationDate,
                nextVaccinationDate: _nextDate,
                reminderEnabled: _reminderEnabled,
                reminderOffsetDays: _offsetDays,
              ),
            );
      _showError(error);
      if (error == null && mounted) context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (_saving) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this record?'),
        content: const Text(
            'This permanently deletes the vaccination record and its linked attachments and reminders. This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: dialogContext.appColors.errorStrong,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    try {
      final error = await ref
          .read(recordsControllerProvider.notifier)
          .deleteVaccination(widget.record!.id);
      _showError(error);
      if (error == null && mounted) context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pets = ref.watch(petsProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Vaccination' : 'New Vaccination'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _vaccine,
              decoration: const InputDecoration(hintText: 'Vaccine name'),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Vaccine name is required'
                  : null,
            ),
            const SizedBox(height: 16),
            Text('For', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (pets.isEmpty)
              Text(
                'No pets yet — add a pet from the Profile tab first.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: context.appColors.outline,
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final pet in pets)
                    ChoiceChip(
                      label: Text(pet.name),
                      selected: _petId == pet.id,
                      onSelected: (_) => setState(() => _petId = pet.id),
                    ),
                ],
              ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _vaccinationDate,
                  firstDate: DateTime(2015),
                  lastDate: DateTime(2035),
                );
                if (picked != null) {
                  setState(() => _vaccinationDate = picked);
                }
              },
              icon: const Icon(Icons.vaccines, size: 18),
              label: Text(
                'Vaccinated on ${_vaccinationDate.day}/${_vaccinationDate.month}/${_vaccinationDate.year}',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.appColors.onSurface,
                side: BorderSide(color: context.appColors.tertiary),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _nextDate ?? DateTime.now(),
                  firstDate: DateTime(2015),
                  lastDate: DateTime(2035),
                );
                if (picked != null) setState(() => _nextDate = picked);
              },
              icon: const Icon(Icons.event_repeat, size: 18),
              label: Text(
                _nextDate == null
                    ? 'Next vaccination date (optional)'
                    : 'Next: ${_nextDate!.day}/${_nextDate!.month}/${_nextDate!.year}',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.appColors.onSurface,
                side: BorderSide(color: context.appColors.tertiary),
              ),
            ),
            if (_nextDate != null) ...[
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Remind me'),
                subtitle: const Text(
                  'A local reminder before the next vaccination (FR-REC-09)',
                ),
                value: _reminderEnabled,
                activeThumbColor: context.appColors.primary,
                onChanged: (v) => setState(() => _reminderEnabled = v),
              ),
              if (_reminderEnabled) ...[
                const SizedBox(height: 4),
                Text('Remind', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (days, label) in [
                      (7, '7 days before'),
                      (3, '3 days before'),
                      (1, '1 day before'),
                      (0, 'On the date'),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: _offsetDays == days,
                        onSelected: (_) => setState(() => _offsetDays = days),
                      ),
                  ],
                ),
              ],
            ],
            if (isEditing) ...[
              const SizedBox(height: 16),
              AttachmentSection(
                recordType: RecordType.vaccination,
                recordId: widget.record!.id,
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: pets.isEmpty || _saving ? null : _save,
                child: Text(_saving
                    ? 'Saving...'
                    : (isEditing ? 'Save Changes' : 'Add Vaccination')),
              ),
            ),
            if (isEditing) ...[
              const SizedBox(height: 12),
              Center(
                child: TextButton.icon(
                  onPressed: _saving ? null : _delete,
                  icon: Icon(
                    Icons.delete_outline,
                    color: context.appColors.error,
                    size: 20,
                  ),
                  label: Text(
                    'Delete record',
                    style: TextStyle(color: context.appColors.error),
                  ),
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
