import 'package:flutter/material.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/explore/domain/pet_service.dart';
import 'package:pawpal/features/explore/presentation/widgets/service_contact_actions.dart';

/// Text-only listing card (FR-EXP-11/12, STYLE.md §5/§6): category tag,
/// hours, name, address, contact actions (FR-EXP-13/14). No images,
/// ratings, verified badge or last-updated date (FR-EXP-12/19).
class ServiceCard extends StatelessWidget {
  const ServiceCard({super.key, required this.service, this.distanceKm});

  final PetService service;

  /// Distance from the chosen location (FR-EXP-09), when known.
  final double? distanceKm;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hours = service.hours;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Pill(
                label: service.categoryName,
                background: AppColors.tertiary,
                foreground: AppColors.secondary,
              ),
              if (hours != null)
                _Pill(
                  label: hours,
                  background: AppColors.surfacePeach,
                  foreground: AppColors.onSurface,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(service.name, style: text.headlineSmall),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.location_on_outlined,
                    size: 16, color: AppColors.outline),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  distanceKm == null
                      ? service.address
                      : '${distanceKm!.toStringAsFixed(1)} km · ${service.address}',
                  style: text.bodyMedium?.copyWith(color: AppColors.outline),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ServiceContactActions(service: service),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Text(
        label,
        style: Theme.of(context)
            .textTheme
            .labelMedium
            ?.copyWith(color: foreground),
      ),
    );
  }
}
