import 'package:flutter/material.dart';

/// Stable labels, hints and entity filters shared by every discovery entry point.
abstract final class DiscoveryLabels {
  static const searchHint = 'Search businesses, products, services...';
  static const all = 'All';
  static const businesses = 'Businesses';
  static const products = 'Products';
  static const services = 'Services';
  static const categories = 'Categories';
  static const clearFilters = 'Clear filters';
  static const retry = 'Retry';
}

class DiscoveryCategory {
  const DiscoveryCategory({
    required this.id,
    required this.label,
    required this.icon,
    this.entityType,
    this.slug,
  });

  final String id;
  final String label;
  final IconData icon;
  final String? entityType;
  final String? slug;
}

/// Stable built-in entity chips, augmented with live category rows from the
/// existing categories read used by Home. No category records are fabricated.
abstract final class DiscoveryCategories {
  static const all = DiscoveryCategory(
    id: 'all',
    label: DiscoveryLabels.all,
    icon: Icons.explore_outlined,
  );
  static const businesses = DiscoveryCategory(
    id: 'business',
    label: DiscoveryLabels.businesses,
    icon: Icons.storefront_outlined,
    entityType: 'business',
  );
  static const products = DiscoveryCategory(
    id: 'product',
    label: DiscoveryLabels.products,
    icon: Icons.inventory_2_outlined,
    entityType: 'product',
  );
  static const services = DiscoveryCategory(
    id: 'service',
    label: DiscoveryLabels.services,
    icon: Icons.handyman_outlined,
    entityType: 'service',
  );

  static const entityFilters = <DiscoveryCategory>[
    all,
    businesses,
    products,
    services,
  ];

  static DiscoveryCategory fromRow(Map<String, dynamic> row) {
    final label = row['category_name']?.toString().trim() ?? '';
    final slug = row['slug']?.toString().trim();
    return DiscoveryCategory(
      id: row['id']?.toString() ?? slug ?? label,
      label: label.isEmpty ? DiscoveryLabels.categories : label,
      icon: _iconFor(row['icon_name']?.toString()),
      slug: (slug?.isEmpty ?? true) ? null : slug,
    );
  }

  static IconData _iconFor(String? name) {
    switch (name?.toLowerCase()) {
      case 'store':
      case 'storefront':
        return Icons.storefront_outlined;
      case 'shopping_bag':
      case 'inventory':
        return Icons.inventory_2_outlined;
      case 'handyman':
      case 'services':
        return Icons.handyman_outlined;
      case 'local_offer':
      case 'offers':
        return Icons.local_offer_outlined;
      default:
        return Icons.category_outlined;
    }
  }
}

/// Pure query and result policy shared by Home and Explore/Search.
/// Matching is trimmed and case-insensitive for both entry points.
abstract final class DiscoverySearchPolicy {
  static String normalizeQuery(String value) => value.trim();

  static String normalizeCategory(String? value) {
    final normalized = value?.trim().toLowerCase() ?? '';
    return normalized == 'all' ? '' : normalized;
  }

  static bool matchesQuery({
    required String query,
    required String title,
    String? subtitle,
  }) {
    final normalized = normalizeQuery(query).toLowerCase();
    if (normalized.isEmpty) return true;
    return '$title ${subtitle ?? ''}'.toLowerCase().contains(normalized);
  }

  static bool matchesEntityType(String? filter, String entityType) {
    final normalized = normalizeCategory(filter);
    return normalized.isEmpty || normalized == entityType.toLowerCase();
  }

  static bool matchesCategory({
    required String? categoryFilter,
    required String? resultCategory,
  }) {
    final filter = normalizeCategory(categoryFilter);
    if (filter.isEmpty) return true;
    return normalizeCategory(resultCategory) == filter;
  }
}
