import 'package:flutter/material.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/widgets/pill_badge.dart';
import 'package:pawpal/features/explore/domain/pet_service.dart';
import 'package:pawpal/features/explore/presentation/widgets/service_contact_actions.dart';

/// Text-only listing card (FR-EXP-11/12, STYLE.md §5/§6): category tag,
/// hours, name, address, description, contact actions (FR-EXP-13/14). No
/// images, ratings, verified badge or last-updated date (FR-EXP-12/19).
class ServiceCard extends StatelessWidget {
  const ServiceCard({super.key, required this.service, this.distanceKm});

  final PetService service;

  /// Distance from the chosen location (FR-EXP-09), when known.
  final double? distanceKm;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hours = service.hours;
    final description = service.description;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.appColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadii.panel),
        boxShadow: context.appColors.shadowCompact,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PillBadge(
                label: service.categoryName,
                background: context.appColors.tertiary,
                foreground: context.appColors.secondary,
                icon: Icons.local_offer_outlined,
              ),
              if (hours != null)
                PillBadge(
                  label: hours,
                  background: context.appColors.surfacePeach,
                  foreground: context.appColors.onSurface,
                  icon: Icons.schedule,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(service.name, style: text.headlineSmall),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.location_on_outlined,
                    size: 16, color: context.appColors.outline),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  distanceKm == null
                      ? service.address
                      : '${distanceKm!.toStringAsFixed(1)} km · ${service.address}',
                  style: text.bodyMedium?.copyWith(color: context.appColors.outline),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (description != null && description.isNotEmpty) ...[
            Text(
              description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(color: context.appColors.outline),
            ),
            const SizedBox(height: 14),
          ],
          ServiceContactActions(service: service),
        ],
      ),
    );
  }
}
