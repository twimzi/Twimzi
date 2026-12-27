import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/datasources/search_remote_datasource.dart';
import '../../data/repositories/search_repository_impl.dart';
import '../../domain/repositories/search_repository.dart';
import '../../domain/usecases/search_usecase.dart';
import '../discovery_policy.dart';
import 'search_state.dart';

final searchRemoteDataSourceProvider =
    Provider<SearchRemoteDataSource>((ref) {
  return SearchRemoteDataSourceImpl(
    supabaseClient: Supabase.instance.client,
  );
});

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  return SearchRepositoryImpl(
    remoteDataSource: ref.watch(searchRemoteDataSourceProvider),
  );
});

final searchUseCaseProvider = Provider<SearchUseCase>((ref) {
  return SearchUseCase(ref.watch(searchRepositoryProvider));
});

class SearchNotifier extends StateNotifier<SearchState> {
  SearchNotifier(this._searchUseCase) : super(SearchState.initial());

  final SearchUseCase _searchUseCase;
  Timer? _debounce;
  int _requestGeneration = 0;

  Future<void> search(
    String query, {
    String? entityType,
    bool immediate = false,
    bool preserveEntityType = true,
  }) async {
    _debounce?.cancel();
    final generation = ++_requestGeneration;
    final normalizedQuery = DiscoverySearchPolicy.normalizeQuery(query);
    final activeEntityType =
        entityType ?? (preserveEntityType ? state.entityType : null);
    final normalizedType =
        DiscoverySearchPolicy.normalizeCategory(activeEntityType);

    state = state.copyWith(
      query: normalizedQuery,
      entityType: normalizedType.isEmpty ? null : normalizedType,
      clearEntityType: normalizedType.isEmpty,
      isLoading: normalizedQuery.length >= 2,
      isLoadingMore: false,
      clearError: true,
    );

    if (normalizedQuery.length < 2) {
      state = SearchState.initial().copyWith(
        query: normalizedQuery,
        entityType: normalizedType.isEmpty ? null : normalizedType,
        clearEntityType: normalizedType.isEmpty,
      );
      return;
    }

    Future<void> execute() async {
      state = state.copyWith(isLoading: true, isLoadingMore: false, clearError: true);
      try {
        final results = await _searchUseCase(
          query: normalizedQuery,
          entityType: normalizedType.isEmpty ? null : normalizedType,
          limit: state.limit,
          offset: 0,
        );
        if (generation != _requestGeneration || !mounted) return;
        state = state.copyWith(
          results: results,
          isLoading: false,
          isLoadingMore: false,
          offset: results.length,
          hasMore: results.length == state.limit,
          clearError: true,
        );
      } catch (error) {
        if (generation != _requestGeneration || !mounted) return;
        state = state.copyWith(
          isLoading: false,
          isLoadingMore: false,
          errorMessage: error.toString(),
        );
      }
    }

    if (immediate) {
      await execute();
    } else {
      _debounce = Timer(const Duration(milliseconds: 350), execute);
    }
  }

  Future<void> setEntityType(String? entityType) {
    return search(
      state.query,
      entityType: entityType,
      immediate: true,
      preserveEntityType: false,
    );
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore ||
        state.query.trim().length < 2) {
      return;
    }

    final generation = _requestGeneration;
    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final results = await _searchUseCase(
        query: state.query,
        entityType: state.entityType,
        limit: state.limit,
        offset: state.offset,
      );
      if (generation != _requestGeneration || !mounted) return;
      state = state.copyWith(
        results: [...state.results, ...results],
        offset: state.offset + results.length,
        hasMore: results.length == state.limit,
        isLoadingMore: false,
      );
    } catch (error) {
      if (generation != _requestGeneration || !mounted) return;
      state = state.copyWith(
        isLoadingMore: false,
        errorMessage: error.toString(),
      );
    }
  }

  void clear() {
    _debounce?.cancel();
    _requestGeneration++;
    state = SearchState.initial();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

final searchProvider =
    StateNotifierProvider<SearchNotifier, SearchState>((ref) {
  return SearchNotifier(ref.watch(searchUseCaseProvider));
});
