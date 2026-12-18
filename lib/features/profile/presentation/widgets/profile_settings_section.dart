import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/config/app_config.dart';
import 'package:pawpal/core/supabase_provider.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/auth/presentation/widgets/account_sheet.dart';
import 'package:pawpal/features/auth/view_model/auth_controller.dart';
import 'package:pawpal/features/schedule/data/reminder_scheduler.dart';
import 'package:pawpal/features/schedule/presentation/notification_history_screen.dart';
import 'package:pawpal/features/schedule/presentation/widgets/reminder_actions.dart';

/// Owner account card, app settings, and disclaimer footer shown below the
/// pet grid on the Profile tab (FR-AUTH-07, FR-NOT-03, FR-NOT-05).
class ProfileSettingsSection extends ConsumerWidget {
  const ProfileSettingsSection({super.key});

  static const appVersion = '1.0.0';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final user = ref.watch(supabaseClientProvider)?.auth.currentUser;
    final meta = user?.userMetadata;
    final rawName = meta?['display_name'] ?? meta?['full_name'];
    final name = rawName is String ? rawName.trim() : '';
    final email = user?.email;
    final displayName = name.isEmpty ? 'Pet Parent' : name;
    final initial = name.isNotEmpty
        ? name[0].toUpperCase()
        : (email?.isNotEmpty == true ? email![0].toUpperCase() : '?');
    final remindersOn = ref.watch(remindersEnabledProvider).value ?? true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.settings_outlined,
                color: AppColors.primary, size: 20),
            const SizedBox(width: 8),
            Text('Account & Settings', style: text.headlineSmall),
          ],
        ),
        const SizedBox(height: 12),
        _Card(
          child: InkWell(
            onTap: () => AccountSheet.show(context),
            borderRadius: BorderRadius.circular(AppRadii.panel),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.tertiary,
                    child: Text(
                      initial,
                      style: text.headlineSmall
                          ?.copyWith(color: AppColors.secondary),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: text.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          email ?? 'Tap to manage your profile',
                          style: text.bodySmall
                              ?.copyWith(color: AppColors.outline),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right, color: AppColors.outline),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _Card(
          child: Column(
            children: [
              _SettingsRow(
                icon: remindersOn
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_off_outlined,
                title: 'Care reminders',
                subtitle: 'Local alerts for meals, walks & meds',
                trailing: Switch(
                  value: remindersOn,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.primaryStrong,
                  onChanged: (value) => setCareRemindersEnabled(
                    context,
                    ref,
                    enabled: value,
                  ),
                ),
                onTap: () => setCareRemindersEnabled(
                  context,
                  ref,
                  enabled: !remindersOn,
                ),
              ),
              const Divider(height: 1, indent: 68),
              _SettingsRow(
                icon: Icons.history,
                title: 'Notification history',
                subtitle: 'Reminders from the last 30 days',
                trailing:
                    const Icon(Icons.chevron_right, color: AppColors.outline),
                onTap: () => context.push(NotificationHistoryScreen.path),
              ),
              if (AppConfig.hasSupabase) ...[
                const Divider(height: 1, indent: 68),
                _SettingsRow(
                  icon: Icons.logout,
                  iconColor: AppColors.errorStrong,
                  iconBackground: AppColors.errorContainer,
                  title: 'Log out',
                  subtitle: 'Sign out of this device',
                  trailing:
                      const Icon(Icons.chevron_right, color: AppColors.outline),
                  onTap: () =>
                      ref.read(authControllerProvider.notifier).signOut(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'PawPal v$appVersion\nOrganisational tool — not veterinary advice.',
          textAlign: TextAlign.center,
          style: text.bodySmall?.copyWith(
            color: AppColors.outline,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.panel),
        boxShadow: AppShadows.compact,
      ),
      child: Material(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadii.panel),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
    this.iconColor = AppColors.secondary,
    this.iconBackground = AppColors.surfacePeach,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback onTap;
  final Color iconColor;
  final Color iconBackground;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.panel)),
      leading: CircleAvatar(
        radius: 20,
        backgroundColor: iconBackground,
        child: Icon(icon, size: 20, color: iconColor),
      ),
      title: Text(title, style: text.titleSmall),
      subtitle: Text(
        subtitle,
        style: text.bodySmall?.copyWith(color: AppColors.outline),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
