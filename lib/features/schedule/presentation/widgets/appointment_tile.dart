import 'package:flutter/material.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/records/domain/record_models.dart';

/// Appointment status pill — same semantics as the schedule [StatusPill]:
/// colour is never the only cue, the label is always shown (FR-SCH-06).
class AppointmentStatusPill extends StatelessWidget {
  const AppointmentStatusPill({super.key, required this.status});

  final AppointmentStatus status;

  static String label(AppointmentStatus status) => switch (status) {
        AppointmentStatus.upcoming => 'Upcoming',
        AppointmentStatus.confirmed => 'Confirmed',
        AppointmentStatus.completed => 'Completed',
        AppointmentStatus.cancelled => 'Cancelled',
        AppointmentStatus.missed => 'Missed',
      };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      AppointmentStatus.upcoming => (AppColors.tertiary, AppColors.secondary),
      AppointmentStatus.confirmed => (const Color(0xFFE3EFE3), AppColors.success),
      AppointmentStatus.completed => (const Color(0xFFE3EFE3), AppColors.success),
      AppointmentStatus.cancelled => (AppColors.errorContainer, AppColors.error),
      AppointmentStatus.missed => (const Color(0xFFFBF0DC), AppColors.warning),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Text(
        label(status),
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: fg, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// One vet appointment in the Scheduler day list (FR-REC-02 surfaced in the
/// FR-SCH UI): time, clinic, purpose, status. Tapping opens the appointment
/// form for viewing/editing.
class AppointmentTile extends StatelessWidget {
  const AppointmentTile({
    super.key,
    required this.appointment,
    required this.onTap,
  });

  final Appointment appointment;
  final VoidCallback onTap;

  static String _timeLabel(Appointment a) {
    final anchor = a.reminderAnchor;
    final h = anchor.hour.toString().padLeft(2, '0');
    final m = anchor.minute.toString().padLeft(2, '0');
    return a.appointmentTime == null ? '$h:$m (est.)' : '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      // Horizontal insets come from the screen (PawPalScaffold 20) —
      // same alignment fix as OccurrenceTile.
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: ListTile(
        onTap: onTap,
        leading: const CircleAvatar(
          backgroundColor: AppColors.surfacePeach,
          child: Icon(Icons.medical_services_outlined,
              color: AppColors.secondary, size: 20),
        ),
        title: Text(appointment.clinicName, style: theme.textTheme.titleSmall),
        subtitle: Text(
          '${_timeLabel(appointment)} · Vet appointment'
          '${appointment.purpose != null ? '\n${appointment.purpose}' : ''}',
          style: theme.textTheme.bodySmall,
        ),
        isThreeLine: appointment.purpose != null,
        trailing: AppointmentStatusPill(status: appointment.status),
      ),
    );
  }
}
