import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';

final _publicProductsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final response = await Supabase.instance.client
      .from('products')
      .select('id,business_id,product_name,short_description,description,brand,selling_price,mrp,thumbnail_url,is_featured')
      .eq('is_active', true)
      .isFilter('deleted_at', null)
      .order('is_featured', ascending: false)
      .order('created_at', ascending: false)
      .limit(60);
  return (response as List).cast<Map<String, dynamic>>();
});

class ProductsPage extends ConsumerStatefulWidget {
  const ProductsPage({super.key});

  @override
  ConsumerState<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends ConsumerState<ProductsPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(_publicProductsProvider);
    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(
        title: const Text('Explore products'),
        actions: [
          IconButton(
            tooltip: 'Refresh products',
            onPressed: () => ref.invalidate(_publicProductsProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: TextField(
              onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search products and brands',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty ? const Icon(Icons.tune_rounded) : IconButton(
                  tooltip: 'Clear search',
                  onPressed: () => setState(() => _query = ''),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ),
          ),
          Expanded(
            child: products.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => _ProductsState(
                icon: Icons.cloud_off_rounded,
                title: 'Products could not be loaded',
                message: 'Check your connection and try again.',
                action: 'Retry',
                onPressed: () => ref.invalidate(_publicProductsProvider),
              ),
              data: (items) {
                final filtered = items.where((product) {
                  if (_query.isEmpty) return true;
                  final searchable = [
                    product['product_name'], product['brand'],
                    product['short_description'], product['description'],
                  ].whereType<Object>().join(' ').toLowerCase();
                  return searchable.contains(_query);
                }).toList();
                if (filtered.isEmpty) {
                  return _ProductsState(
                    icon: Icons.inventory_2_outlined,
                    title: _query.isEmpty ? 'No products yet' : 'No matching products',
                    message: _query.isEmpty
                        ? 'Products published by businesses will appear here.'
                        : 'Try another product name or brand.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(_publicProductsProvider),
                  child: GridView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2, crossAxisSpacing: 12,
                      mainAxisSpacing: 12, childAspectRatio: .69,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) => _ProductTile(product: filtered[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({required this.product});
  final Map<String, dynamic> product;

  @override
  Widget build(BuildContext context) {
    final name = product['product_name']?.toString() ?? 'Product';
    final brand = product['brand']?.toString();
    final imageUrl = product['thumbnail_url']?.toString();
    final price = (product['selling_price'] as num?)?.toDouble() ?? 0;
    final mrp = (product['mrp'] as num?)?.toDouble() ?? 0;
    final description = product['short_description']?.toString() ?? '';
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showModalBottomSheet<void>(
          context: context, isScrollControlled: true, showDragHandle: true,
          builder: (sheetContext) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: Theme.of(sheetContext).textTheme.titleLarge),
                  if ((brand ?? '').isNotEmpty) ...[
                    const SizedBox(height: 5), Text(brand!),
                  ],
                  const SizedBox(height: 12),
                  Text((product['description'] ?? description).toString()),
                  const SizedBox(height: 14),
                  Text(
                    price > 0 ? '₹${price.toStringAsFixed(0)}' : 'Contact business for price',
                    style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                      color: TwimziColors.primary, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: const Color(0xFFEAF3F2),
                    alignment: Alignment.center,
                    child: const Icon(Icons.inventory_2_outlined, size: 42, color: TwimziColors.primary),
                  ),
                  if ((imageUrl ?? '').startsWith('http'))
                    CachedNetworkImage(
                      imageUrl: imageUrl!, fit: BoxFit.cover,
                      placeholder: (_, __) => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                      errorWidget: (_, __, ___) => const Center(child: Icon(Icons.image_not_supported_outlined)),
                    ),
                  if (product['is_featured'] == true)
                    const Positioned(top: 8, left: 8, child: _FeaturedPill()),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 10, 11, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if ((brand ?? '').isNotEmpty)
                    Text(brand!, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: TwimziColors.textSecondary)),
                  const SizedBox(height: 3),
                  Text(name, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(description, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: TwimziColors.textSecondary)),
                  ],
                  const SizedBox(height: 7),
                  Text(price > 0 ? '₹${price.toStringAsFixed(0)}' : 'Price on request',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(color: TwimziColors.primary, fontWeight: FontWeight.w700)),
                  if (mrp > price && price > 0)
                    Text('MRP ₹${mrp.toStringAsFixed(0)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: TwimziColors.textSecondary, decoration: TextDecoration.lineThrough)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedPill extends StatelessWidget {
  const _FeaturedPill();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: TwimziColors.accent, borderRadius: BorderRadius.circular(20)),
    child: const Text('FEATURED', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800)),
  );
}

class _ProductsState extends StatelessWidget {
  const _ProductsState({required this.icon, required this.title, required this.message, this.action, this.onPressed});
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
          Icon(icon, size: 50, color: TwimziColors.primary),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          if (action != null) ...[
            const SizedBox(height: 14),
            FilledButton(onPressed: onPressed, child: Text(action!)),
          ],
        ],
      ),
    ),
  );
}
