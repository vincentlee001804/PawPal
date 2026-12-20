import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawpal/core/supabase_provider.dart';
import 'package:pawpal/core/theme/app_theme.dart';
import 'package:pawpal/features/auth/view_model/auth_controller.dart';

/// Owner account sheet opened from the Profile app bar (FR-AUTH-07).
/// Shows the signed-in owner's email and lets them update their display
/// name (which also feeds the Home greeting).
class AccountSheet extends ConsumerStatefulWidget {
  const AccountSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const AccountSheet(),
      );

  @override
  ConsumerState<AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends ConsumerState<AccountSheet> {
  late final TextEditingController _name;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final meta = ref.read(supabaseClientProvider)?.auth.currentUser?.userMetadata;
    final raw = meta?['display_name'] ?? meta?['full_name'];
    _name = TextEditingController(text: raw is String ? raw.trim() : '');
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final trimmed = _name.text.trim();
    if (trimmed.isEmpty || _saving) return;
    setState(() => _saving = true);
    final error = await ref.read(authControllerProvider.notifier).updateDisplayName(trimmed);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Display name updated'),
        backgroundColor: error == null ? null : context.appColors.errorStrong,
      ),
    );
    if (error == null) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(supabaseClientProvider)?.auth.currentUser;
    final email = user?.email ?? 'Not signed in';
    final currentName = _name.text.trim();
    final initial = currentName.isNotEmpty
        ? currentName[0].toUpperCase()
        : email.isNotEmpty
            ? email[0].toUpperCase()
            : '?';

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('My Account', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 16),
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: context.appColors.tertiary,
                  child: Text(
                    initial,
                    style: theme.textTheme.headlineMedium
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurface),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currentName.isEmpty ? 'Pet Parent' : currentName,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: context.appColors.outline),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Display name', style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(
              'Used in your Home greeting.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: context.appColors.outline),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _name,
              maxLength: 60,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'e.g. Vincent',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _saving || currentName.isEmpty ? null : _save,
              icon: _saving
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Theme.of(context).colorScheme.onPrimary),
                    )
                  : const Icon(Icons.check, size: 20),
              label: Text(_saving ? 'Saving...' : 'Save name'),
            ),
          ],
        ),
      ),
    );
  }
}
