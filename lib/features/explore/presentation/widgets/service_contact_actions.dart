import 'package:flutter/material.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/explore/domain/pet_service.dart';
import 'package:pawpal/features/explore/domain/service_actions.dart';

/// Contact actions for a service listing (FR-EXP-13/14): Call, WhatsApp,
/// Website, Social, Directions — only the actions the listing actually
/// has data for are shown. Used identically by the list cards and the
/// map's tap-for-info sheet.
class ServiceContactActions extends StatelessWidget {
  const ServiceContactActions({super.key, required this.service});

  final PetService service;

  @override
  Widget build(BuildContext context) {
    final actions = availableActions(service);
    if (actions.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final action in actions)
          ActionChip(
            avatar: Icon(_icon(action), size: 16, color: AppColors.secondary),
            label: Text(action.label),
            labelStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.secondary,
            ),
            backgroundColor: AppColors.surfacePeach,
            side: BorderSide.none,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
            // Ghost-style pill per STYLE.md; vertical padding keeps the
            // tap target at the 48dp minimum.
            onPressed: () async {
              final opened = await launchServiceAction(service, action);
              if (!opened && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('No app found for that action.')),
                );
              }
            },
          ),
      ],
    );
  }

  static IconData _icon(ServiceAction action) => switch (action) {
        ServiceAction.call => Icons.call_outlined,
        ServiceAction.whatsapp => Icons.chat_outlined,
        ServiceAction.website => Icons.language,
        ServiceAction.social => Icons.tag,
        ServiceAction.directions => Icons.directions_outlined,
      };
}
