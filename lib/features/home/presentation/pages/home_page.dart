import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../business/data/models/business_model.dart';
import '../../../business/presentation/providers/business_provider.dart';
import '../../../business/presentation/pages/business_page.dart';
import '../../../offers/presentation/pages/offers_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import 'twimzi_hub_pages.dart';
import '../../../search/presentation/pages/search_page.dart';
import '../../../community/presentation/pages/community_page.dart';
import '../../../discover/presentation/pages/discover_page.dart';
import '../../../discover/presentation/pages/category_businesses_page.dart';
import '../../../product/presentation/pages/products_page.dart';
import '../../../product/presentation/pages/product_details_page.dart';
import '../../../service/presentation/pages/service_list_page.dart';
import '../../../service/presentation/pages/my_bookings_page.dart';
import '../../../favorites/presentation/pages/favorites_page.dart';
import '../pages/nearby_businesses_page.dart';
import '../../../posts/presentation/pages/create_business_post_page.dart';
import 'create_business_story_page.dart';
import '../providers/nearby_business_provider.dart';
import '../providers/selected_location_provider.dart';
import '../widgets/business_stories_strip.dart';
import '../widgets/home_location_selector.dart';

final _homeCategoriesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final response = await Supabase.instance.client
      .from('categories')
      .select('id,category_name,icon_name,slug')
      .eq('is_active', true)
      .isFilter('deleted_at', null)
      .order('sort_order')
      .limit(12);
  return (response as List).cast<Map<String, dynamic>>();
});

final _homeOffersProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final now = DateTime.now().toUtc().toIso8601String();
  final response = await Supabase.instance.client
      .from('offers')
      .select(
        'id,business_id,title,short_description,offer_type,discount_type,'
        'discount_value,coupon_code,start_at,end_at,is_featured',
      )
      .eq('is_active', true)
      .eq('visibility', 'public')
      .lte('start_at', now)
      .gte('end_at', now)
      .isFilter('deleted_at', null)
      .order('is_featured', ascending: false)
      .order('priority', ascending: false)
      .order('end_at')
      .limit(8);
  return (response as List).cast<Map<String, dynamic>>();
});


final _homeProductsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final rows = await Supabase.instance.client.rpc('get_public_products', params: {
    'p_search': null,
    'p_limit': 12,
    'p_offset': 0,
  });
  return (rows as List).cast<Map<String, dynamic>>();
});

