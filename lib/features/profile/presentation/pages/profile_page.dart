import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../business/presentation/pages/business_page.dart';
import '../providers/profile_provider.dart';
import '../../../home/presentation/pages/twimzi_hub_pages.dart';
import 'change_password_page.dart';
import 'edit_profile_page.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Profile'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(icon: Icon(Icons.person_outline_rounded), text: 'Profile'),
              Tab(icon: Icon(Icons.manage_accounts_outlined), text: 'Account'),
              Tab(icon: Icon(Icons.storefront_outlined), text: 'Businesses'),
            ],
          ),
        ),
        body: profile.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Your profile could not be loaded: $error', textAlign: TextAlign.center),
          )),
          data: (user) {
            if (user == null) return const Center(child: Text('Profile not found.'));
            return TabBarView(children: [
              RefreshIndicator(
                onRefresh: () => ref.read(profileProvider.notifier).refreshProfile(),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Center(child: CircleAvatar(
                      radius: 48,
                      backgroundImage: user.profilePhotoUrl?.isNotEmpty == true
                        ? NetworkImage(user.profilePhotoUrl!) : null,
                      child: user.profilePhotoUrl?.isNotEmpty == true
                        ? null : const Icon(Icons.person_outline_rounded, size: 48),
                    )),
                    const SizedBox(height: 14),
                    Center(child: Text(user.fullName ?? 'Your name',
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center)),
                    const SizedBox(height: 5),
                    Center(child: Text(user.email ?? '',
                      style: Theme.of(context).textTheme.bodyMedium)),
                    const SizedBox(height: 8),
                    Center(child: Chip(
                      avatar: Icon(user.isVerified ? Icons.verified : Icons.verified_outlined,
                        size: 17, color: user.isVerified ? Colors.green : null),
                      label: Text(user.isVerified ? 'Verified account' : 'Account not verified'),
                    )),
                    const SizedBox(height: 20),
                    _ProfileInfoTile(icon: Icons.alternate_email, label: 'Username', value: user.username),
                    _ProfileInfoTile(icon: Icons.phone_outlined, label: 'Phone', value: user.phone),
                    _ProfileInfoTile(icon: Icons.person_search_outlined, label: 'Gender', value: user.gender),
                    _ProfileInfoTile(icon: Icons.cake_outlined, label: 'Date of birth',
                      value: user.dateOfBirth == null ? null : MaterialLocalizations.of(context).formatMediumDate(user.dateOfBirth!)),
                    _ProfileInfoTile(icon: Icons.info_outline, label: 'About', value: user.bio),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => const EditProfilePage())),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit profile'),
                    ),
                  ],
                ),
              ),
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _ProfileAction(
                    icon: Icons.edit_outlined,
                    title: 'Edit personal information',
                    subtitle: 'Name, username, phone, photo and bio',
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const EditProfilePage())),
                  ),
                  _ProfileAction(
                    icon: Icons.lock_outline_rounded,
                    title: 'Change password',
                    subtitle: 'Update your sign-in password',
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const ChangePasswordPage())),
                  ),
                  _ProfileAction(
                    icon: Icons.notifications_outlined,
                    title: 'Notifications',
                    subtitle: 'Read and manage your alerts',
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const HubNotificationsPage())),
                  ),
                  _ProfileAction(
                    icon: Icons.tune_rounded,
                    title: 'Privacy and preferences',
                    subtitle: 'Manage notification and privacy preferences',
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const HubSettingsPage())),
                  ),
                  const SizedBox(height: 18),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Log out?'),
                          content: const Text('You will need to sign in again to access your account.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(dialogContext, false),
                              child: const Text('Cancel')),
                            FilledButton(onPressed: () => Navigator.pop(dialogContext, true),
                              child: const Text('Log out')),
                          ],
                        ),
                      );
                      if (confirm != true) return;
                      await ref.read(authProvider.notifier).signOut();
                      if (context.mounted) context.go('/login');
                    },
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Log out'),
                  ),
                ],
              ),
              const BusinessPage(),
            ]);
          },
        ),
      ),
    );
  }
}

class _ProfileInfoTile extends StatelessWidget {
  const _ProfileInfoTile({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String? value;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: Icon(icon),
      title: Text(label, style: Theme.of(context).textTheme.labelMedium),
      subtitle: Text(value?.isNotEmpty == true ? value! : 'Not added'),
    ),
  );
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      leading: Icon(icon),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    ),
  );
}
