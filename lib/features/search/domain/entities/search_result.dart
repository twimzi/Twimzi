import 'package:equatable/equatable.dart';\n\nimport '../../presentation/discovery_policy.dart';

class SearchResult extends Equatable {
  const SearchResult({
    required this.id,
    required this.entityType,
    required this.title,
    required this.subtitle,
    required this.businessId,
    required this.thumbnail,
    required this.rating,
    required this.featured,
    required this.score,
  });

  final String id;
  final String entityType;
  final String title;
  final String? subtitle;
  final String? businessId;
  final String? thumbnail;
  final double rating;
  final bool featured;
  final double score;

  bool get isBusiness => entityType == 'business';

  bool get isProduct => entityType == 'product';

  bool get isService => entityType == 'service';

  @override
  List<Object?> get props => [
    id,
    entityType,
    title,
    subtitle,
    businessId,
    thumbnail,
    rating,
    featured,
    score,
  ];
}
/// Resolve an existing detail destination for a unified discovery result.
/// Service results have no public detail route in the current app; do not send
/// those users to the owner-only service management page.
String discoveryRouteFor(SearchResult result) {
  switch (result.entityType.toLowerCase()) {
    case 'business':
      return '/business/${Uri.encodeComponent(result.id)}';
    case 'product':
      return '/product/${Uri.encodeComponent(result.id)}';
    case 'service':
      return '/service-discovery-unavailable';
    default:
      return '/explore';
  }
}
