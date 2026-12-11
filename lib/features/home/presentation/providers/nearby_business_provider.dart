import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'selected_location_provider.dart';

class NearbyBusiness {
  const NearbyBusiness({
    required this.businessId,
    required this.name,
    required this.businessType,
    required this.city,
    required this.distanceMeters,
    required this.rating,
    required this.totalReviews,
  });

  final String businessId;
  final String name;
  final String businessType;
  final String city;
  final double distanceMeters;
  final double rating;
  final int totalReviews;

  String get distanceLabel => distanceMeters < 1000
      ? '${distanceMeters.round()} m'
      : '${(distanceMeters / 1000).toStringAsFixed(1)} km';

  factory NearbyBusiness.fromJson(Map<String, dynamic> json) {
    return NearbyBusiness(
      businessId: json['business_id'].toString(),
      name: (json['business_name'] ?? '').toString(),
      businessType: (json['business_type'] ?? 'Business').toString(),
      city: (json['city'] ?? '').toString(),
      distanceMeters: (json['distance_meters'] as num).toDouble(),
      rating: (json['average_rating'] as num?)?.toDouble() ?? 0,
      totalReviews: (json['total_reviews'] as num?)?.toInt() ?? 0,
    );
  }
}

Future<List<NearbyBusiness>> fetchNearbyBusinesses(
  SelectedLocation location, {
  int limit = 30,
  int offset = 0,
  String? search,
}) async {
  final response = await Supabase.instance.client.rpc(
    'get_nearby_state_business_branches',
    params: {
      'p_latitude': location.latitude,
      'p_longitude': location.longitude,
      'p_state': location.state,
      'p_search': search,
      'p_limit': limit,
      'p_offset': offset,
    },
  );
  return (response as List)
      .cast<Map<String, dynamic>>()
      .map(NearbyBusiness.fromJson)
      .toList(growable: false);
}

final nearbyBusinessesProvider =
    FutureProvider<List<NearbyBusiness>>((ref) async {
  final location = ref.watch(selectedLocationProvider);
  if (location == null) return const [];
  return fetchNearbyBusinesses(location, limit: 10);
});