final _homeCommunityPreviewProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final rows = await Supabase.instance.client.rpc('get_public_business_community_feed', params: {
    'p_limit': 8,
    'p_offset': 0,
  });
  return (rows as List).cast<Map<String, dynamic>>();
});

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _currentIndex = 0;
  String _searchInitialQuery = '';
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void _selectTab(int index) {
    setState(() => _currentIndex = index);
  }

  Future<void> _refresh() async {
    ref.invalidate(businessesProvider);
    ref.invalidate(nearbyBusinessesProvider);
    ref.invalidate(activeBusinessStoriesProvider);
    ref.invalidate(_homeCategoriesProvider);
    ref.invalidate(_homeOffersProvider);
    ref.invalidate(_homeProductsProvider);
    ref.invalidate(_homeCommunityPreviewProvider);
    await Future.wait([
      ref.read(businessesProvider.future),
      ref.read(nearbyBusinessesProvider.future),
      ref.read(_homeCategoriesProvider.future),
      ref.read(_homeOffersProvider.future),
      ref.read(_homeProductsProvider.future),
      ref.read(_homeCommunityPreviewProvider.future),
    ]);
  }

  void _showCreateSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Create on Twimzi',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 14),
              _CreateAction(
                icon: Icons.post_add_rounded,
                title: 'Create a post',
                subtitle: 'Share an update with your community',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CreateBusinessPostPage()));
                },
              ),
              _CreateAction(
                icon: Icons.add_a_photo_outlined,
                title: 'Add a story',
                subtitle: 'Share a 24-hour business story',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CreateBusinessStoryPage()));
                },
              ),
              _CreateAction(
                icon: Icons.inventory_2_outlined,
                title: 'Open Business Studio',
                subtitle: 'Manage products and services for your business',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BusinessPage()));
                },
              ),
              _CreateAction(
                icon: Icons.local_offer_outlined,
                title: 'Browse offers',
                subtitle: 'Explore current offers from local businesses',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const OffersPage()));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget page = switch (_currentIndex) {
      1 => const DiscoverPage(),
      2 => SearchPage(initialQuery: _searchInitialQuery),
      3 => const CommunityPage(),
      4 => const ProfilePage(),
      _ => _homeTab(),
    };

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: TwimziColors.background,
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              const DrawerHeader(
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Text('Twimzi', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: TwimziColors.primary)),
                ),
              ),
              ListTile(leading: const Icon(Icons.person_outline), title: const Text('My profile'), onTap: () { Navigator.pop(context); Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ProfilePage())); }),
              ListTile(leading: const Icon(Icons.storefront_outlined), title: const Text('My businesses'), onTap: () { Navigator.pop(context); Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BusinessPage())); }),
              ListTile(leading: const Icon(Icons.local_offer_outlined), title: const Text('Offers'), onTap: () { Navigator.pop(context); Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const OffersPage())); }),
              ListTile(leading: const Icon(Icons.chat_bubble_outline_rounded), title: const Text('Messages'), onTap: () { Navigator.pop(context); Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ChatPage())); }),
              ListTile(leading: const Icon(Icons.event_note_outlined), title: const Text('My bookings'), onTap: () { Navigator.pop(context); Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MyBookingsPage())); }),
              ListTile(leading: const Icon(Icons.article_outlined), title: const Text('Business news'), onTap: () { Navigator.pop(context); Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const HubNewsPage())); }),
              ListTile(leading: const Icon(Icons.menu_book_outlined), title: const Text('Growth guides'), onTap: () { Navigator.pop(context); Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const HubBlogsPage())); }),
              ListTile(leading: const Icon(Icons.settings_outlined), title: const Text('Settings'), onTap: () { Navigator.pop(context); Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const HubSettingsPage())); }),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Discover',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search_rounded),
            label: 'Search',
          ),
          NavigationDestination(
            icon: Icon(Icons.forum_outlined),
            selectedIcon: Icon(Icons.forum_rounded),
            label: 'Community',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
      body: SafeArea(child: page),
    );
  }

  Widget _homeTab() {
    final businesses = ref.watch(businessesProvider);
    final nearbyBusinesses = ref.watch(nearbyBusinessesProvider);
    final categories = ref.watch(_homeCategoriesProvider);
    final offers = ref.watch(_homeOffersProvider);
    final products = ref.watch(_homeProductsProvider);
    final communityPreview = ref.watch(_homeCommunityPreviewProvider);

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        children: [
          _HomeHeader(
            onMenu: () => _scaffoldKey.currentState?.openDrawer(),
            onCreate: _showCreateSheet,
            onSearch: () => setState(() {
              _searchInitialQuery = '';
              _currentIndex = 2;
            }),
            onNotifications: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const HubNotificationsPage()),
            ),
            onProfile: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ProfilePage(),
              ),
            ),
          ),
          const SizedBox(height: 14),
          BusinessStoriesStrip(
            onAddStory: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CreateBusinessStoryPage()),
            ),
          ),
          const SizedBox(height: 18),
          _QuickShortcuts(
            onTap: (item) {
              if (item == 'Offers') {
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const OffersPage(),
                ));
              } else if (item == 'Community') {
                setState(() => _currentIndex = 3);
              } else if (item == 'Nearby') {
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const NearbyBusinessesPage(),
                ));
              } else if (item == 'Products') {
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const ProductsPage(),
                ));
              } else if (item == 'Services') {
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const ServiceListPage(),
                ));
              } else if (item == 'Saved') {
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const FavoritesPage(),
                ));
              } else {
                setState(() => _currentIndex = 1);
              }
            },
          ),
          const SizedBox(height: 24),
          _SectionHeading(
            title: "Today's best offers",
            action: 'See all',
            onAction: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const OffersPage()),
            ),
          ),
          const SizedBox(height: 12),
          offers.when(
            loading: () => const _LoadingStrip(height: 128),
            error: (error, stack) => _InlineState(
              message: 'Offers could not be loaded.',
              onRetry: () => ref.invalidate(_homeOffersProvider),
            ),
            data: (items) => items.isEmpty
                ? const _EmptyStrip(
                    icon: Icons.local_offer_outlined,
                    title: 'No active offers right now',
                    subtitle: 'New public offers from local businesses will show here.',
                  )
                : SizedBox(
                    height: 142,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, index) => _OfferHighlight(
                        offer: items[index],
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const OffersPage(),
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 24),
          _SectionHeading(
            title: 'Nearby businesses',
            action: 'See all',
            onAction: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NearbyBusinessesPage())),
          ),
          const SizedBox(height: 12),
          nearbyBusinesses.when(
            loading: () => const _LoadingStrip(height: 150),
            error: (error, stack) => _InlineState(
              message: 'Nearby businesses could not be loaded.',
              onRetry: () => ref.invalidate(nearbyBusinessesProvider),
            ),
            data: (items) {
              if (ref.watch(selectedLocationProvider) == null) {
                return const _EmptyStrip(
                  icon: Icons.location_searching_rounded,
                  title: 'Choose your location',
                  subtitle: 'Set your current location to discover approved businesses in your state.',
                );
              }
              if (items.isEmpty) {
                return const _EmptyStrip(
                  icon: Icons.storefront_outlined,
                  title: 'No nearby businesses yet',
                  subtitle: 'There are no approved businesses with a mapped branch in this state yet.',
                );
              }
              return Column(
                children: items.take(10).map((business) => _NearbyBusinessCard(
                  business: business,
                  onTap: () => context.push('/business/${business.businessId}'),
                )).toList(),
              );
            },
          ),
          const SizedBox(height: 24),
          _SectionHeading(title: 'Explore categories'),
          const SizedBox(height: 12),
          categories.when(
            loading: () => const _LoadingStrip(height: 98),
            error: (error, stack) => _InlineState(
              message: 'Categories could not be loaded.',
              onRetry: () => ref.invalidate(_homeCategoriesProvider),
            ),
            data: (items) => items.isEmpty
                ? const _EmptyStrip(
                    icon: Icons.grid_view_rounded,
                    title: 'Categories will appear here',
                    subtitle: 'Explore business types as categories become available.',
                  )
                : Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: items.map((category) {
                      final name =
                          category['category_name']?.toString() ?? 'Category';
                      return ActionChip(
                        avatar: Icon(_categoryIcon(category['icon_name']?.toString()), size: 17),
                        label: Text(name),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => SearchPage(
                              initialQuery: name,
                              initialEntityType: 'business',
                              initialCategoryId: category['id']?.toString(),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
          const SizedBox(height: 24),
          _SectionHeading(
            title: 'Trending Products',
            action: 'Explore',
            onAction: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const ProductsPage(),
            )),
          ),
          const SizedBox(height: 12),
          products.when(
            loading: () => const _LoadingStrip(height: 180),
            error: (error, stack) => _InlineState(
              message: 'Products could not be loaded.',
              onRetry: () => ref.invalidate(_homeProductsProvider),
            ),
            data: (items) => items.isEmpty
                ? const _EmptyStrip(
                    icon: Icons.inventory_2_outlined,
                    title: 'No products to show yet',
                    subtitle: 'Products published by businesses will appear here.',
                  )
                : SizedBox(
                    height: 190,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, index) => _HomeProductPreviewCard(
                        product: items[index],
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => ProductDetailsPage(productId: items[index]['id'].toString()),
                        )),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 24),
          _SectionHeading(
            title: 'Recommended for you',
            action: 'See all',
            onAction: () => setState(() => _currentIndex = 1),
          ),
          const SizedBox(height: 10),
          businesses.when(
            loading: () => const _LoadingStrip(height: 100),
            error: (error, stack) => const SizedBox.shrink(),
            data: (items) {
              final ranked = [...items]
                ..sort((a, b) => b.averageRating.compareTo(a.averageRating));
              if (ranked.isEmpty) return const SizedBox.shrink();
              return Column(
                children: ranked.take(5).map((business) => _RecommendedBusiness(
                  business: business,
                  onTap: () => context.push('/business/${business.id}'),
                )).toList(),
              );
            },
          ),
          const SizedBox(height: 24),
          _SectionHeading(
            title: 'Latest Community Posts',
            action: 'Open feed',
            onAction: () => setState(() => _currentIndex = 3),
          ),
          const SizedBox(height: 10),
          communityPreview.when(
            loading: () => const _LoadingStrip(height: 110),
            error: (error, stack) => _InlineState(
              message: 'Community posts could not be loaded.',
              onRetry: () => ref.invalidate(_homeCommunityPreviewProvider),
            ),
            data: (items) => items.isEmpty
                ? const _EmptyStrip(
                    icon: Icons.forum_outlined,
                    title: 'No community posts yet',
                    subtitle: 'Business updates will appear here when published.',
                  )
                : Column(
                    children: items.take(5).map((post) => _HomePostPreviewCard(
                      post: post,
                      onTap: () => setState(() => _currentIndex = 3),
                    )).toList(),
                  ),
          ),
          const SizedBox(height: 24),
          _SectionHeading(
            title: 'Your community',
            action: 'Open feed',
            onAction: () => setState(() => _currentIndex = 3),
          ),
          const SizedBox(height: 10),
          _CommunityPrompt(
            onTap: () => setState(() => _currentIndex = 3),
          ),
        ],
      ),
    );
  }
}

