import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/product_provider.dart';
import 'product_details_page.dart';

class ProductsPage extends ConsumerStatefulWidget {
  const ProductsPage({super.key});

  @override
  ConsumerState<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends ConsumerState<ProductsPage> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(watchProductsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(watchProductsProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Search products',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isEmpty ? null : IconButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
                icon: const Icon(Icons.close_rounded),
              ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        Expanded(
          child: products.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => _ProductsState(
              icon: Icons.cloud_off_outlined,
              title: 'Products could not be loaded',
              message: error.toString(),
              onRetry: () => ref.invalidate(watchProductsProvider),
            ),
            data: (all) {
              final visible = all.where((product) =>
                product.deletedAt == null &&
                product.isActive &&
                (_query.isEmpty ||
                  product.productName.toLowerCase().contains(_query) ||
                  product.brand?.toLowerCase().contains(_query) == true ||
                  product.shortDescription.toLowerCase().contains(_query))
              ).toList();
              if (visible.isEmpty) return _ProductsState(
                icon: Icons.inventory_2_outlined,
                title: _query.isEmpty ? 'No published products yet' : 'No matching products',
                message: _query.isEmpty
                  ? 'Products published by businesses will appear here.'
                  : 'Try another product name or brand.',
              );
              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(watchProductsProvider);
                  await ref.read(watchProductsProvider.future);
                },
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: visible.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final product = visible[index];
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 62, height: 62,
                            child: product.thumbnailUrl != null && product.thumbnailUrl!.isNotEmpty
                              ? Image.network(product.thumbnailUrl!, fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const ColoredBox(
                                    color: Color(0xFFEAF5F3),
                                    child: Icon(Icons.inventory_2_outlined)))
                              : const ColoredBox(
                                  color: Color(0xFFEAF5F3),
                                  child: Icon(Icons.inventory_2_outlined)),
                          ),
                        ),
                        title: Text(product.productName,
                          maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text([
                          if ((product.brand ?? '').isNotEmpty) product.brand!,
                          '₹${product.sellingPrice.toStringAsFixed(0)}',
                          if (product.stockQuantity > 0) 'In stock: ${product.stockQuantity}',
                        ].join(' • '), maxLines: 2, overflow: TextOverflow.ellipsis),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => ProductDetailsPage(productId: product.id),
                        )),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _ProductsState extends StatelessWidget {
  const _ProductsState({required this.icon, required this.title, required this.message, this.onRetry});
  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 14),
        Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        if (onRetry != null) TextButton.icon(
          onPressed: onRetry, icon: const Icon(Icons.refresh_rounded), label: const Text('Retry')),
      ]),
    ),
  );
}
