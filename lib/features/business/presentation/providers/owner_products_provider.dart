import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../product/presentation/providers/product_provider.dart';
import 'business_provider.dart';

/// Aggregates existing per-business product lists without adding an API call.
final ownerProductsSummaryProvider = FutureProvider<int>((ref) async {
  final businesses = await ref.watch(myBusinessesProvider.future);
  final lists = await Future.wait(
    businesses.map(
      (business) => ref.watch(businessProductsProvider(business.id).future),
    ),
  );
  return lists.fold<int>(0, (count, products) => count + products.length);
});
