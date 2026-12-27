import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/legal_documents.dart';
import '../../../../core/constants/hub_metadata.dart';
import '../../../search/presentation/discovery_policy.dart';
import '../../../search/presentation/providers/search_provider.dart';
import '../../../search/domain/entities/search_result.dart';
import '../../../search/presentation/providers/discovery_categories_provider.dart';
import '../../../search/presentation/providers/search_state.dart';
import '../../../search/presentation/widgets/search_bar_widget.dart';
import '../../../search/presentation/widgets/discovery_category_chips.dart';
import '../../../search/presentation/widgets/discovery_result_card.dart';
import '../../../search/presentation/widgets/discovery_state_view.dart';

class ExploreHubPage extends StatelessWidget {
  const ExploreHubPage({super.key});

  @override
  Widget build(BuildContext context) => const _ExploreDiscoveryPage();
}

class _ExploreDiscoveryPage extends ConsumerStatefulWidget {
  const _ExploreDiscoveryPage();

  @override
  ConsumerState<_ExploreDiscoveryPage> createState() =>
      _ExploreDiscoveryPageState();
}

class _ExploreDiscoveryPageState extends ConsumerState<_ExploreDiscoveryPage> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      ref.read(searchProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _selectedCategoryId(
    SearchState state,
    List<DiscoveryCategory> categories,
  ) {
    return DiscoverySearchPolicy.selectedCategoryId(
      entityType: state.entityType,
      query: state.query,
      categories: categories,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchProvider);
    final notifier = ref.read(searchProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(HubMetadata.explore.title)),
      body: Column(
        children: [
          SearchBarWidget(
            key: const ValueKey('explore-discovery-search'),
            initialValue: state.query,
            onChanged: (value) => notifier.search(value),
            onSubmitted: (value) => notifier.search(value, immediate: true),
            onClear: notifier.clear,
          ),
          DiscoveryCategoryChips(
            selectedId: _selectedCategoryId(
              state,
              [
                ...DiscoveryCategories.entityFilters,
                ...ref.watch(discoveryCategoriesProvider).valueOrNull ??
                    const <DiscoveryCategory>[],
              ],
            ),
            categories: [
              ...DiscoveryCategories.entityFilters,
              ...ref.watch(discoveryCategoriesProvider).valueOrNull ??
                  const <DiscoveryCategory>[],
            ],
            onSelected: (category) {
              if (category.entityType != null) {
                notifier.setEntityType(category.entityType);
              } else {
                notifier.search(category.label, immediate: true, preserveEntityType: false);
              }
            },
          ),
          Expanded(
            child: _ExploreResults(
              state: state,
              notifier: notifier,
              scrollController: _scrollController,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExploreResults extends StatelessWidget {
  const _ExploreResults({
    required this.state,
    required this.notifier,
    required this.scrollController,
  });

  final SearchState state;
  final SearchNotifier notifier;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    if (state.errorMessage != null && state.results.isEmpty) {
      return DiscoveryStateView.error(
        message: 'Discovery could not be loaded. Check your connection and retry.',
        retryLabel: DiscoveryLabels.retry,
        onRetry: () => notifier.search(
          state.query,
          entityType: state.entityType,
          immediate: true,
        ),
        clearLabel: DiscoveryLabels.clearFilters,
        onClear: notifier.clear,
      );
    }
    if (state.isLoading && state.results.isEmpty) {
      return const DiscoveryLoadingView();
    }
    if (state.results.isEmpty) {
      return DiscoveryStateView(
        icon: Icons.search_off_rounded,
        title: state.hasActiveFilter ? 'No matching results' : 'Discover on Twimzi',
        message: state.hasActiveFilter
            ? 'Try another keyword or clear your filters to see all results.'
            : 'Search businesses, products and services using the field above.',
        actionLabel: state.hasActiveFilter ? DiscoveryLabels.clearFilters : null,
        onAction: state.hasActiveFilter ? notifier.clear : null,
      );
    }

    return RefreshIndicator(
      onRefresh: () => notifier.search(
        state.query,
        entityType: state.entityType,
        immediate: true,
      ),
      child: ListView.separated(
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: state.results.length +
            (state.isLoadingMore || state.errorMessage != null ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index >= state.results.length) {
            if (state.errorMessage != null) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: TextButton.icon(
                  onPressed: notifier.loadMore,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry loading more'),
                ),
              );
            }
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final result = state.results[index];
          return DiscoveryResultCard(
            result: result,
            onTap: () => context.push(discoveryRouteFor(result)),
          );
        },
      ),
    );
  }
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
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(AppStrings.text('legal_title'))),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.gavel_outlined, size: 30),
                    const SizedBox(height: 10),
                    Text(AppStrings.text('legal_review'),
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(AppStrings.text('legal_review_notice')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            ...LegalDocuments.documents.map((document) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: Text(AppStrings.text(document.titleKey)),
                    subtitle: Text(AppStrings.text('policy_unavailable')),
                    trailing: const Icon(Icons.pending_outlined),
                    onTap: () => context.push('/help-support'),
                  ),
                )),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.support_agent_outlined),
                title: Text(AppStrings.text('contact_support')),
                subtitle: const Text('Open the existing Twimzi support contact option.'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/help-support'),
              ),
            ),
          ],
        ),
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