class _NearbyBusinessCard extends StatelessWidget {
  const _NearbyBusinessCard({required this.business, required this.onTap});
  final NearbyBusiness business;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 9),
    child: ListTile(
      onTap: onTap,
      leading: const CircleAvatar(
        backgroundColor: Color(0xFFE1F3F0),
        child: Icon(Icons.storefront_rounded, color: TwimziColors.primary),
      ),
      title: Text(business.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text([
        business.businessType,
        if (business.city.isNotEmpty) business.city,
      ].join(' • ')),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(business.distanceLabel,
            style: const TextStyle(color: TwimziColors.primary, fontWeight: FontWeight.w800)),
          if (business.rating > 0)
            Text('★ ${business.rating.toStringAsFixed(1)}',
              style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    ),
  );
}

IconData _categoryIcon(String? value) {
  switch ((value ?? '').toLowerCase().replaceAll('-', '_')) {
    case 'food': return Icons.restaurant_rounded;
    case 'retail': return Icons.shopping_bag_rounded;
    case 'healthcare': return Icons.medical_services_rounded;
    case 'education': return Icons.school_rounded;
    case 'automotive': return Icons.directions_car_rounded;
    case 'beauty': return Icons.spa_rounded;
    case 'home_services': return Icons.home_repair_service_rounded;
    case 'professional': return Icons.business_center_rounded;
    case 'electronics': return Icons.devices_rounded;
    case 'agriculture': return Icons.agriculture_rounded;
    case 'construction': return Icons.construction_rounded;
    case 'industrial': return Icons.factory_rounded;
    case 'manufacturing': return Icons.precision_manufacturing_rounded;
    case 'fashion': return Icons.checkroom_rounded;
    case 'wholesale': return Icons.inventory_2_rounded;
    default: return Icons.storefront_rounded;
  }
}


