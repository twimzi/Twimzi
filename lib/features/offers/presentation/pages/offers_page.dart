import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';

final _activeOffersProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final now = DateTime.now().toUtc().toIso8601String();
  final response = await Supabase.instance.client
      .from('offers')
      .select(
        'id,business_id,title,short_description,description,offer_type,'
        'discount_type,discount_value,coupon_code,minimum_order_amount,'
        'maximum_discount_amount,start_at,end_at,terms_conditions,is_featured',
      )
      .eq('is_active', true)
      .eq('visibility', 'public')
      .lte('start_at', now)
      .gte('end_at', now)
      .order('is_featured', ascending: false)
      .order('priority', ascending: false)
      .order('end_at');
  return (response as List).cast<Map<String, dynamic>>();
});

class OffersPage extends ConsumerWidget {
  const OffersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offers = ref.watch(_activeOffersProvider);
    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(
        title: const Text('Offers'),
        actions: [
          IconButton(
            tooltip: 'Refresh offers',
            onPressed: () => ref.invalidate(_activeOffersProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: offers.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _OffersState(
          icon: Icons.cloud_off_rounded,
          title: 'Offers could not be loaded',
          message: 'Please check your connection and try again.',
          action: 'Retry',
          onPressed: () => ref.invalidate(_activeOffersProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const _OffersState(
              icon: Icons.local_offer_outlined,
              title: 'No active offers right now',
              message: 'When businesses publish public offers, they will appear here.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(_activeOffersProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _OfferCard(
                offer: items[index],
                onTap: () => _showOfferDetails(context, items[index]),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showOfferDetails(BuildContext context, Map<String, dynamic> offer) {
    final coupon = offer['coupon_code']?.toString();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                offer['title']?.toString() ?? 'Offer details',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              Text(
                (offer['description'] ?? offer['short_description'] ?? '').toString(),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              if (coupon != null && coupon.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text('Coupon code'),
                const SizedBox(height: 6),
                SelectableText(
                  coupon,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: TwimziColors.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
              if ((offer['terms_conditions'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 18),
                Text('Terms and conditions',
                  style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 6),
                Text(offer['terms_conditions'].toString()),
              ],
              const SizedBox(height: 16),
              Text(
                'Valid until ${_formatDate(offer['end_at'])}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer, required this.onTap});
  final Map<String, dynamic> offer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final discount = (offer['discount_value'] as num?)?.toDouble() ?? 0;
    final discountType = offer['discount_type']?.toString();
    final value = discountType == 'percentage'
        ? '${discount.toStringAsFixed(discount.truncateToDouble() == discount ? 0 : 1)}% OFF'
        : discount > 0
            ? '₹${discount.toStringAsFixed(0)} OFF'
            : offer['offer_type']?.toString() ?? 'Special offer';
    final description =
        (offer['short_description'] ?? offer['description'] ?? '').toString();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: TwimziColors.accent.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(value,
                      style: const TextStyle(
                        color: TwimziColors.accent,
                        fontWeight: FontWeight.w800,
                      )),
                  ),
                  const Spacer(),
                  if (offer['is_featured'] == true)
                    const Icon(Icons.star_rounded, color: TwimziColors.accent),
                ],
              ),
              const SizedBox(height: 14),
              Text(offer['title']?.toString() ?? '',
                style: Theme.of(context).textTheme.titleMedium),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(description, maxLines: 3, overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.schedule_rounded, size: 16,
                    color: TwimziColors.textSecondary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('Ends ${_formatDate(offer['end_at'])}',
                      style: Theme.of(context).textTheme.bodySmall),
                  ),
                  TextButton(
                    onPressed: onTap,
                    child: const Text('View details'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OffersState extends StatelessWidget {
  const _OffersState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onPressed,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: TwimziColors.primary),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium),
          if (action != null && onPressed != null) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: onPressed, child: Text(action!)),
          ],
        ],
      ),
    ),
  );
}

String _formatDate(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '');
  if (date == null) return 'date unavailable';
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
