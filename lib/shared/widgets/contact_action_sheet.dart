import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/routes/app_router.dart';
import '../constants/social_share_templates.dart';

class ContactActionSheet {
  ContactActionSheet._();
  static Future<void> show(BuildContext context, {
    String? phone, String? email, String? website, required String shareText,
  }) async {
    await showModalBottomSheet<void>(
      context: context, showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Connect', style: Theme.of(sheetContext).textTheme.titleLarge),
            ListTile(
              leading: const Icon(Icons.chat_bubble_outline_rounded),
              title: const Text('Messages'),
              subtitle: const Text('Open your conversation inbox'),
              onTap: () { Navigator.pop(sheetContext); context.push(AppRoutes.messages); },
            ),
            if ((phone ?? '').trim().isNotEmpty)
              ListTile(leading: const Icon(Icons.call_outlined), title: const Text('Call'), onTap: () async {
                Navigator.pop(sheetContext); await launchUrl(Uri(scheme: 'tel', path: phone));
              }),
            if ((email ?? '').trim().isNotEmpty)
              ListTile(leading: const Icon(Icons.email_outlined), title: const Text('Email'), onTap: () async {
                Navigator.pop(sheetContext); await launchUrl(Uri(scheme: 'mailto', path: email));
              }),
            if ((website ?? '').trim().isNotEmpty)
              ListTile(leading: const Icon(Icons.language_outlined), title: const Text('Website'), onTap: () async {
                Navigator.pop(sheetContext);
                final value = website!.startsWith('http') ? website : 'https://$website';
                await launchUrl(Uri.parse(value), mode: LaunchMode.externalApplication);
              }),
            ListTile(leading: const Icon(Icons.copy_all_outlined), title: const Text('Copy share text'), onTap: () {
              Navigator.pop(sheetContext); copyShareText(context, text: shareText);
            }),
          ]),
          ),
        ),
      ),
    );
  }
}