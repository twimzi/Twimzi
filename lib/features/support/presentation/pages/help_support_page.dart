import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpSupportPage extends StatelessWidget {
  const HelpSupportPage({super.key});

  static const _faqs = <(String, String)>[
    ('How do I get my business verified?',
      'Open your business profile and complete the verification information requested by Twimzi. Verification is reviewed by the Twimzi team.'),
    ('How do I add products or services?',
      'Open your Business area, select the business you manage, and use the product or service management actions.'),
    ('How do I publish a business post or story?',
      'Open Community and choose Create Post or Add Story. Select the business you want to publish under.'),
    ('How can I update my profile?',
      'Open My Profile and select Edit Profile to update your personal information.'),
  ];

  Future<void> _contactSupport() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@twimzi.com',
      queryParameters: {'subject': 'Twimzi app support request'},
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.support_agent_rounded, size: 34),
                  const SizedBox(height: 10),
                  Text('How can we help?', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 6),
                  const Text('Browse common questions or contact the Twimzi support team.'),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _contactSupport,
                    icon: const Icon(Icons.email_outlined),
                    label: const Text('Contact Support'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('Frequently asked questions',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ..._faqs.map((faq) => Card(
            child: ExpansionTile(
              title: Text(faq.$1, style: const TextStyle(fontWeight: FontWeight.w600)),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [Align(alignment: Alignment.centerLeft, child: Text(faq.$2))],
            ),
          )),
          const SizedBox(height: 12),
          const Text(
            'For account-specific or verification issues, include the business name and relevant reference number in your email. Never send your password or one-time verification code.',
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }
}
