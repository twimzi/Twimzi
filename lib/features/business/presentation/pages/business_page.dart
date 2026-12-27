import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/business_provider.dart';
import '../../../../config/routes/app_router.dart';

class BusinessPage extends ConsumerWidget {
  const BusinessPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final businesses = ref.watch(myBusinessesProvider);

    Future<void> openRegistration() async {
      await context.push('/business/register');
      ref.invalidate(myBusinessesProvider);
    }

    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(
        title: const Text('My businesses'),
        leading: IconButton(
          tooltip: 'Open business dashboard',
          icon: const Icon(Icons.dashboard_outlined),
          onPressed: () => context.push(AppRoutes.ownerDashboard),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh businesses',
            onPressed: () => ref.invalidate(myBusinessesProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: openRegistration,
        backgroundColor: TwimziColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_business_rounded),
        label: const Text('Add business'),
      ),
      body: businesses.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_rounded, size: 44),
            const SizedBox(height: 12),
            const Text('Your businesses could not be loaded.'),
            TextButton(
              onPressed: () => ref.invalidate(myBusinessesProvider),
              child: const Text('Try again'),
            ),
          ]),
        ),
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: TwimziColors.primary.withValues(alpha: .10),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.storefront_rounded,
                      size: 48, color: TwimziColors.primary),
                  ),
                  const SizedBox(height: 18),
                  Text('Build your business presence',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'Create a profile so customers can discover and contact your business.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: openRegistration,
                    icon: const Icon(Icons.add_business_rounded),
                    label: const Text('Create business profile')),
                ]),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(myBusinessesProvider),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final business = items[index];
                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                    leading: CircleAvatar(
                      radius: 26,
                      backgroundColor: TwimziColors.primary.withValues(alpha: .10),
                      foregroundColor: TwimziColors.primary,
                      child: Text(business.businessName.isEmpty
                        ? 'B' : business.businessName[0].toUpperCase()),
                    ),
                    title: Text(business.businessName,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text([
                      business.businessType,
                      if ((business.handle ?? '').isNotEmpty) '@${business.handle}',
                    ].join(' • ')),
                    trailing: PopupMenuButton<String>(
                      tooltip: 'Manage business',
                      onSelected: (action) {
                        switch (action) {
                          case 'dashboard':
                            context.push(AppRoutes.businessDashboardFor(business.id));
                            break;
                          case 'products':
                            context.push(AppRoutes.businessProductsFor(business.id));
                            break;
                          case 'services':
                            context.push(AppRoutes.services);
                            break;
                          case 'profile':
                            context.push(AppRoutes.businessDetailFor(business.id));
                            break;
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'dashboard', child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.dashboard_outlined),
                          title: Text('Dashboard'),
                        )),
                        PopupMenuItem(value: 'products', child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.inventory_2_outlined),
                          title: Text('Products'),
                        )),
                        PopupMenuItem(value: 'services', child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.handyman_outlined),
                          title: Text('My Services'),
                        )),
                        PopupMenuItem(value: 'profile', child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.storefront_outlined),
                          title: Text('Public Profile'),
                        )),
                      ],
                    ),
                    onTap: () => context.push('/business/${business.id}'),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}