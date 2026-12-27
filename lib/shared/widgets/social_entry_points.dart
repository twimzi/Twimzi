import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../config/routes/app_router.dart';

class SocialEntryPoints extends StatelessWidget {
  const SocialEntryPoints({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      _Entry(icon: Icons.chat_bubble_outline_rounded, label: 'Messages',
          onTap: () => context.push(AppRoutes.messages)),
      _Entry(icon: Icons.bookmark_border_rounded, label: 'Saved',
          onTap: () => context.push(AppRoutes.saved)),
      _Entry(icon: Icons.notifications_none_rounded, label: 'Notifications',
          onTap: () => context.push(AppRoutes.notifications)),
    ];
    return compact
        ? Wrap(spacing: 8, runSpacing: 8, children: items)
        : Column(children: items);
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ActionChip(
        avatar: Icon(icon, size: 18),
        label: Text(label),
        tooltip: 'Open $label',
        onPressed: onTap,
      );
}
