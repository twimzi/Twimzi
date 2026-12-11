import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/favorite.dart';
import '../../../business/presentation/pages/business_detail_page.dart';
import '../../../product/presentation/pages/product_details_page.dart';
import '../widgets/favorite_toggle_button.dart';

class FavoriteTile extends StatefulWidget {
  const FavoriteTile({
    super.key,
    required this.favorite,
    this.onTap,
  });

  final Favorite favorite;
  final VoidCallback? onTap;

  @override
  State<FavoriteTile> createState() => _FavoriteTileState();
}

class _FavoriteTileState extends State<FavoriteTile> {
  late Future<Map<String, dynamic>?> _item;

  @override
  void initState() {
    super.initState();
    _item = _load();
  }

  @override
  void didUpdateWidget(covariant FavoriteTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.favorite.entityId != widget.favorite.entityId ||
        oldWidget.favorite.type != widget.favorite.type) {
      _item = _load();
    }
  }

  Future<Map<String, dynamic>?> _load() async {
    final response = await Supabase.instance.client.rpc(
      'get_public_favorite_item',
      params: {
        'p_entity_type': widget.favorite.type.name,
        'p_entity_id': widget.favorite.entityId,
      },
    );
    return response is Map ? Map<String, dynamic>.from(response) : null;
  }

  void _open(Map<String, dynamic> item) {
    if (widget.onTap != null) {
      widget.onTap!();
      return;
    }
    switch (widget.favorite.type) {
      case FavoriteType.business:
        Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => BusinessDetailPage(businessId: widget.favorite.entityId),
        ));
        break;
      case FavoriteType.product:
        Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => ProductDetailsPage(productId: widget.favorite.entityId),
        ));
        break;
      case FavoriteType.service:
        showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          builder: (context) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['title']?.toString() ?? 'Service',
                    style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(item['subtitle']?.toString() ?? ''),
                  const SizedBox(height: 12),
                  Text(item['description']?.toString() ?? 'No description available.'),
                  if (item['price'] is num) ...[
                    const SizedBox(height: 12),
                    Text('Starting price: ₹${(item['price'] as num).toStringAsFixed(0)}'),
                  ],
                ],
              ),
            ),
          ),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
    future: _item,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Card(
          child: ListTile(
            leading: SizedBox(width: 46, height: 46,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
            title: Text('Loading saved item...'),
          ),
        );
      }
      final item = snapshot.data;
      final title = item?['title']?.toString() ??
          (snapshot.hasError ? 'Saved item unavailable' : 'Item no longer public');
      final subtitle = item?['subtitle']?.toString() ?? widget.favorite.type.name;
      final image = item?['thumbnail_url']?.toString();
      final price = item?['price'];
      return Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 54,
              height: 54,
              child: image != null && image.isNotEmpty
                  ? Image.network(image, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _placeholder())
                  : _placeholder(),
            ),
          ),
          title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text([
            subtitle,
            if (price is num) '₹${price.toStringAsFixed(0)}',
          ].where((value) => value.isNotEmpty).join(' • '),
            maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: FavoriteToggleButton(
            entityId: widget.favorite.entityId,
            type: widget.favorite.type,
            iconOnly: true,
          ),
          onTap: item == null ? null : () => _open(item),
        ),
      );
    },
  );

  Widget _placeholder() => ColoredBox(
    color: const Color(0xFFEAF5F3),
    child: Icon(
      switch (widget.favorite.type) {
        FavoriteType.business => Icons.storefront_outlined,
        FavoriteType.product => Icons.inventory_2_outlined,
        FavoriteType.service => Icons.handyman_outlined,
      },
      color: const Color(0xFF0D9488),
    ),
  );
}
