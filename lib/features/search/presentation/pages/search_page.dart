import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../discovery_policy.dart';
import '../providers/search_provider.dart';
import '../../domain/entities/search_result.dart';
import '../providers/discovery_categories_provider.dart';
import '../providers/search_state.dart';
import '../widgets/discovery_category_chips.dart';
import '../widgets/discovery_result_card.dart';
import '../widgets/search_bar_widget.dart';
import '../widgets/search_loading_widget.dart';
import '../widgets/discovery_state_view.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key, this.initialQuery = '', this.initialCategory});

  final String initialQuery;
  final String? initialCategory;

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notifier = ref.read(searchProvider.notifier);
      final state = ref.read(searchProvider);
      if (widget.initialQuery.trim().isNotEmpty &&
          (state.query != widget.initialQuery ||
              state.entityType != widget.initialCategory)) {
        notifier.search(
          widget.initialQuery,
          entityType: widget.initialCategory,
          immediate: true,
        );
      } else if (widget.initialCategory != null &&
          state.entityType != widget.initialCategory) {
        notifier.setEntityType(widget.initialCategory);
      }
    });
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

  void _clearAll() {
    ref.read(searchProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final SearchState state = ref.watch(searchProvider);
    final notifier = ref.read(searchProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Discover')),
      body: Column(
        children: [
          SearchBarWidget(
            key: const ValueKey('discovery-search-field'),
            initialValue: state.query,
            onChanged: (value) => notifier.search(value),
            onSubmitted: (value) => notifier.search(value, immediate: true),
            onClear: _clearAll,
          ),
          DiscoveryCategoryChips(
            selectedId: DiscoverySearchPolicy.selectedCategoryId(
              entityType: state.entityType,
              query: state.query,
              categories: [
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
                notifier.search(
                  category.label,
                  immediate: true,
                  preserveEntityType: false,
                );
              }
            },
          ),
          Expanded(
            child: _buildResults(context, state, notifier),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(
    BuildContext context,
    SearchState state,
    SearchNotifier notifier,
  ) {
    if (state.errorMessage != null && state.results.isEmpty) {
      return DiscoveryStateView.error(
        message: 'Search could not be completed. Check your connection and try again.',
        retryLabel: DiscoveryLabels.retry,
        onRetry: () => notifier.search(state.query, entityType: state.entityType, immediate: true),
        clearLabel: DiscoveryLabels.clearFilters,
        onClear: _clearAll,
      );
    }

    if (state.isLoading && state.results.isEmpty) {
      return const SearchLoadingWidget();
    }

    if (state.results.isEmpty) {
      return DiscoveryStateView(
        icon: Icons.search_off_rounded,
        title: state.hasActiveFilter ? 'No matching results' : 'Discover on Twimzi',
        message: state.hasActiveFilter
            ? 'Try another keyword or clear the active filters to see more results.'
            : 'Start searching for businesses, products or services.',
        actionLabel: state.hasActiveFilter ? DiscoveryLabels.clearFilters : null,
        onAction: state.hasActiveFilter ? _clearAll : null,
      );
    }

    return RefreshIndicator(
      onRefresh: () => notifier.search(
        state.query,
        entityType: state.entityType,
        immediate: true,
      ),
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: state.results.length + (state.isLoadingMore || state.errorMessage != null ? 1 : 0),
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
