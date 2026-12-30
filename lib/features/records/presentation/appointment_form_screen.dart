import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/records/presentation/widgets/attachment_section.dart';
import 'package:pawpal/features/records/view_model/records_controller.dart';
import 'package:pawpal/features/schedule/data/pets_repository.dart';

/// Add/edit an appointment (FR-REC-01..03). FR-REC-11: no contact number,
/// no extra notes on this form. Reached from the Scheduler tab, which
/// surfaces appointments alongside care activities.
class AppointmentFormScreen extends ConsumerStatefulWidget {
  const AppointmentFormScreen({super.key, this.appointment});

  static const path = '/records/appointment';
  final Appointment? appointment;

  @override
  ConsumerState<AppointmentFormScreen> createState() =>
      _AppointmentFormScreenState();
}

class _AppointmentFormScreenState
    extends ConsumerState<AppointmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _clinic;
  late final TextEditingController _purpose;
  late DateTime _date;
  TimeOfDay? _time;
  late AppointmentStatus _status;
  String? _petId;

  bool get isEditing => widget.appointment != null;

  @override
  void initState() {
    super.initState();
    final a = widget.appointment;
    _clinic = TextEditingController(text: a?.clinicName ?? '');
    _purpose = TextEditingController(text: a?.purpose ?? '');
    _date = a?.appointmentDate ?? DateTime.now();
    _status = a?.status ?? AppointmentStatus.upcoming;
    _petId = a?.petId;
    if (a?.appointmentTime != null) {
      final parts = a!.appointmentTime!.split(':');
      _time = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    }
  }

  @override
  void dispose() {
    _clinic.dispose();
    _purpose.dispose();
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
          const SnackBar(content: Text('Choose a pet for this appointment.')));
      return;
    }
    setState(() => _saving = true);
    try {
      final controller = ref.read(recordsControllerProvider.notifier);
      final timeString = _time == null
          ? null
          : '${_time!.hour.toString().padLeft(2, '0')}:${_time!.minute.toString().padLeft(2, '0')}';
      final error = isEditing
          ? await controller.updateAppointment(widget.appointment!.copyWith(
              clinicName: _clinic.text.trim(),
              appointmentDate: _date,
              appointmentTime: timeString,
              purpose:
                  _purpose.text.trim().isEmpty ? null : _purpose.text.trim(),
              status: _status,
            ))
          : await controller.createAppointment(
              petId: _petId!,
              clinicName: _clinic.text.trim(),
              appointmentDate: _date,
              appointmentTime: timeString,
              purpose:
                  _purpose.text.trim().isEmpty ? null : _purpose.text.trim(),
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
        title: const Text('Delete this appointment?'),
        content: const Text(
            'This permanently deletes the appointment and its linked attachments and reminders. This cannot be undone.'),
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
          .deleteAppointment(widget.appointment!.id);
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
          title: Text(isEditing ? 'Edit Appointment' : 'New Appointment')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _clinic,
              decoration:
                  const InputDecoration(hintText: 'Veterinary clinic name'),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Clinic name is required'
                  : null,
            ),
            const SizedBox(height: 16),
            Text('For', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (pets.isEmpty)
              Text('No pets yet — add a pet from the Profile tab first.',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: context.appColors.outline))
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
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _date,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) setState(() => _date = picked);
                    },
                    icon: const Icon(Icons.calendar_month_outlined, size: 18),
                    label: Text(
                        '${_date.day}/${_date.month}/${_date.year}'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.appColors.onSurface,
                      side: BorderSide(color: context.appColors.tertiary),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showTimePicker(
                          context: context,
                          initialTime:
                              _time ?? const TimeOfDay(hour: 9, minute: 0));
                      if (picked != null) setState(() => _time = picked);
                    },
                    icon: const Icon(Icons.schedule_outlined, size: 18),
                    label: Text(_time == null
                        ? 'Time (optional)'
                        : _time!.format(context)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.appColors.onSurface,
                      side: BorderSide(color: context.appColors.tertiary),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _purpose,
              decoration: const InputDecoration(hintText: 'Purpose'),
            ),
            if (isEditing) ...[
              const SizedBox(height: 16),
              Text('Status', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final status in AppointmentStatus.values)
                    ChoiceChip(
                      label: Text(status.name[0].toUpperCase() +
                          status.name.substring(1)),
                      selected: _status == status,
                      onSelected: (_) => setState(() => _status = status),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              AttachmentSection(
                recordType: RecordType.appointment,
                recordId: widget.appointment!.id,
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: pets.isEmpty || _saving ? null : _save,
                child: Text(_saving
                    ? 'Saving...'
                    : (isEditing ? 'Save Changes' : 'Add Appointment')),
              ),
            ),
            if (isEditing) ...[
              const SizedBox(height: 12),
              Center(
                child: TextButton.icon(
                  onPressed: _saving ? null : _delete,
                  icon: Icon(Icons.delete_outline,
                      color: context.appColors.error, size: 20),
                  label: Text('Delete appointment',
                      style: TextStyle(color: context.appColors.error)),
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