class _HomeProductPreviewCard extends StatelessWidget {
  const _HomeProductPreviewCard({required this.product, required this.onTap});
  final Map<String, dynamic> product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final image = product['thumbnail_url']?.toString() ?? '';
    final price = (product['selling_price'] as num?)?.toDouble();
    return SizedBox(
      width: 158,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: image.isEmpty
                  ? const ColoredBox(color: Color(0xFFEAF5F3), child: Icon(Icons.inventory_2_outlined, size: 38))
                  : Image.network(image, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFEAF5F3), child: Icon(Icons.inventory_2_outlined, size: 38))),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(product['product_name']?.toString() ?? 'Product',
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(price == null ? 'Contact for price' : '₹${price.toStringAsFixed(0)}',
                  style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700)),
                Text(product['business_name']?.toString() ?? 'Local business',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _HomePostPreviewCard extends StatelessWidget {
  const _HomePostPreviewCard({required this.post, required this.onTap});
  final Map<String, dynamic> post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      onTap: onTap,
      leading: const CircleAvatar(
        backgroundColor: Color(0xFFE1F3F0),
        child: Icon(Icons.storefront_outlined, color: TwimziColors.primary),
      ),
      title: Text(post['title']?.toString() ?? 'Business update',
        maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
        '${post['business_name'] ?? 'Business'} • ${post['short_description'] ?? post['description'] ?? ''}',
        maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right_rounded),
    ),
  );
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.onMenu,
    required this.onCreate,
    required this.onSearch,
    required this.onNotifications,
    required this.onProfile,
  });

  final VoidCallback onMenu;
  final VoidCallback onCreate;
  final VoidCallback onSearch;
  final VoidCallback onNotifications;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          IconButton(
            tooltip: 'Menu',
            onPressed: onMenu,
            icon: const Icon(Icons.menu_rounded),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset(
                  'assets/logos/twimzi_logo.png',
                  height: 28,
                  alignment: Alignment.centerLeft,
                  errorBuilder: (_, __, ___) => Text(
                    'twimzi',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: TwimziColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const HomeLocationSelector(),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Search',
            onPressed: onSearch,
            icon: const Icon(Icons.search_rounded),
          ),
          IconButton(
            tooltip: 'Create',
            onPressed: onCreate,
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: onNotifications,
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          InkWell(
            onTap: onProfile,
            customBorder: const CircleBorder(),
            child: const CircleAvatar(
              radius: 17,
              backgroundColor: Color(0xFFE1F3F0),
              child: Icon(Icons.person_outline_rounded,
                  color: TwimziColors.primary, size: 20),
            ),
          ),
          const SizedBox(width: 4),
        ],
      );
}

class _QuickShortcuts extends StatelessWidget {
  const _QuickShortcuts({required this.onTap});
  final ValueChanged<String> onTap;

