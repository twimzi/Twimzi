import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/search_result_model.dart';

abstract class SearchRemoteDataSource {
  Future<List<SearchResultModel>> search({
    required String query,
    String? entityType,
    String? categoryId,
    int limit = 20,
    int offset = 0,
  });
}

class SearchRemoteDataSourceImpl implements SearchRemoteDataSource {
  SearchRemoteDataSourceImpl({
    required SupabaseClient supabaseClient,
  }) : _supabase = supabaseClient;

  final SupabaseClient _supabase;

  @override
  Future<List<SearchResultModel>> search({
    required String query,
    String? entityType,
    String? categoryId,
    int limit = 20,
    int offset = 0,
  }) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.length < 2) return const [];

    final response = await _supabase.rpc(
      'get_public_search_results',
      params: {
        'p_search_text': trimmedQuery,
        'p_entity_type': entityType ?? 'all',
        'p_limit': limit.clamp(1, 100),
        'p_offset': offset < 0 ? 0 : offset,
        'p_category_id': categoryId,
      },
    );

    if (response is! List) {
      throw const FormatException('Search returned an unexpected response.');
    }

    return response
        .cast<Map<String, dynamic>>()
        .map(SearchResultModel.fromJson)
        .toList(growable: false);
  }
}
