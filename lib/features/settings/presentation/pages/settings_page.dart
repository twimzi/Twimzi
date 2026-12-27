import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../config/routes/app_router.dart';
import '../../../../core/constants/app_strings.dart';
import 'package:package_info_plus/package_info_plus.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out of Twimzi?'),
        content: const Text('You can sign in again anytime.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Log out')),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(authProvider.notifier).signOut();
    if (context.mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsSection(title: 'Account', children: [
            _SettingsTile(
              icon: Icons.person_outline_rounded,
              title: 'Account information',
              subtitle: 'View and update your profile',
              onTap: () => context.push('/profile'),
            ),
            _SettingsTile(
              icon: Icons.lock_outline_rounded,
              title: 'Security & password',
              subtitle: 'Change your password',
              onTap: () => context.push('/change-password'),
            ),
          ]),
          const SizedBox(height: 18),
          _SettingsSection(title: 'Activity', children: [
            _SettingsTile(
              icon: Icons.notifications_none_rounded,
              title: 'Notifications',
              subtitle: 'View business and community updates',
              onTap: () => context.push('/notifications'),
            ),
            _SettingsTile(
              icon: Icons.bookmark_border_rounded,
              title: 'Saved items',
              subtitle: 'Businesses, products and services',
              onTap: () => context.push('/saved'),
            ),
          ]),
          const SizedBox(height: 18),
          _SettingsSection(title: 'Support', children: [
            _SettingsTile(
              icon: Icons.help_outline_rounded,
              title: 'Help & Support',
              subtitle: 'FAQs and contact the Twimzi team',
              onTap: () => context.push('/help-support'),
            ),
          ]),
          const SizedBox(height: 18),
          _SettingsSection(title: 'Legal', children: [
            _SettingsTile(
              icon: Icons.gavel_outlined,
              title: AppStrings.text('legal_title'),
              subtitle: 'Review available policy documents and outstanding approvals',
              onTap: () => context.push(AppRoutes.legal),
            ),
          ]),
          const SizedBox(height: 18),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snapshot) {
              final info = snapshot.data;
              if (info == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: Text('${AppStrings.text('app_version')}: ${info.version} (${info.buildNumber})'),
                ),
              );
            },
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout_rounded, color: Colors.red),
              title: const Text('Log out', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
              onTap: () => _logout(context, ref),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      ),
      Card(child: Column(children: children)),
    ],
  );
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: onTap,
  );
}
