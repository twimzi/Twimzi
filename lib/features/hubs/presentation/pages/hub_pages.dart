import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/hub_metadata.dart';

class ExploreHubPage extends StatelessWidget {
  const ExploreHubPage({super.key});

  @override
  Widget build(BuildContext context) => HubLandingPage(
        metadata: HubMetadata.explore,
        sections: const [
          HubLink(
            title: 'Businesses',
            description: 'Discover local businesses and their profiles.',
            icon: Icons.storefront_outlined,
            route: '/businesses',
          ),
          HubLink(
            title: 'Products',
            description: 'Browse products listed by businesses.',
            icon: Icons.inventory_2_outlined,
            route: '/products',
          ),
          HubLink(
            title: 'Services',
            description: 'Find services and service providers.',
            icon: Icons.handyman_outlined,
            route: '/my-services',
          ),
          HubLink(
            title: 'Offers',
            description: 'See current offers from businesses.',
            icon: Icons.local_offer_outlined,
            route: '/offers',
          ),
          HubLink(
            title: 'Search',
            description: 'Search businesses, products and services.',
            icon: Icons.search_rounded,
            route: '/home',
          ),
        ],
      );
}

class B2BHubPage extends StatelessWidget {
  const B2BHubPage({super.key});

  @override
  Widget build(BuildContext context) => HubLandingPage(
        metadata: HubMetadata.b2b,
        sections: const [
          HubLink(
            title: 'Business directory',
            description: 'Find businesses and potential partners.',
            icon: Icons.business_outlined,
            route: '/businesses',
          ),
          HubLink(
            title: 'Products catalogue',
            description: 'Explore products published by businesses.',
            icon: Icons.category_outlined,
            route: '/products',
          ),
          HubLink(
            title: 'Services',
            description: 'Explore available business services.',
            icon: Icons.handyman_outlined,
            route: '/my-services',
          ),
          HubLink(
            title: 'Register a business',
            description: 'Create your business presence on Twimzi.',
            icon: Icons.add_business_outlined,
            route: '/business/register',
          ),
        ],
      );
}

class BlogNewsHubPage extends StatelessWidget {
  const BlogNewsHubPage({super.key});

  @override
  Widget build(BuildContext context) => HubLandingPage(
        metadata: HubMetadata.blogNews,
        sections: const [
          HubNotice(
            title: 'Editorial updates are coming',
            description:
                'News articles and blog posts will appear here when the '
                'editorial feed is connected. No sample or fabricated stories '
                'are displayed.',
          ),
          HubLink(
            title: 'Community updates',
            description: 'Read updates shared by businesses on Twimzi.',
            icon: Icons.forum_outlined,
            route: '/community',
          ),
        ],
      );
}

class AboutHubPage extends StatelessWidget {
  const AboutHubPage({super.key});

  @override
  Widget build(BuildContext context) => HubLandingPage(
        metadata: HubMetadata.about,
        sections: const [
          HubNotice(
            title: 'Digital tools for local business',
            description:
                'Twimzi brings business discovery, products, services, offers '
                'and community updates together in one place.',
          ),
          HubLink(
            title: 'Help & Support',
            description: 'Get help using Twimzi.',
            icon: Icons.support_agent_outlined,
            route: '/help-support',
          ),
        ],
      );
}

class LegalHubPage extends StatelessWidget {
  const LegalHubPage({super.key});

  @override
  Widget build(BuildContext context) => HubLandingPage(
        metadata: HubMetadata.legal,
        sections: const [
          HubNotice(
            title: 'Legal information',
            description:
                'Review the current policy documents before using Twimzi. '
                'Policy content is not reproduced here; open the canonical '
                'documents from the account settings flow.',
          ),
          HubLink(
            title: 'Account settings',
            description: 'Open privacy, legal and account settings.',
            icon: Icons.privacy_tip_outlined,
            route: '/settings',
          ),
          HubLink(
            title: 'Help & Support',
            description: 'Contact the Twimzi team with policy questions.',
            icon: Icons.help_outline_rounded,
            route: '/help-support',
          ),
        ],
      );
}

class HubLandingPage extends StatelessWidget {
  const HubLandingPage({
    super.key,
    required this.metadata,
    required this.sections,
  });

  final HubMetadata metadata;
  final List<Widget> sections;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(metadata.title)),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [TwimziColors.surface, TwimziColors.card],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: TwimziColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(metadata.icon, color: TwimziColors.cyan, size: 30),
                  const SizedBox(height: 14),
                  Text(
                    metadata.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    metadata.description,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: TwimziColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ...sections.map((section) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: section,
                )),
          ],
        ),
      );
}

class HubLink extends StatelessWidget {
  const HubLink({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.route,
  });

  final String title;
  final String description;
  final IconData icon;
  final String route;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: Icon(icon, color: TwimziColors.cyan),
          title: Text(title),
          subtitle: Text(description),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.push(route),
        ),
      );
}

class HubNotice extends StatelessWidget {
  const HubNotice({super.key, required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      )),
              const SizedBox(height: 8),
              Text(description,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: TwimziColors.textSecondary,
                      )),
            ],
          ),
        ),
      );
}

class HubErrorPage extends StatelessWidget {
  const HubErrorPage({super.key, required this.error});

  final Exception error;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Something went wrong')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 48, color: TwimziColors.error),
                const SizedBox(height: 16),
                Text('This page could not be opened.',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  'Please return home and try again.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: TwimziColors.textSecondary,
                      ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => context.go('/home'),
                  child: const Text('Go to Home'),
                ),
              ],
            ),
          ),
        ),
      );
}
