import 'package:equatable/equatable.dart';

import '../../domain/entities/search_result.dart';

class SearchState extends Equatable {
  const SearchState({
    this.query = '',
    this.entityType,
    this.categoryId,
    this.results = const <SearchResult>[],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.errorMessage,
    this.limit = 20,
    this.offset = 0,
  });

  final String query;
  final String? entityType;
  final String? categoryId;
  final List<SearchResult> results;

  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;

  final String? errorMessage;

  final int limit;
  final int offset;

  bool get hasResults => results.isNotEmpty;

  bool get isEmpty =>
      !isLoading &&
          results.isEmpty &&
          query.trim().isNotEmpty;

  SearchState copyWith({
    String? query,
    String? entityType,
    String? categoryId,
    List<SearchResult>? results,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    String? errorMessage,
    bool clearError = false,
    int? limit,
    int? offset,
  }) {
    return SearchState(
      query: query ?? this.query,
      entityType: entityType ?? this.entityType,
      categoryId: categoryId ?? this.categoryId,
      results: results ?? this.results,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      errorMessage:
      clearError ? null : errorMessage ?? this.errorMessage,
      limit: limit ?? this.limit,
      offset: offset ?? this.offset,
    );
  }

  factory SearchState.initial() => const SearchState();

  @override
  List<Object?> get props => [
    query,
    entityType,
    categoryId,
    results,
    isLoading,
    isLoadingMore,
    hasMore,
    errorMessage,
    limit,
    offset,
  ];
}