import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/follow_model.dart';

abstract class FollowRemoteDataSource {
  Future<void> followBusiness({required String businessId});
  Future<void> unfollowBusiness({required String businessId});
  Future<void> toggleFollow({required String businessId});
  Future<bool> isFollowing({required String businessId});
  Future<int> getFollowersCount({required String businessId});
  Future<List<FollowModel>> getFollowingBusinesses();
  Future<List<FollowModel>> getBusinessFollowers({required String businessId});
}

class FollowRemoteDataSourceImpl implements FollowRemoteDataSource {
  FollowRemoteDataSourceImpl({required SupabaseClient supabaseClient})
      : _supabase = supabaseClient;

  final SupabaseClient _supabase;

  String _requireUserId() {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('Sign in to follow businesses.');
    }
    return userId;
  }

  @override
  Future<void> followBusiness({required String businessId}) async {
    _requireUserId();
    await _supabase.rpc(
      'follow_business',
      params: {'p_business_id': businessId},
    );
  }

  @override
  Future<void> unfollowBusiness({required String businessId}) async {
    if (_supabase.auth.currentUser == null) return;
    await _supabase.rpc(
      'unfollow_business',
      params: {'p_business_id': businessId},
    );
  }

  @override
  Future<void> toggleFollow({required String businessId}) async {
    if (await isFollowing(businessId: businessId)) {
      await unfollowBusiness(businessId: businessId);
    } else {
      await followBusiness(businessId: businessId);
    }
  }

  @override
  Future<bool> isFollowing({required String businessId}) async {
    if (_supabase.auth.currentUser == null) return false;
    final result = await _supabase.rpc(
      'is_following_business',
      params: {'p_business_id': businessId},
    );
    return result == true;
  }

  @override
  Future<int> getFollowersCount({required String businessId}) async {
    final result = await _supabase.rpc(
      'get_business_followers_count',
      params: {'p_business_id': businessId},
    );
    return (result as num?)?.toInt() ?? 0;
  }

  @override
  Future<List<FollowModel>> getFollowingBusinesses() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return const [];

    final response = await _supabase.rpc(
      'get_followed_businesses',
      params: {'p_limit': 100, 'p_offset': 0},
    );
    if (response is! List) return const [];

    return response.cast<Map<String, dynamic>>().map((row) {
      return FollowModel.fromJson({
        'id': row['business_id'],
        'business_id': row['business_id'],
        'follower_id': userId,
        'created_at': row['created_at'],
      });
    }).toList(growable: false);
  }

  @override
  Future<List<FollowModel>> getBusinessFollowers({
    required String businessId,
  }) async {
    _requireUserId();
    final response = await _supabase.rpc(
      'get_business_followers',
      params: {
        'p_business_id': businessId,
        'p_limit': 100,
        'p_offset': 0,
      },
    );
    if (response is! List) return const [];
    return response
        .cast<Map<String, dynamic>>()
        .map(FollowModel.fromJson)
        .toList(growable: false);
  }
}
