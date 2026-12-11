import 'package:flutter_test/flutter_test.dart';
import 'package:twimzi/features/business/data/models/business_model.dart';
import 'package:twimzi/features/favorites/data/models/favorite_model.dart';
import 'package:twimzi/features/favorites/domain/entities/favorite.dart';
import 'package:twimzi/features/follow/data/models/follow_model.dart';
import 'package:twimzi/features/search/data/models/search_result_model.dart';

void main() {
  group('Backend response model contracts', () {
    test('BusinessModel parses the safe public business RPC response', () {
      final business = BusinessModel.fromJson({
        'id': 'business-1',
        'owner_profile_id': 'owner-1',
        'business_code': 'BUS-1',
        'business_name': 'Sample Traders',
        'business_type': 'Trader',
        'verification_status': 'verified',
        'business_status': 'approved',
        'average_rating': 4.5,
        'total_reviews': 12,
        'total_followers': 20,
        'total_views': 100,
        'is_active': true,
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-02T00:00:00Z',
        'gst_number': null,
        'pan_number': null,
      });

      expect(business.id, 'business-1');
      expect(business.businessName, 'Sample Traders');
      expect(business.averageRating, 4.5);
      expect(business.gstNumber, isNull);
      expect(business.panNumber, isNull);
    });

    test('SearchResultModel parses the deployed search_all response', () {
      final result = SearchResultModel.fromJson({
        'id': 'product-1',
        'entity_type': 'product',
        'title': 'Rotavator Blade',
        'subtitle': 'Sample Traders',
        'business_id': 'business-1',
        'thumbnail': 'https://cdn.example/image.webp',
        'rating': 4.2,
        'featured': true,
        'score': 0.75,
      });

      expect(result.isProduct, isTrue);
      expect(result.title, 'Rotavator Blade');
      expect(result.businessId, 'business-1');
      expect(result.score, 0.75);
    });

    test('FavoriteModel maps deployed profile_id to domain userId', () {
      final favorite = FavoriteModel.fromJson({
        'id': 'favorite-1',
        'profile_id': 'profile-1',
        'entity_id': 'product-1',
        'entity_type': 'product',
        'created_at': '2026-01-01T00:00:00Z',
      });

      expect(favorite.userId, 'profile-1');
      expect(favorite.type, FavoriteType.product);
      expect(favorite.toJson()['profile_id'], 'profile-1');
      expect(favorite.toJson().containsKey('user_id'), isFalse);
    });

    test('FollowModel parses the follower RPC response', () {
      final follow = FollowModel.fromJson({
        'id': 'follow-1',
        'follower_id': 'profile-1',
        'business_id': 'business-1',
        'created_at': '2026-01-01T00:00:00Z',
      });

      expect(follow.followerId, 'profile-1');
      expect(follow.businessId, 'business-1');
    });
  });
}
