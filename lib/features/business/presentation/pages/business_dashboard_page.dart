import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/business_identity.dart';
import '../widgets/business_header.dart';

final _businessDashboardStatsProvider =
    FutureProvider.family<Map<String, int>, String>((ref, businessId) async {
  final client = Supabase.instance.client;
  final userId = client.auth.currentUser?.id;
  if (userId == null) {
    throw const AuthException('Please sign in to view your business dashboard.');
  }

  final businessRows = await client
      .from('businesses')
      .select('id,total_views,total_followers,total_reviews,qr_scan_count,business_card_download_count')
      .eq('id', businessId)
      .eq('owner_profile_id', userId)
      .limit(1);

  if (businessRows.isEmpty) {
    throw const PostgrestException(message: 'This business is not available to your account.');
  }

  final business = businessRows.first;
  final productRows = await client
      .from('products')
      .select('id')
      .eq('business_id', businessId)
      .eq('is_active', true)
      .isFilter('deleted_at', null);
  final serviceRows = await client
      .from('services')
      .select('id')
      .eq('business_id', businessId)
      .eq('is_active', true)
      .isFilter('deleted_at', null);

  int value(String key) => (business[key] as num?)?.toInt() ?? 0;
  return {
    'views': value('total_views'),
    'followers': value('total_followers'),
    'reviews': value('total_reviews'),
    'products': productRows.length,
    'services': serviceRows.length,
    'qr_scans': value('qr_scan_count'),
    'card_downloads': value('business_card_download_count'),
  };
});

class BusinessDashboardPage extends ConsumerWidget {
  const BusinessDashboardPage({
    super.key,
    required this.business,
  });

  final BusinessIdentity business;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(_businessDashboardStatsProvider(business.id));
    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(
        title: const Text('Business Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Refresh dashboard',
            onPressed: () => ref.invalidate(_businessDashboardStatsProvider(business.id)),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(_businessDashboardStatsProvider(business.id)),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              BusinessHeader(
                business: business,
                showCompletion: true,
                onEdit: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Business profile editing is available from your business profile.')),
                ),
              ),
              const SizedBox(height: 20),
              Text('Your business at a glance',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              stats.when(
                loading: () => const _DashboardLoading(),
                error: (error, stack) => _DashboardError(
                  message: error is AuthException
                      ? error.message
                      : 'Live business statistics could not be loaded. Check your connection and try again.',
                  onRetry: () => ref.invalidate(_businessDashboardStatsProvider(business.id)),
                ),
                data: (data) => Column(
                  children: [
                    _MetricGrid(data: data),
                    const SizedBox(height: 18),
                    _EngagementCard(data: data),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _ProfileHealthCard(business: business),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.data});
  final Map<String, int> data;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      ('Profile views', data['views'] ?? 0, Icons.visibility_outlined),
      ('Products', data['products'] ?? 0, Icons.inventory_2_outlined),
      ('Services', data['services'] ?? 0, Icons.handyman_outlined),
      ('Followers', data['followers'] ?? 0, Icons.people_outline),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metrics.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.65,
      ),
      itemBuilder: (context, index) {
        final metric = metrics[index];
        return Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: TwimziColors.primary.withValues(alpha: .10),
                  child: Icon(metric.$3, color: TwimziColors.primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(metric.$2.toString(), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                      Text(metric.$1, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: TwimziColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EngagementCard extends StatelessWidget {
  const _EngagementCard({required this.data});
  final Map<String, int> data;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Customer engagement', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            _EngagementRow(icon: Icons.star_outline_rounded, label: 'Reviews', value: data['reviews'] ?? 0),
            const Divider(height: 22),
            _EngagementRow(icon: Icons.qr_code_2_rounded, label: 'QR code scans', value: data['qr_scans'] ?? 0),
            const Divider(height: 22),
            _EngagementRow(icon: Icons.download_outlined, label: 'Business card downloads', value: data['card_downloads'] ?? 0),
          ],
        ),
      ),
    );
  }
}

class _EngagementRow extends StatelessWidget {
  const _EngagementRow({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: TwimziColors.primary),
      const SizedBox(width: 10),
      Expanded(child: Text(label)),
      Text(value.toString(), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
    ],
  );
}

class _ProfileHealthCard extends StatelessWidget {
  const _ProfileHealthCard({required this.business});
  final BusinessIdentity business;

  @override
  Widget build(BuildContext context) {
    final completion = business.profileCompletion.clamp(0, 100);
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Profile strength', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(value: completion / 100, minHeight: 9),
                )),
                const SizedBox(width: 12),
                Text('$completion%', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              completion >= 90
                  ? 'Your profile is looking great. Keep your products and services up to date.'
                  : 'Complete your business information, contact details and media to help customers discover you.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: TwimziColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardLoading extends StatelessWidget {
  const _DashboardLoading();
  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 190,
    child: Center(child: CircularProgressIndicator()),
  );
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 36),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 10),
          OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Retry')),
        ],
      ),
    ),
  );
}
