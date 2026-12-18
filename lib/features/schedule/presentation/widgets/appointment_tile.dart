import 'package:flutter/material.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/widgets/pill_badge.dart';
import 'package:pawpal/core/widgets/pressable_scale.dart';
import 'package:pawpal/features/profile/domain/pet_model.dart';
import 'package:pawpal/features/records/domain/record_models.dart';
import 'package:pawpal/features/schedule/presentation/widgets/pet_identity.dart';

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
    final (bg, fg, icon) = switch (status) {
      AppointmentStatus.upcoming => (
        AppColors.tertiary,
        AppColors.secondary,
        Icons.schedule,
      ),
      AppointmentStatus.confirmed => (
        AppColors.successContainer,
        AppColors.successStrong,
        Icons.check_circle_outline,
      ),
      AppointmentStatus.completed => (
        AppColors.successContainer,
        AppColors.successStrong,
        Icons.check_circle,
      ),
      AppointmentStatus.cancelled => (
        AppColors.errorContainer,
        AppColors.errorStrong,
        Icons.cancel_outlined,
      ),
      AppointmentStatus.missed => (
        AppColors.warningContainer,
        AppColors.warningStrong,
        Icons.error_outline,
      ),
    };
    return PillBadge(
      label: label(status),
      background: bg,
      foreground: fg,
      icon: icon,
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
    this.pet,
  });

  final Appointment appointment;
  final VoidCallback onTap;
  final Pet? pet;

  static String _timeLabel(Appointment a) {
    final anchor = a.reminderAnchor;
    final h = anchor.hour.toString().padLeft(2, '0');
    final m = anchor.minute.toString().padLeft(2, '0');
    return a.appointmentTime == null ? '$h:$m (est.)' : '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PressableScale(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(AppRadii.panel),
          boxShadow: AppShadows.compact,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.panel),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppRadii.panel),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const CircleAvatar(
                          radius: 20,
                          backgroundColor: AppColors.surfacePeach,
                          child: Icon(
                            Icons.medical_services_outlined,
                            color: AppColors.secondary,
                            size: 20,
                          ),
                        ),
                        if (pet != null)
                          Positioned(
                            right: -4,
                            bottom: -4,
                            child: PetIdentityBadge(pet: pet!),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  appointment.clinicName,
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                              const SizedBox(width: 8),
                              AppointmentStatusPill(status: appointment.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${_timeLabel(appointment)} · Vet appointment'
                            '${appointment.purpose != null ? '\n${appointment.purpose}' : ''}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.outline,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
