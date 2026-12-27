import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../discovery_policy.dart';

/// Shared read of the category rows already used by Home before Batch 3.
/// This is the same existing table/read pattern; no RPC or schema changes.
final discoveryCategoriesProvider = FutureProvider<List<DiscoveryCategory>>(
  (ref) async {
    final response = await Supabase.instance.client
        .from('categories')
        .select('id,category_name,icon_name,slug')
        .eq('is_active', true)
        .isFilter('deleted_at', null)
        .order('sort_order')
        .limit(12);
    final rows = (response as List).cast<Map<String, dynamic>>();
    return rows.map(DiscoveryCategories.fromRow).toList(growable: false);
  },
);
