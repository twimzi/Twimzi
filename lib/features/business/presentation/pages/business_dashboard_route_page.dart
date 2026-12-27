import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../business/data/models/business_identity.dart';
import 'business_dashboard_page.dart';

final _dashboardBusinessProvider =
    FutureProvider.family<BusinessIdentity, String>((ref, businessId) async {
  final client = Supabase.instance.client;
  final userId = client.auth.currentUser?.id;
  if (userId == null) throw AuthException('Please sign in to view your business dashboard.');
  final row = await client.from('businesses').select()
      .eq('id', businessId)
      .eq('owner_profile_id', userId)
      .single();
  final data = Map<String, dynamic>.from(row);
  data['handle'] = data['handle'] ?? data['public_handle'] ?? '';
  return BusinessIdentity.fromJson(data);
});

class BusinessDashboardRoutePage extends ConsumerWidget {
  const BusinessDashboardRoutePage({super.key, required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final business = ref.watch(_dashboardBusinessProvider(businessId));
    return business.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        appBar: AppBar(title: const Text('Business Dashboard')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Business details could not be loaded.'),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => ref.invalidate(_dashboardBusinessProvider(businessId)),
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (item) => BusinessDashboardPage(business: item),
    );
  }
}
