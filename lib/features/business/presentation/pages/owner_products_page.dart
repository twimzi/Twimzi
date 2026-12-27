import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../product/presentation/providers/product_provider.dart';
import '../../../product/presentation/widgets/add_product/product_card.dart';
import '../../../product/presentation/pages/add_product_page.dart';
import '../../../product/presentation/pages/product_details_page.dart';
import '../providers/business_provider.dart';

class OwnerProductsPage extends ConsumerWidget {
  const OwnerProductsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final businesses = ref.watch(myBusinessesProvider);
    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(title: const Text('My products')),
      body: businesses.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _OwnerProductState(
          title: 'Businesses could not be loaded',
          message: 'Check your connection and retry.',
          onRetry: () => ref.invalidate(myBusinessesProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return _OwnerProductState(
              title: 'No business profiles yet',
              message: 'Create a business profile before adding products.',
              actionLabel: 'Create business',
              onAction: () => context.push(AppRoutes.businessRegistration),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Choose a business to manage its products.',
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 12),
              ...items.map((business) => Card(
                    color: TwimziColors.surface,
                    child: ListTile(
                      leading: const Icon(Icons.storefront_outlined,
                          color: TwimziColors.cyan),
                      title: Text(business.businessName),
                      subtitle: Text(business.businessType),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push(
                        AppRoutes.businessProductsFor(business.id),
                      ),
                    ),
                  )),
            ],
          );
        },
      ),
    );
  }
}

class _OwnerProductState extends StatelessWidget {
  const _OwnerProductState({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.onRetry,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.inventory_2_outlined, size: 48,
                color: TwimziColors.cyan),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
            if (onAction != null) ...[
              const SizedBox(height: 12),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ]),
        ),
      );
}