  static const _items = [
    ('Nearby', Icons.near_me_outlined),
    ('Categories', Icons.grid_view_rounded),
    ('Businesses', Icons.storefront_outlined),
    ('Products', Icons.inventory_2_outlined),
    ('Services', Icons.handyman_outlined),
    ('Offers', Icons.local_offer_outlined),
    ('Community', Icons.forum_outlined),
    ('Saved', Icons.bookmark_border_rounded),
  ];

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 82,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 18),
          itemBuilder: (context, index) {
            final item = _items[index];
            return InkWell(
              onTap: () => onTap(item.$1),
              child: SizedBox(
                width: 62,
                child: Column(
                  children: [
                    Container(
                      height: 48,
                      width: 48,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE7ECEB)),
                      ),
                      child: Icon(item.$2, color: TwimziColors.primary),
                    ),
                    const SizedBox(height: 6),
                    Text(item.$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall),
                  ],
                ),
              ),
            );
          },
        ),
      );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    )),
          ),
          if (action != null)
            TextButton(onPressed: onAction, child: Text(action!)),
        ],
      );
}

class _OfferHighlight extends StatelessWidget {
  const _OfferHighlight({required this.offer, required this.onTap});
  final Map<String, dynamic> offer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final amount = (offer['discount_value'] as num?)?.toDouble() ?? 0;
    final type = offer['discount_type']?.toString();
    final badge = amount > 0
        ? type == 'percentage'
            ? '${amount.toStringAsFixed(0)}% OFF'
            : '₹${amount.toStringAsFixed(0)} OFF'
        : (offer['offer_type']?.toString() ?? 'SPECIAL OFFER');
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 270,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [TwimziColors.primary, TwimziColors.primaryDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(badge,
              style: const TextStyle(
                color: Color(0xFFFFD2A6),
                fontWeight: FontWeight.w800,
              )),
          const Spacer(),
          Text(offer['title']?.toString() ?? 'Special offer',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  )),
          const SizedBox(height: 5),
          Text(
            (offer['short_description'] ?? '').toString(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70),
          ),
          ],
          ),
        ),
      ),
    );
  }
}

class _BusinessCard extends StatelessWidget {
  const _BusinessCard({required this.business, required this.onTap});
  final BusinessModel business;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 224,
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: const Color(0xFFE1F3F0),
                        foregroundColor: TwimziColors.primary,
                        child: Text(business.businessName.isEmpty
                            ? 'B'
                            : business.businessName[0].toUpperCase()),
                      ),
                      const Spacer(),
                      if (business.verificationStatus.toLowerCase() == 'verified')
                        const Icon(Icons.verified_rounded,
                            color: TwimziColors.primary, size: 19),
                    ],
                  ),
                  const Spacer(),
                  Text(business.businessName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          )),
                  const SizedBox(height: 4),
                  Text(business.businessType,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          size: 16, color: TwimziColors.accent),
                      const SizedBox(width: 3),
                      Text(business.averageRating.toStringAsFixed(1)),
                      const SizedBox(width: 5),
                      Text('(${business.totalReviews})',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _RecommendedBusiness extends StatelessWidget {
  const _RecommendedBusiness({required this.business, required this.onTap});
  final BusinessModel business;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          onTap: onTap,
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFE1F3F0),
            foregroundColor: TwimziColors.primary,
            child: Text(business.businessName.isEmpty
                ? 'B'
                : business.businessName[0].toUpperCase()),
          ),
          title: Text(business.businessName,
              maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(business.businessType),
          trailing: const Icon(Icons.chevron_right_rounded),
        ),
      );
}

class _CommunityPrompt extends StatelessWidget {
  const _CommunityPrompt({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFE1F3F0),
                  child: Icon(Icons.forum_outlined,
                      color: TwimziColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('See what your community is sharing',
                          style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 3),
                      Text('Open the community area',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_rounded),
              ],
            ),
          ),
        ),
      );
}

class _LoadingStrip extends StatelessWidget {
  const _LoadingStrip({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: const Center(child: CircularProgressIndicator()),
      );
}

class _EmptyStrip extends StatelessWidget {
  const _EmptyStrip({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE7ECEB)),
        ),
        child: Row(
          children: [
            Icon(icon, color: TwimziColors.primary, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      );
}

class _InlineState extends StatelessWidget {
  const _InlineState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(message)),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      );
}

class _CreateAction extends StatelessWidget {
  const _CreateAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE1F3F0),
          foregroundColor: TwimziColors.primary,
          child: Icon(icon),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        onTap: onTap,
      );
}
