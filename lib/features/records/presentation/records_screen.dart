import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/records/presentation/appointment_form_screen.dart';
import 'package:pawpal/features/records/presentation/vaccination_form_screen.dart';
import 'package:pawpal/features/records/view_model/records_controller.dart';
import 'package:pawpal/features/schedule/data/pets_repository.dart';

/// Medical records: appointments + vaccinations (FR-REC-01..11).
/// Entry point until #12 wires the in-profile button.
class RecordsScreen extends ConsumerStatefulWidget {
  const RecordsScreen({super.key});

  static const path = '/records';

  @override
  ConsumerState<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends ConsumerState<RecordsScreen> {
  int _tab = 0; // 0 = appointments, 1 = vaccinations
  String? _petFilterId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(recordsControllerProvider);
    final pets = ref.watch(petsProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Medical Records')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push(
            _tab == 0 ? AppointmentFormScreen.path : VaccinationFormScreen.path),
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(recordsControllerProvider.notifier).refresh(),
        child: state.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Could not load records: $e')),
          data: (records) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Appointments')),
                    ButtonSegment(value: 1, label: Text('Vaccinations')),
                  ],
                  selected: {_tab},
                  onSelectionChanged: (s) => setState(() => _tab = s.first),
                ),
              ),
              if (pets.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: const Text('All Pets'),
                            selected: _petFilterId == null,
                            onSelected: (_) =>
                                setState(() => _petFilterId = null),
                          ),
                        ),
                        for (final pet in pets)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(pet.name),
                              selected: _petFilterId == pet.id,
                              onSelected: (_) =>
                                  setState(() => _petFilterId = pet.id),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              if (_tab == 0)
                ..._appointmentList(records.appointments, theme)
              else
                ..._vaccinationList(records.vaccinations, theme),
              const SizedBox(height: 96),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _appointmentList(
      List<Appointment> appointments, ThemeData theme) {
    final filtered = _petFilterId == null
        ? appointments
        : appointments.where((a) => a.petId == _petFilterId).toList();
    if (filtered.isEmpty) return [_empty(theme, 'No appointments yet.')];
    return [
      for (final a in filtered)
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppColors.surfacePeach,
              child: Icon(Icons.medical_services_outlined,
                  color: AppColors.secondary, size: 20),
            ),
            title: Text(a.clinicName, style: theme.textTheme.titleSmall),
            subtitle: Text(
              '${a.appointmentDate.day}/${a.appointmentDate.month}/${a.appointmentDate.year}'
              '${a.appointmentTime != null ? ' · ${a.appointmentTime}' : ''}'
              '${a.purpose != null ? '\n${a.purpose}' : ''}',
              style: theme.textTheme.bodySmall,
            ),
            isThreeLine: a.purpose != null,
            trailing: _AppointmentStatusPill(status: a.status),
            onTap: () => context.push(AppointmentFormScreen.path,
                extra: a),
          ),
        ),
      _loadMore(theme, () => ref
          .read(recordsControllerProvider.notifier)
          .loadMoreAppointments()),
    ];
  }

  List<Widget> _vaccinationList(
      List<VaccinationRecord> records, ThemeData theme) {
    final filtered = _petFilterId == null
        ? records
        : records.where((v) => v.petId == _petFilterId).toList();
    if (filtered.isEmpty) return [_empty(theme, 'No vaccinations yet.')];
    return [
      for (final v in filtered)
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppColors.surfacePeach,
              child:
                  Icon(Icons.vaccines, color: AppColors.secondary, size: 20),
            ),
            title: Text(v.vaccineName, style: theme.textTheme.titleSmall),
            subtitle: Text(
              'Given ${_dateLabel(v.vaccinationDate)}'
              '${v.nextVaccinationDate != null ? '\nNext: ${_dateLabel(v.nextVaccinationDate!)}' : ''}',
              style: theme.textTheme.bodySmall,
            ),
            isThreeLine: v.nextVaccinationDate != null,
            trailing: v.reminderEnabled && v.nextVaccinationDate != null
                ? const Icon(Icons.notifications_active_outlined,
                    size: 18, color: AppColors.primary)
                : null,
            onTap: () =>
                context.push(VaccinationFormScreen.path, extra: v),
          ),
        ),
      _loadMore(theme, () => ref
          .read(recordsControllerProvider.notifier)
          .loadMoreVaccinations()),
    ];
  }

  Widget _loadMore(ThemeData theme, Future<void> Function() onPressed) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: TextButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.expand_more, size: 18),
            label: const Text('Load older records'),
          ),
        ),
      );

  Widget _empty(ThemeData theme, String message) => Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          '$message\nTap + to add one.',
          style:
              theme.textTheme.bodyLarge?.copyWith(color: AppColors.outline),
          textAlign: TextAlign.center,
        ),
      );

  static String _dateLabel(DateTime d) => '${d.day}/${d.month}/${d.year}';
}

class _AppointmentStatusPill extends StatelessWidget {
  const _AppointmentStatusPill({required this.status});
  final AppointmentStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      AppointmentStatus.upcoming => (AppColors.tertiary, AppColors.secondary),
      AppointmentStatus.confirmed => (const Color(0xFFE3EFE3), AppColors.success),
      AppointmentStatus.completed => (const Color(0xFFE3EFE3), AppColors.success),
      AppointmentStatus.cancelled => (AppColors.errorContainer, AppColors.error),
      AppointmentStatus.missed => (const Color(0xFFFBF0DC), AppColors.warning),
    };
    final label = switch (status) {
      AppointmentStatus.upcoming => 'Upcoming',
      AppointmentStatus.confirmed => 'Confirmed',
      AppointmentStatus.completed => 'Completed',
      AppointmentStatus.cancelled => 'Cancelled',
      AppointmentStatus.missed => 'Missed',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: bg, borderRadius: BorderRadius.circular(9999)),
      child: Text(label,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: fg, fontWeight: FontWeight.w700)),
    );
  }
}
