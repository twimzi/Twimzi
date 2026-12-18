import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/search_provider.dart';
import '../providers/search_state.dart';
import '../widgets/search_bar_widget.dart';
import '../widgets/search_empty_widget.dart';
import '../widgets/search_loading_widget.dart';
import '../widgets/search_result_tile.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({
    super.key,
    this.initialQuery = '',
    this.initialEntityType,
    this.initialCategoryId,
  });

  final String initialQuery;
  final String? initialEntityType;
  final String? initialCategoryId;

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    if (widget.initialQuery.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(searchProvider.notifier).search(
                widget.initialQuery,
                entityType: widget.initialEntityType,
                categoryId: widget.initialCategoryId,
              );
        }
      });
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      ref.read(searchProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SearchState state = ref.watch(searchProvider);
    final isBusinessCategory = widget.initialEntityType == 'business' &&
        widget.initialQuery.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(isBusinessCategory
            ? 'Businesses · ${widget.initialQuery}'
            : 'Search'),
      ),
      body: Column(
        children: [
          SearchBarWidget(
            initialValue: state.query,
            onChanged: (value) => ref.read(searchProvider.notifier).search(
                  value,
                  entityType: widget.initialEntityType,
                  categoryId: widget.initialCategoryId,
                ),
            onSubmitted: (value) => ref.read(searchProvider.notifier).search(
                  value,
                  entityType: widget.initialEntityType,
                  categoryId: widget.initialCategoryId,
                ),
            onClear: () => ref.read(searchProvider.notifier).clear(),
          ),
          Expanded(
            child: Builder(
              builder: (_) {
                if (state.isLoading && state.results.isEmpty) {
                  return const SearchLoadingWidget();
                }
                if (state.results.isEmpty && state.errorMessage != null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_off_outlined, size: 44),
                          const SizedBox(height: 10),
                          const Text('Results could not be loaded.'),
                          const SizedBox(height: 8),
                          Text(state.errorMessage!, textAlign: TextAlign.center),
                          TextButton.icon(
                            onPressed: () => ref.read(searchProvider.notifier).search(
                                  state.query,
                                  entityType: widget.initialEntityType,
                                  categoryId: widget.initialCategoryId,
                                ),
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Try again'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                if (state.results.isEmpty) return const SearchEmptyWidget();

                return RefreshIndicator(
                  onRefresh: () async {
                    await ref.read(searchProvider.notifier).search(
                          state.query,
                          entityType: widget.initialEntityType,
                          categoryId: widget.initialCategoryId,
                        );
                  },
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: state.results.length +
                        (state.isLoadingMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index >= state.results.length) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return SearchResultTile(result: state.results[index]);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}