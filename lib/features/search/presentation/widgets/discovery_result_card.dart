import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/search_result.dart';

/// One discovery card for business, product and service search results.
class DiscoveryResultCard extends StatelessWidget {
  const DiscoveryResultCard({
    super.key,
    required this.result,
    this.onTap,
  });

  final SearchResult result;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = result.subtitle?.trim() ?? '';
    final entity = result.entityType.toLowerCase();
    final typeLabel = switch (entity) {
      'business' => 'Business',
      'product' => 'Product',
      'service' => 'Service',
      _ => 'Result',
    };
    final icon = switch (entity) {
      'business' => Icons.storefront_outlined,
      'product' => Icons.inventory_2_outlined,
      'service' => Icons.handyman_outlined,
      _ => Icons.search_rounded,
    };

    return Semantics(
      button: true,
      label: '$typeLabel: ${result.title}. '
          '${subtitle.isEmpty ? '' : '$subtitle. '}'
          '${result.rating > 0 ? 'Rating ${result.rating.toStringAsFixed(1)}.' : ''}'
          '${result.featured ? 'Featured.' : ''}',
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 84,
                    height: 84,
                    child: (result.thumbnail?.trim().startsWith('http') ?? false)
                        ? CachedNetworkImage(
                            imageUrl: result.thumbnail!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => _imagePlaceholder(icon),
                            errorWidget: (_, __, ___) => _imagePlaceholder(icon),
                          )
                        : _imagePlaceholder(icon),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              result.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (result.featured)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.workspace_premium_rounded,
                                color: TwimziColors.sponsored,
                                size: 19,
                              ),
                            ),
                        ],
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: TwimziColors.textSecondary),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _MetaChip(icon: icon, label: typeLabel),
                          if (result.rating > 0)
                            _MetaChip(
                              icon: Icons.star_rounded,
                              label: result.rating.toStringAsFixed(1),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded,
                    color: TwimziColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _imagePlaceholder(IconData icon) => ColoredBox(
        color: TwimziColors.surface,
        child: Icon(icon, size: 34, color: TwimziColors.cyan),
      );
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: TwimziColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: TwimziColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: TwimziColors.cyan),
            const SizedBox(width: 4),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      );
}
