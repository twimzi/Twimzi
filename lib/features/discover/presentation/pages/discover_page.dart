import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../search/presentation/pages/search_page.dart';

final _discoverCategoriesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final rows = await Supabase.instance.client
      .from('categories')
      .select('id,category_name,icon_name,slug')
      .eq('is_active', true)
      .isFilter('deleted_at', null)
      .eq('is_searchable', true)
      .order('sort_order');
  return (rows as List).cast<Map<String, dynamic>>();
});

IconData _discoverIcon(String? value) {
  switch ((value ?? '').toLowerCase().replaceAll('-', '_')) {
    case 'agriculture': return Icons.agriculture_rounded;
    case 'automotive': return Icons.directions_car_rounded;
    case 'beauty': return Icons.spa_rounded;
    case 'construction': return Icons.construction_rounded;
    case 'education': return Icons.school_rounded;
    case 'electronics': return Icons.devices_rounded;
    case 'fashion': return Icons.checkroom_rounded;
    case 'food': return Icons.restaurant_rounded;
    case 'healthcare': return Icons.medical_services_rounded;
    case 'home_services': return Icons.home_repair_service_rounded;
    case 'industrial': return Icons.factory_rounded;
    case 'manufacturing': return Icons.precision_manufacturing_rounded;
    case 'professional': return Icons.business_center_rounded;
    case 'retail': return Icons.shopping_bag_rounded;
    case 'wholesale': return Icons.inventory_2_rounded;
    default: return Icons.storefront_rounded;
  }
}

class DiscoverPage extends ConsumerWidget {
  const DiscoverPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(_discoverCategoriesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Discover')),
      body: categories.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(_discoverCategoriesProvider),
            child: const Text('Could not load categories. Try again.'),
          ),
        ),
        data: (items) => GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: .92,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            final name = item['category_name']?.toString() ?? 'Category';
            return Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SearchPage(
                      initialQuery: name,
                      initialEntityType: 'business',
                      initialCategoryId: item['id']?.toString(),
                    ),
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE7ECEB)),
                  ),
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 48,
                        width: 48,
                        decoration: BoxDecoration(
                          color: TwimziColors.primary.withValues(alpha: .10),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Icon(_discoverIcon(item['icon_name']?.toString()),
                          color: TwimziColors.primary, size: 25),
                      ),
                      const SizedBox(height: 9),
                      Text(name, textAlign: TextAlign.center, maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        )),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
