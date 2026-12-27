import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Shared owner-only service list using the existing app query.
final ownerServicesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final client = Supabase.instance.client;
  final userId = client.auth.currentUser?.id;
  if (userId == null) {
    throw AuthException('Please sign in to manage your services.');
  }
  final businesses = await client
      .from('businesses')
      .select('id')
      .eq('owner_profile_id', userId)
      .isFilter('deleted_at', null);
  final ids = businesses.map((row) => row['id'].toString()).toList();
  if (ids.isEmpty) return const [];
  final services = await client
      .from('services')
      .select('id,business_id,service_name,short_description,description,starting_price,duration_minutes,is_active,is_featured,created_at')
      .inFilter('business_id', ids)
      .isFilter('deleted_at', null)
      .order('created_at', ascending: false)
      .limit(100);
  return (services as List).cast<Map<String, dynamic>>();
});
