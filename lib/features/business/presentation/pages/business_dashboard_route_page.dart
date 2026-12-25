import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../business/data/models/business_identity.dart';
import '../../../business/presentation/pages/business_dashboard_page.dart';
import '../../../business/presentation/providers/business_provider.dart';

class BusinessDashboardRoutePage extends ConsumerWidget {
  const BusinessDashboardRoutePage({super.key, required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final business = ref.watch(businessProvider(businessId));
    return business.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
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
                  onPressed: () => ref.invalidate(businessProvider(businessId)),
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (item) {
        final data = item.toJson()
          ..['handle'] = item.handle ?? ''
          ..['profile_completion'] = 0
          ..['featured'] = false
          ..['boosted'] = false
          ..['priority'] = 0
          ..['qr_code_url'] = ''
          ..['qr_scan_count'] = 0
          ..['business_card_url'] = ''
          ..['business_card_share_count'] = 0
          ..['meta_title'] = ''
          ..['meta_description'] = '';
        return BusinessDashboardPage(
          business: BusinessIdentity.fromJson(data),
        );
      },
    );
  }
}
