import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/product_model.dart';
import '../pages/product_details_page.dart';

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  final _client = Supabase.instance.client;
  final _searchController = TextEditingController();
  final _minimumPriceController = TextEditingController();
  final _maximumPriceController = TextEditingController();
  double? _minimumPrice;
  double? _maximumPrice;
  String _sort = 'recommended';
  late Future<List<ProductModel>> _future;
  String _query = '';

  Future<List<ProductModel>> _load() async {
    final rows = await _client.rpc('get_public_products', params: {
      'p_search': _query.isEmpty ? null : _query,
      'p_limit': 100,
      'p_offset': 0,
    });
    return (rows as List).cast<Map<String, dynamic>>()
      .map(ProductModel.fromJson).toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _minimumPriceController.dispose();
    _maximumPriceController.dispose();
    super.dispose();
  }

  void _search(String value) {
    _query = value.trim();
    setState(() => _future = _load());
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Products'),
      actions: [
        IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded)),
      ],
    ),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: TextField(
          controller: _searchController,
          onSubmitted: _search,
          onChanged: (value) {
            if (value.trim().isEmpty) _search('');
          },
          decoration: InputDecoration(
            hintText: 'Search products',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(
              onPressed: () {
                _searchController.clear();
                _search('');
              },
              icon: const Icon(Icons.close_rounded),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: Column(children: [
          Row(children: [
            Expanded(child: TextField(
              controller: _minimumPriceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (value) => setState(() => _minimumPrice = double.tryParse(value.trim())),
              decoration: const InputDecoration(
                labelText: 'Min ₹',
                isDense: true,
                prefixIcon: Icon(Icons.currency_rupee, size: 18),
                border: OutlineInputBorder(),
              ),
            )),
            const SizedBox(width: 8),
            Expanded(child: TextField(
              controller: _maximumPriceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (value) => setState(() => _maximumPrice = double.tryParse(value.trim())),
              decoration: const InputDecoration(
                labelText: 'Max ₹',
                isDense: true,
                prefixIcon: Icon(Icons.currency_rupee, size: 18),
                border: OutlineInputBorder(),
              ),
            )),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            const Icon(Icons.sort_rounded, size: 18),
            const SizedBox(width: 8),
            const Text('Sort by'),
            const SizedBox(width: 12),
            Expanded(child: DropdownButtonFormField<String>(
              initialValue: _sort,
              isDense: true,
              decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
              items: const [
                DropdownMenuItem(value: 'recommended', child: Text('Recommended')),
                DropdownMenuItem(value: 'price_low', child: Text('Price: low to high')),
                DropdownMenuItem(value: 'price_high', child: Text('Price: high to low')),
              ],
              onChanged: (value) => setState(() => _sort = value ?? 'recommended'),
            )),
            TextButton(
              onPressed: () {
                _minimumPriceController.clear();
                _maximumPriceController.clear();
                setState(() { _minimumPrice = null; _maximumPrice = null; _sort = 'recommended'; });
              },
              child: const Text('Clear'),
            ),
          ]),
        ]),
      ),
      Expanded(
        child: FutureBuilder<List<ProductModel>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) return _ProductState(
              icon: Icons.cloud_off_outlined,
              title: 'Products could not be loaded',
              message: snapshot.error.toString(),
              onRetry: _refresh,
            );
            final items = (snapshot.data ?? []).where((product) {
              if (_minimumPrice != null && product.sellingPrice < _minimumPrice!) return false;
              if (_maximumPrice != null && product.sellingPrice > _maximumPrice!) return false;
              return true;
            }).toList();
            if (_sort == 'price_low') {
              items.sort((a, b) => a.sellingPrice.compareTo(b.sellingPrice));
            } else if (_sort == 'price_high') {
              items.sort((a, b) => b.sellingPrice.compareTo(a.sellingPrice));
            }
            if (items.isEmpty) return _ProductState(
              icon: Icons.inventory_2_outlined,
              title: _query.isEmpty && _minimumPrice == null && _maximumPrice == null ? 'No public products yet' : 'No matching products',
              message: _query.isEmpty && _minimumPrice == null && _maximumPrice == null
                ? 'Products from approved businesses will appear here.'
                : 'Try another name or widen your price range.',
              onRetry: _refresh,
            );
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final product = items[index];
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 62, height: 62,
                          child: product.thumbnailUrl?.isNotEmpty == true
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

class _ProductState extends StatelessWidget {
  const _ProductState({required this.icon, required this.title, required this.message, this.onRetry});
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
