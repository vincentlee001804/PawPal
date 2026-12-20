import 'package:flutter/material.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/explore/domain/pet_service.dart';
import 'package:pawpal/features/explore/domain/service_actions.dart';

/// Contact actions for a service listing (FR-EXP-13/14): Call, WhatsApp,
/// Website, Social, Directions — only the actions the listing actually
/// has data for are shown. Laid out as equal-width vertical icon-over-label
/// buttons below a divider so they stay on one row. Used identically by
/// the list cards and the map's tap-for-info sheet.
class ServiceContactActions extends StatelessWidget {
  const ServiceContactActions({super.key, required this.service});

  final PetService service;

  @override
  Widget build(BuildContext context) {
    final actions = availableActions(service);
    if (actions.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        Divider(
          height: 1,
          color: context.appColors.outlineVariant.withValues(alpha: 0.6),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: _ActionButton(
                  action: actions[i],
                  onTap: () => _launch(context, actions[i]),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Future<void> _launch(BuildContext context, ServiceAction action) async {
    final opened = await launchServiceAction(service, action);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No app found for that action.')),
      );
    }
  }

  static IconData _icon(ServiceAction action) => switch (action) {
        ServiceAction.call => Icons.call_outlined,
        ServiceAction.whatsapp => Icons.chat_outlined,
        ServiceAction.website => Icons.language,
        ServiceAction.social => Icons.tag,
        ServiceAction.directions => Icons.directions_outlined,
      };
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.action, required this.onTap});

  final ServiceAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDirections = action == ServiceAction.directions;
    return Semantics(
      button: true,
      label: action.label,
      child: Material(
        color: isDirections ? context.appColors.tertiary : context.appColors.surfacePeach.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDirections ? context.appColors.tertiary : context.appColors.surfacePeach,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  ServiceContactActions._icon(action),
                  size: 19,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                const SizedBox(height: 3),
                Text(
                  action.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
