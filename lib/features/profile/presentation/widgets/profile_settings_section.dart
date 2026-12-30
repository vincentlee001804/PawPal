import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pawpal/core/config/app_config.dart';
import 'package:pawpal/core/supabase_provider.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/core/theme/theme_controller.dart';
import 'package:pawpal/features/auth/presentation/widgets/account_sheet.dart';
import 'package:pawpal/features/auth/view_model/auth_controller.dart';
import 'package:pawpal/features/schedule/data/reminder_scheduler.dart';
import 'package:pawpal/features/schedule/presentation/notification_history_screen.dart';
import 'package:pawpal/features/schedule/presentation/widgets/reminder_actions.dart';

/// Owner account card, app settings, and disclaimer footer shown below the
/// pet grid on the Profile tab (FR-AUTH-07, FR-NOT-03, FR-NOT-05).
class ProfileSettingsSection extends ConsumerStatefulWidget {
  const ProfileSettingsSection({super.key});

  static const appVersion = '1.0.0';

  @override
  ConsumerState<ProfileSettingsSection> createState() =>
      _ProfileSettingsSectionState();
}

class _ProfileSettingsSectionState
    extends ConsumerState<ProfileSettingsSection> {
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    // Re-sync switch state when user returns from Android Settings after
    // manually granting or revoking notification permission.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (mounted) {
          ref
              .read(remindersEnabledProvider.notifier)
              .refreshFromSystemPermission();
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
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
    final remindersOn = ref.watch(remindersEnabledProvider).value ?? false;
    final themeMode = ref.watch(themeModeProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.settings_outlined,
                color: context.appColors.primary, size: 20),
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
                    backgroundColor: context.appColors.tertiary,
                    child: Text(
                      initial,
                      style: text.headlineSmall
                          ?.copyWith(color: Theme.of(context).colorScheme.onSurface),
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
                              ?.copyWith(color: context.appColors.outline),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right, color: context.appColors.outline),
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
                icon: Icons.dark_mode_outlined,
                title: 'Appearance',
                subtitle: 'App theme',
                trailing: Text(
                  switch (themeMode) {
                    ThemeMode.system => 'System',
                    ThemeMode.light => 'Light',
                    ThemeMode.dark => 'Dark',
                  },
                  style: text.bodySmall
                      ?.copyWith(color: context.appColors.outline),
                ),
                onTap: () => _showAppearanceSheet(context, ref),
              ),
              const Divider(height: 1, indent: 68),
              _SettingsRow(
                icon: remindersOn
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_off_outlined,
                title: 'Care reminders',
                subtitle: 'Local alerts for meals, walks & meds',
                trailing: Switch(
                  value: remindersOn,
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
                    Icon(Icons.chevron_right, color: context.appColors.outline),
                onTap: () => context.push(NotificationHistoryScreen.path),
              ),
              if (AppConfig.hasSupabase) ...[
                const Divider(height: 1, indent: 68),
                _SettingsRow(
                  icon: Icons.logout,
                  iconColor: context.appColors.onErrorContainer,
                  iconBackground: context.appColors.errorContainer,
                  title: 'Log out',
                  subtitle: 'Sign out of this device',
                  trailing:
                      Icon(Icons.chevron_right, color: context.appColors.outline),
                  onTap: () =>
                      ref.read(authControllerProvider.notifier).signOut(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            'PawPal v${ProfileSettingsSection.appVersion}\nOrganisational tool — not veterinary advice.',
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(
              color: context.appColors.outline,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  /// Light / Dark / System picker. The choice is device-scoped: it survives
  /// logout and is not part of the account-scoped offline cache.
  Future<void> _showAppearanceSheet(
      BuildContext context, WidgetRef ref) async {
    final current = ref.read(themeModeProvider);
    final choice = await showModalBottomSheet<ThemeMode>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Appearance',
                  style: Theme.of(sheetContext).textTheme.headlineSmall,
                ),
              ),
            ),
            for (final (mode, label, subtitle) in [
              (
                ThemeMode.system,
                'System',
                'Follows your phone settings',
              ),
              (ThemeMode.light, 'Light', 'Warm cream palette'),
              (ThemeMode.dark, 'Dark', 'Warm plum palette'),
            ])
              ListTile(
                leading: Icon(
                  switch (mode) {
                    ThemeMode.system => Icons.settings_suggest_outlined,
                    ThemeMode.light => Icons.light_mode_outlined,
                    ThemeMode.dark => Icons.dark_mode_outlined,
                  },
                  color: Theme.of(sheetContext).colorScheme.onSurface,
                ),
                title: Text(label),
                subtitle: Text(subtitle),
                trailing: mode == current
                    ? Icon(
                        Icons.check_circle,
                        color: Theme.of(sheetContext).colorScheme.primary,
                      )
                    : null,
                onTap: () => Navigator.pop(sheetContext, mode),
              ),
          ],
        ),
      ),
    );
    if (choice != null) {
      await ref.read(themeModeProvider.notifier).setMode(choice);
    }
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
        boxShadow: context.appColors.shadowCompact,
      ),
      child: Material(
        color: context.appColors.surfaceCard,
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
    this.iconColor,
    this.iconBackground,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? iconBackground;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.panel)),
      leading: CircleAvatar(
        radius: 20,
        backgroundColor:
            iconBackground ?? context.appColors.surfacePeach,
        child: Icon(icon, size: 20, color: iconColor ?? context.appColors.secondary),
      ),
      title: Text(title, style: text.titleSmall),
      subtitle: Text(
        subtitle,
        style: text.bodySmall?.copyWith(color: context.appColors.outline),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
