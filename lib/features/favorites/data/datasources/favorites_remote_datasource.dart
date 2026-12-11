import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/favorite.dart';
import '../models/favorite_model.dart';

abstract class FavoritesRemoteDataSource {
  Future<List<FavoriteModel>> getFavorites();
  Future<List<FavoriteModel>> getFavoritesByType({required FavoriteType type});
  Future<bool> isFavorite({required String entityId, required FavoriteType type});
  Future<void> addFavorite({required String entityId, required FavoriteType type});
  Future<void> removeFavorite({required String entityId, required FavoriteType type});
  Future<void> toggleFavorite({required String entityId, required FavoriteType type});
  Future<void> clearFavorites();
}

class FavoritesRemoteDataSourceImpl implements FavoritesRemoteDataSource {
  FavoritesRemoteDataSourceImpl({required SupabaseClient supabaseClient})
      : _supabase = supabaseClient;

  final SupabaseClient _supabase;
  static const _table = 'favorites';

  String _requireUserId() {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('Sign in to manage saved items.');
    }
    return userId;
  }

  @override
  Future<List<FavoriteModel>> getFavorites() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return const [];

    final response = await _supabase
        .from(_table)
        .select('id,profile_id,entity_id,entity_type,created_at')
        .eq('profile_id', userId)
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(FavoriteModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<List<FavoriteModel>> getFavoritesByType({
    required FavoriteType type,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return const [];

    final response = await _supabase
        .from(_table)
        .select('id,profile_id,entity_id,entity_type,created_at')
        .eq('profile_id', userId)
        .eq('entity_type', type.name)
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(FavoriteModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<bool> isFavorite({
    required String entityId,
    required FavoriteType type,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return false;

    final response = await _supabase
        .from(_table)
        .select('id')
        .eq('profile_id', userId)
        .eq('entity_id', entityId)
        .eq('entity_type', type.name)
        .maybeSingle();

    return response != null;
  }

  @override
  Future<void> addFavorite({
    required String entityId,
    required FavoriteType type,
  }) async {
    final userId = _requireUserId();
    await _supabase.from(_table).upsert({
      'profile_id': userId,
      'entity_id': entityId,
      'entity_type': type.name,
    }, onConflict: 'profile_id,entity_type,entity_id', ignoreDuplicates: true);
  }

  @override
  Future<void> removeFavorite({
    required String entityId,
    required FavoriteType type,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    await _supabase
        .from(_table)
        .delete()
        .eq('profile_id', userId)
        .eq('entity_id', entityId)
        .eq('entity_type', type.name);
  }

  @override
  Future<void> toggleFavorite({
    required String entityId,
    required FavoriteType type,
  }) async {
    if (await isFavorite(entityId: entityId, type: type)) {
      await removeFavorite(entityId: entityId, type: type);
    } else {
      await addFavorite(entityId: entityId, type: type);
    }
  }

  @override
  Future<void> clearFavorites() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;
    await _supabase.from(_table).delete().eq('profile_id', userId);
  }
}
