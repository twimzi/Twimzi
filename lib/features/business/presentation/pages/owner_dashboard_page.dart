import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../service/presentation/providers/owner_service_provider.dart';
import '../providers/business_provider.dart';
import '../providers/owner_products_provider.dart';
import '../../../../shared/widgets/social_entry_points.dart';

/// Overview for signed-in owners. Counts are derived from existing app providers.
class OwnerDashboardPage extends ConsumerWidget {
  const OwnerDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final businesses = ref.watch(myBusinessesProvider);
    final products = ref.watch(ownerProductsSummaryProvider);
    final services = ref.watch(ownerServicesProvider);

    Future<void> refresh() async {
      ref.invalidate(myBusinessesProvider);
      ref.invalidate(ownerProductsSummaryProvider);
      ref.invalidate(ownerServicesProvider);
      await Future.wait([
        ref.read(myBusinessesProvider.future),
        ref.read(ownerProductsSummaryProvider.future),
        ref.read(ownerServicesProvider.future),
      ]);
    }

    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(
        title: const Text('Business Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Refresh business dashboard',
            onPressed: refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Text('Manage your business presence',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    )),
            const SizedBox(height: 6),
            Text('Your businesses, products and services in one place.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: TwimziColors.textSecondary,
                    )),
            const SizedBox(height: 20),
            businesses.when(
              loading: () => const _OwnerLoadingCard(label: 'Businesses'),
              error: (error, stack) => _OwnerErrorCard(
                title: 'Businesses could not be loaded',
                onRetry: () => ref.invalidate(myBusinessesProvider),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return _BecomeOwnerCard(
                    onCreate: () => context.push(AppRoutes.businessRegistration),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionHeading(
                      title: 'Overview',
                      actionLabel: 'My businesses',
                      onAction: () => context.go(AppRoutes.businesses),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        SizedBox(
                          width: (MediaQuery.sizeOf(context).width - 52) / 2,
                          child: _MetricCard(
                            icon: Icons.storefront_outlined,
                            label: 'Businesses',
                            value: items.length.toString(),
                          ),
                        ),
                        SizedBox(
                          width: (MediaQuery.sizeOf(context).width - 52) / 2,
                          child: _MetricCard(
                            icon: Icons.verified_outlined,
                            label: 'Active businesses',
                            value: items.where((item) => item.isActive).length.toString(),
                          ),
                        ),
                        SizedBox(
                          width: (MediaQuery.sizeOf(context).width - 52) / 2,
                          child: _MetricCard(
                            icon: Icons.visibility_outlined,
                            label: 'Profile views',
                            value: items.fold<int>(0, (total, item) => total + item.totalViews).toString(),
                          ),
                        ),
                        SizedBox(
                          width: (MediaQuery.sizeOf(context).width - 52) / 2,
                          child: _MetricCard(
                            icon: Icons.people_outline_rounded,
                            label: 'Followers',
                            value: items.fold<int>(0, (total, item) => total + item.totalFollowers).toString(),
                          ),
                        ),
                        SizedBox(
                          width: (MediaQuery.sizeOf(context).width - 52) / 2,
                          child: _MetricCard(
                            icon: Icons.star_outline_rounded,
                            label: 'Reviews',
                            value: items.fold<int>(0, (total, item) => total + item.totalReviews).toString(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _SectionHeading(
                      title: 'Your businesses',
                      actionLabel: 'See all',
                      onAction: () => context.go(AppRoutes.businesses),
                    ),
                    const SizedBox(height: 8),
                    ...items.map(
                      (business) => Card(
                        color: TwimziColors.surface,
                        elevation: 0,
                        child: Column(
                          children: [
                            ListTile(
                              minVerticalPadding: 12,
                              leading: const CircleAvatar(
                                backgroundColor: Color(0x2228D8E8),
                                child: Icon(Icons.storefront_outlined,
                                    color: TwimziColors.cyan),
                              ),
                              title: Text(business.businessName,
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text(
                                '${business.businessType} • ${business.businessStatus}',
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => context.push(
                                AppRoutes.businessDashboardFor(business.id),
                              ),
                            ),
                            const Divider(height: 1),
                            Wrap(
                              alignment: WrapAlignment.spaceAround,
                              children: [
                                TextButton.icon(
                                  onPressed: () => context.push(
                                    AppRoutes.businessEditFor(business.id),
                                  ),
                                  icon: const Icon(Icons.edit_outlined),
                                  label: const Text('Edit'),
                                ),
                                TextButton.icon(
                                  onPressed: () => context.push(
                                    AppRoutes.businessProductsFor(business.id),
                                  ),
                                  icon: const Icon(Icons.inventory_2_outlined),
                                  label: const Text('Products'),
                                ),
                                TextButton.icon(
                                  onPressed: () => context.push(AppRoutes.services),
                                  icon: const Icon(Icons.handyman_outlined),
                                  label: const Text('Services'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            _SectionHeading(
              title: 'Products',
              actionLabel: 'Manage',
              onAction: () => context.push(AppRoutes.ownerProducts),
            ),
            const SizedBox(height: 8),
            products.when(
              loading: () => const _OwnerLoadingCard(label: 'Products'),
              error: (error, stack) => _OwnerErrorCard(
                title: 'Product summary could not be loaded',
                onRetry: () => ref.invalidate(ownerProductsSummaryProvider),
              ),
              data: (count) => _MetricCard(
                icon: Icons.inventory_2_outlined,
                label: 'Products',
                value: count.toString(),
                onTap: () => context.push(AppRoutes.ownerProducts),
              ),
            ),
            const SizedBox(height: 18),
            _SectionHeading(
              title: 'Services',
              actionLabel: 'Manage',
              onAction: () => context.push(AppRoutes.services),
            ),
            const SizedBox(height: 8),
            services.when(
              loading: () => const _OwnerLoadingCard(label: 'Services'),
              error: (error, stack) => _OwnerErrorCard(
                title: 'Service summary could not be loaded',
                onRetry: () => ref.invalidate(ownerServicesProvider),
              ),
              data: (items) => _MetricCard(
                icon: Icons.handyman_outlined,
                label: 'Services',
                value: items.length.toString(),
                onTap: () => context.push(AppRoutes.services),
              ),
            ),
            const SizedBox(height: 18),
            const SizedBox(height: 12),
            const SocialEntryPoints(compact: true),
            const _AvailabilityNote(),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.actionLabel, this.onAction});
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    )),
          ),
          if (actionLabel != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
        color: TwimziColors.surface,
        elevation: 0,
        child: Semantics(
          button: onTap != null,
          label: '$label: $value',
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: TwimziColors.cyan.withValues(alpha: .14),
                    child: Icon(icon, color: TwimziColors.cyan),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(value,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800)),
                        Text(label,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: TwimziColors.textSecondary)),
                      ],
                    ),
                  ),
                  if (onTap != null) const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ),
        ),
      );
}

class _BecomeOwnerCard extends StatelessWidget {
  const _BecomeOwnerCard({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Card(
        color: TwimziColors.surface,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              const Icon(Icons.storefront_outlined, size: 48,
                  color: TwimziColors.cyan),
              const SizedBox(height: 12),
              Text('Start managing a business',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text(
                'You do not have a business profile yet. Create one to access owner tools, products and services.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add_business_outlined),
                label: const Text('Create business profile'),
              ),
            ],
          ),
        ),
      );
}

class _OwnerLoadingCard extends StatelessWidget {
  const _OwnerLoadingCard({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Card(
        color: TwimziColors.surface,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 12),
              Text('Loading $label…'),
            ],
          ),
        ),
      );
}

class _OwnerErrorCard extends StatelessWidget {
  const _OwnerErrorCard({required this.title, required this.onRetry});
  final String title;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Card(
        color: TwimziColors.surface,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              const Icon(Icons.cloud_off_outlined, size: 32),
              const SizedBox(height: 8),
              Text(title, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
}

class _AvailabilityNote extends StatelessWidget {
  const _AvailabilityNote();

  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        color: TwimziColors.surface,
        child: const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Lead and enquiry summaries, and consolidated analytics reports, are not exposed through the current mobile app repositories. They will appear here only when an app-side data source is available.',
          ),
        ),
      );
}
