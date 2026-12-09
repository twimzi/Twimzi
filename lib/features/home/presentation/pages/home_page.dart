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
import '../../../search/presentation/pages/search_page.dart';
import '../../../search/presentation/providers/search_provider.dart';
import '../../../product/data/models/product_model.dart';
import '../../../posts/data/models/post_model.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../favorites/presentation/pages/favorites_page.dart';
import '../../../product/presentation/pages/product_list_page.dart';
import '../../../profile/presentation/pages/edit_profile_page.dart';
import '../../../profile/presentation/pages/change_password_page.dart';
import 'twimzi_hub_pages.dart';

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


final _homeProductsProvider = FutureProvider<List<ProductModel>>((ref) async {
  final rows = await Supabase.instance.client
      .from('products')
      .select()
      .eq('is_active', true)
      .isFilter('deleted_at', null)
      .order('is_featured', ascending: false)
      .order('created_at', ascending: false)
      .limit(10);
  return (rows as List).cast<Map<String, dynamic>>()
      .map(ProductModel.fromJson).toList(growable: false);
});

final _homePostsProvider = FutureProvider<List<PostModel>>((ref) async {
  final rows = await Supabase.instance.client
      .from('posts')
      .select()
      .eq('is_active', true)
      .order('created_at', ascending: false)
      .limit(6);
  return (rows as List).cast<Map<String, dynamic>>()
      .map(PostModel.fromJson).toList(growable: false);
});

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _currentIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void _selectTab(int index) => setState(() => _currentIndex = index);

  void _openMenu() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * .78,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
            children: [
              Text('Explore Twimzi',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              _MenuSection(title: 'DISCOVER', children: [
                _MenuItem(icon: Icons.search_rounded, title: 'Search everything',
                  subtitle: 'Businesses, products and services',
                  onTap: () => _menuNavigate(sheetContext, 1)),
                _MenuItem(icon: Icons.local_offer_outlined, title: 'Offers',
                  onTap: () => _menuPush(sheetContext, const OffersPage())),
                _MenuItem(icon: Icons.bookmark_border_rounded, title: 'Saved',
                  onTap: () => _menuPush(sheetContext, const FavoritesPage())),
                _MenuItem(icon: Icons.forum_outlined, title: 'Community',
                  onTap: () => _menuNavigate(sheetContext, 2)),
              ]),
              _MenuSection(title: 'MY WORKSPACE', children: [
                _MenuItem(icon: Icons.storefront_outlined, title: 'My businesses',
                  onTap: () => _menuNavigate(sheetContext, 3)),
                _MenuItem(icon: Icons.inventory_2_outlined, title: 'Manage products',
                  subtitle: 'Open products for one of your businesses',
                  onTap: () => _openBusinessProducts(sheetContext)),
                _MenuItem(icon: Icons.handyman_outlined, title: 'Services',
                  subtitle: 'View services published by your businesses',
                  onTap: () => _menuPush(sheetContext, const HubServicesPage())),
                _MenuItem(icon: Icons.newspaper_outlined, title: 'Business News',
                  subtitle: 'Read published business news from Twimzi',
                  onTap: () => _menuPush(sheetContext, const HubNewsPage())),
                _MenuItem(icon: Icons.article_outlined, title: 'Blogs',
                  subtitle: 'Read published articles from Twimzi',
                  onTap: () => _menuPush(sheetContext, const HubBlogsPage())),
              ]),
              _MenuSection(title: 'ACCOUNT & SETTINGS', children: [
                _MenuItem(icon: Icons.person_outline_rounded, title: 'My profile',
                  onTap: () => _menuPush(sheetContext, const ProfilePage())),
                _MenuItem(icon: Icons.edit_outlined, title: 'Edit profile',
                  onTap: () => _menuPush(sheetContext, const EditProfilePage())),
                _MenuItem(icon: Icons.lock_outline_rounded, title: 'Change password',
                  onTap: () => _menuPush(sheetContext, const ChangePasswordPage())),
                _MenuItem(icon: Icons.notifications_outlined, title: 'Notifications',
                  subtitle: 'View and manage your activity alerts',
                  onTap: () => _menuPush(sheetContext, const HubNotificationsPage())),
                _MenuItem(icon: Icons.settings_outlined, title: 'Settings',
                  subtitle: 'Notification and privacy preferences',
                  onTap: () => _menuPush(sheetContext, const HubSettingsPage())),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  void _menuNavigate(BuildContext sheetContext, int tab) {
    Navigator.pop(sheetContext);
    setState(() => _currentIndex = tab);
  }

  void _menuPush<T extends Widget>(BuildContext sheetContext, T page) {
    Navigator.pop(sheetContext);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => page,
    ));
  }

  Future<void> _openBusinessProducts(BuildContext sheetContext) async {
    Navigator.pop(sheetContext);
    final businesses = await ref.read(myBusinessesProvider.future);
    if (!mounted) return;
    if (businesses.isEmpty) {
      setState(() => _currentIndex = 3);
      _showMessage('Add a business first to manage its products.');
      return;
    }
    final selected = businesses.length == 1
        ? businesses.first
        : await showModalBottomSheet<dynamic>(
            context: context,
            showDragHandle: true,
            builder: (context) => SafeArea(
              child: ListView(
                shrinkWrap: true,
                children: [
                  const ListTile(title: Text('Choose a business')),
                  ...businesses.map((business) => ListTile(
                    leading: const Icon(Icons.storefront_outlined),
                    title: Text(business.businessName),
                    onTap: () => Navigator.pop(context, business),
                  )),
                ],
              ),
            ),
          );
    if (!mounted || selected == null) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ProductListPage(businessId: selected.id),
    ));
  }

  Future<void> _refresh() async {
    ref.invalidate(businessesProvider);
    ref.invalidate(_homeCategoriesProvider);
    ref.invalidate(_homeOffersProvider);
    ref.invalidate(_homeProductsProvider);
    ref.invalidate(_homePostsProvider);
    await Future.wait([
      ref.read(businessesProvider.future),
      ref.read(_homeCategoriesProvider.future),
      ref.read(_homeOffersProvider.future),
      ref.read(_homeProductsProvider.future),
      ref.read(_homePostsProvider.future),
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
                  _showMessage('Post creation is not connected to this navigation yet.');
                },
              ),
              _CreateAction(
                icon: Icons.add_a_photo_outlined,
                title: 'Add a story',
                subtitle: 'Share a 24-hour business story',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showMessage('Story creation is not connected to this navigation yet.');
                },
              ),
              _CreateAction(
                icon: Icons.inventory_2_outlined,
                title: 'Add a product',
                subtitle: 'Manage products from your business dashboard',
                onTap: () {
                  Navigator.pop(sheetContext);
                  setState(() => _currentIndex = 4);
                },
              ),
              _CreateAction(
                icon: Icons.local_offer_outlined,
                title: 'Create an offer',
                subtitle: 'Publish an offer for your customers',
                onTap: () {
                  Navigator.pop(sheetContext);
                  setState(() => _currentIndex = 4);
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
      1 => const SearchPage(),
      2 => const _CommunityFeedPage(),
      3 => const BusinessPage(),
      _ => _homeTab(),
    };

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: TwimziColors.background,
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
            icon: Icon(Icons.forum_outlined),
            selectedIcon: Icon(Icons.forum_rounded),
            label: 'Community',
          ),
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront_rounded),
            label: 'Business',
          ),
        ],
      ),
      body: SafeArea(child: page),
    );
  }

  Widget _homeTab() {
    final businesses = ref.watch(businessesProvider);
    final categories = ref.watch(_homeCategoriesProvider);
    final offers = ref.watch(_homeOffersProvider);
    final products = ref.watch(_homeProductsProvider);
    final posts = ref.watch(_homePostsProvider);
    final profile = ref.watch(profileProvider);

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        children: [
          _HomeHeader(
            onMenu: _openMenu,
            onCreate: _showCreateSheet,
            onNotifications: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const HubNotificationsPage()),
            ),
            profilePhoto: profile.valueOrNull?.profilePhotoUrl,
            onProfile: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ProfilePage(),
              ),
            ),
          ),
          const SizedBox(height: 18),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _currentIndex = 1),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE7ECEB)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded,
                      color: TwimziColors.textSecondary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Search businesses, products, services...',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: TwimziColors.textSecondary,
                          ),
                    ),
                  ),
                  const Icon(Icons.tune_rounded,
                      color: TwimziColors.textSecondary),
                ],
              ),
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
                      itemBuilder: (context, index) =>
                          _OfferHighlight(offer: items[index]),
                    ),
                  ),
          ),
          const SizedBox(height: 24),
          _SectionHeading(
            title: 'Offers for You',
            action: 'See all',
            onAction: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const OffersPage()),
            ),
          ),
          const SizedBox(height: 12),
          offers.when(
            loading: () => const _LoadingStrip(height: 112),
            error: (error, stack) => _InlineState(
              message: 'Offers could not be loaded.',
              onRetry: () => ref.invalidate(_homeOffersProvider),
            ),
            data: (items) {
              final selected = items.where((item) => item['is_featured'] != true).take(5).toList();
              if (selected.isEmpty) {
                return const _EmptyStrip(
                  icon: Icons.redeem_outlined,
                  title: 'Offers for you will appear here',
                  subtitle: 'Discover more public offers from local businesses.',
                );
              }
              return SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: selected.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, index) => _OfferForYouCard(offer: selected[index]),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          _SectionHeading(
            title: 'Nearby businesses',
            action: 'Explore',
            onAction: () => setState(() => _currentIndex = 1),
          ),
          const SizedBox(height: 12),
          businesses.when(
            loading: () => const _LoadingStrip(height: 184),
            error: (error, stack) => _InlineState(
              message: 'Businesses could not be loaded.',
              onRetry: () => ref.invalidate(businessesProvider),
            ),
            data: (items) {
              final active = items
                  .where((item) => item.isActive && item.deletedAt == null)
                  .toList();
              if (active.isEmpty) {
                return const _EmptyStrip(
                  icon: Icons.storefront_outlined,
                  title: 'No businesses to show yet',
                  subtitle: 'Businesses will appear here when they are available.',
                );
              }
              return SizedBox(
                height: 184,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: active.length > 10 ? 10 : active.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, index) => _BusinessCard(
                    business: active[index],
                    onTap: () => context.push('/business/${active[index].id}'),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          _SectionHeading(
            title: 'Explore by category',
            action: 'See all',
            onAction: () => setState(() => _currentIndex = 1),
          ),
          const SizedBox(height: 12),
          categories.when(
            loading: () => const _LoadingStrip(height: 188),
            error: (error, stack) => _InlineState(
              message: 'Categories could not be loaded.',
              onRetry: () => ref.invalidate(_homeCategoriesProvider),
            ),
            data: (items) => items.isEmpty
                ? const _EmptyStrip(
                    icon: Icons.grid_view_rounded,
                    title: 'Categories are coming soon',
                    subtitle: 'Business categories will appear here as they become available.',
                  )
                : GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      mainAxisExtent: 88,
                    ),
                    itemBuilder: (context, index) {
                      final category = items[index];
                      final name = category['category_name']?.toString().trim();
                      final label = (name == null || name.isEmpty) ? 'Category' : name;
                      final iconName = category['icon_name']?.toString() ?? '';
                      return _HomeCategoryCard(
                        name: label,
                        icon: _homeCategoryIcon(iconName, label),
                        onTap: () {
                          ref.read(searchProvider.notifier).search(label);
                          setState(() => _currentIndex = 1);
                        },
                      );
                    },
                  ),
          ),          const SizedBox(height: 24),
          _SectionHeading(
            title: 'Trending Products',
            action: 'Explore',
            onAction: () => setState(() => _currentIndex = 1),
          ),
          const SizedBox(height: 12),
          products.when(
            loading: () => const _LoadingStrip(height: 190),
            error: (error, stack) => _InlineState(
              message: 'Products could not be loaded.',
              onRetry: () => ref.invalidate(_homeProductsProvider),
            ),
            data: (items) {
              final active = items.where((item) => item.isActive && item.deletedAt == null).toList();
              if (active.isEmpty) {
                return const _EmptyStrip(
                  icon: Icons.inventory_2_outlined,
                  title: 'No products to show yet',
                  subtitle: 'Products published by businesses will appear here.',
                );
              }
              return SizedBox(
                height: 190,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: active.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, index) => _HomeProductCard(product: active[index]),
                ),
              );
            },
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
            action: 'Open community',
            onAction: () => setState(() => _currentIndex = 3),
          ),
          const SizedBox(height: 10),
          posts.when(
            loading: () => const _LoadingStrip(height: 120),
            error: (error, stack) => _InlineState(
              message: 'Community posts could not be loaded.',
              onRetry: () => ref.invalidate(_homePostsProvider),
            ),
            data: (items) => items.isEmpty
                ? const _EmptyStrip(
                    icon: Icons.forum_outlined,
                    title: 'No community posts yet',
                    subtitle: 'Business updates will appear here when published.',
                  )
                : Column(
                    children: items.take(4).map((post) => _HomePostCard(post: post)).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}


class _CommunityFeedPage extends ConsumerWidget {
  const _CommunityFeedPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(_homePostsProvider);
    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(title: const Text('Community')),
      body: feed.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(_homePostsProvider),
            child: const Text('Retry loading community posts'),
          ),
        ),
        data: (items) => items.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Text(
                    'No community posts yet. Business updates will appear here when published.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : RefreshIndicator(
                onRefresh: () async => ref.invalidate(_homePostsProvider),
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (context, index) => _HomePostCard(
                    post: items[index],
                    onTap: () {},
                  ),
                ),
              ),
      ),
    );
  }
}


class _MenuSection extends StatelessWidget {
  const _MenuSection({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(left: 12, bottom: 7),
        child: Text(title, style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: TwimziColors.textSecondary, fontWeight: FontWeight.w800,
          letterSpacing: 1.1)),
      ),
      Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      ),
    ]),
  );
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.enabled = true,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) => ListTile(
    enabled: enabled,
    leading: Icon(icon, color: enabled ? TwimziColors.primary : TwimziColors.textHint),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
    subtitle: subtitle == null ? null : Text(subtitle!),
    trailing: enabled
      ? const Icon(Icons.chevron_right_rounded, size: 20)
      : const Text('Soon', style: TextStyle(fontSize: 11, color: TwimziColors.textHint)),
    onTap: enabled ? onTap : null,
  );
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.onMenu,
    required this.onCreate,
    required this.onNotifications,
    required this.onProfile,
    required this.profilePhoto,
  });

  final VoidCallback onMenu;
  final VoidCallback onCreate;
  final VoidCallback onNotifications;
  final VoidCallback onProfile;
  final String? profilePhoto;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          IconButton(
            tooltip: 'More options',
            onPressed: onMenu,
            icon: const Icon(Icons.more_vert_rounded),
          ),
          Expanded(
            child: Image.asset(
              'assets/logos/twimzi_logo.png',
              height: 36,
              alignment: Alignment.centerLeft,
              errorBuilder: (_, __, ___) => Text(
                'twimzi',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: TwimziColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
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
            child: CircleAvatar(
              radius: 17,
              backgroundColor: const Color(0xFFE1F3F0),
              backgroundImage: profilePhoto != null && profilePhoto!.isNotEmpty
                  ? NetworkImage(profilePhoto!)
                  : null,
              child: profilePhoto == null || profilePhoto!.isEmpty
                  ? const Icon(Icons.person_outline_rounded,
                      color: TwimziColors.primary, size: 20)
                  : null,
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

IconData _homeCategoryIcon(String iconName, String categoryName) {
  final key = '${iconName}_${categoryName}'.toLowerCase();
  if (key.contains('food') || key.contains('restaurant') || key.contains('cafe')) {
    return Icons.restaurant_rounded;
  }
  if (key.contains('health') || key.contains('medical') || key.contains('doctor')) {
    return Icons.health_and_safety_rounded;
  }
  if (key.contains('education') || key.contains('school') || key.contains('training')) {
    return Icons.school_rounded;
  }
  if (key.contains('fashion') || key.contains('clothing') || key.contains('apparel')) {
    return Icons.checkroom_rounded;
  }
  if (key.contains('beauty') || key.contains('salon') || key.contains('spa')) {
    return Icons.spa_rounded;
  }
  if (key.contains('home') || key.contains('furniture') || key.contains('interior')) {
    return Icons.chair_alt_rounded;
  }
  if (key.contains('auto') || key.contains('vehicle') || key.contains('car')) {
    return Icons.directions_car_rounded;
  }
  if (key.contains('agri') || key.contains('farm')) {
    return Icons.agriculture_rounded;
  }
  if (key.contains('professional') || key.contains('legal') || key.contains('finance')) {
    return Icons.business_center_rounded;
  }
  if (key.contains('shopping') || key.contains('retail') || key.contains('store')) {
    return Icons.shopping_bag_rounded;
  }
  if (key.contains('technology') || key.contains('tech') || key.contains('software')) {
    return Icons.devices_rounded;
  }
  if (key.contains('travel') || key.contains('hotel') || key.contains('tour')) {
    return Icons.flight_takeoff_rounded;
  }
  return Icons.category_rounded;
}

class _HomeCategoryCard extends StatelessWidget {
  const _HomeCategoryCard({
    required this.name,
    required this.icon,
    required this.onTap,
  });

  final String name;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE7ECEB)),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5F4F1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: TwimziColors.primary, size: 23),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                        ),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: TwimziColors.textHint,
                ),
              ],
            ),
          ),
        ),
      );
}

class _OfferHighlight extends StatelessWidget {
  const _OfferHighlight({required this.offer});
  final Map<String, dynamic> offer;

  @override
  Widget build(BuildContext context) {
    final amount = (offer['discount_value'] as num?)?.toDouble() ?? 0;
    final type = offer['discount_type']?.toString();
    final badge = amount > 0
        ? type == 'percentage'
            ? '${amount.toStringAsFixed(0)}% OFF'
            : '₹${amount.toStringAsFixed(0)} OFF'
        : (offer['offer_type']?.toString() ?? 'SPECIAL OFFER');
    return Container(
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


class _OfferForYouCard extends StatelessWidget {
  const _OfferForYouCard({required this.offer});
  final Map<String, dynamic> offer;

  @override
  Widget build(BuildContext context) {
    final amount = (offer['discount_value'] as num?)?.toDouble() ?? 0;
    final type = offer['discount_type']?.toString();
    final discount = amount <= 0 ? 'DEAL' : type == 'percentage'
        ? '${amount.toStringAsFixed(0)}%' : '₹${amount.toStringAsFixed(0)}';
    return SizedBox(
      width: 224,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(children: [
            Container(
              width: 52, height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1E8),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Text(discount, style: const TextStyle(
                color: TwimziColors.accent, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(offer['title']?.toString() ?? 'Offer',
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),
                const Text('View offer', style: TextStyle(
                  color: TwimziColors.primary, fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            )),
          ]),
        ),
      ),
    );
  }
}

class _HomeProductCard extends StatelessWidget {
  const _HomeProductCard({required this.product});
  final ProductModel product;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 150,
    child: Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Container(
          width: double.infinity,
          color: const Color(0xFFF1F5F9),
          child: product.thumbnailUrl != null && product.thumbnailUrl!.isNotEmpty
            ? Image.network(product.thumbnailUrl!, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.inventory_2_outlined, size: 34))
            : const Icon(Icons.inventory_2_outlined, size: 34, color: TwimziColors.textHint),
        )),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(product.productName, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(product.sellingPrice > 0
              ? '₹${product.sellingPrice.toStringAsFixed(0)}' : 'Contact for price',
              style: const TextStyle(color: TwimziColors.primary, fontWeight: FontWeight.w800)),
          ]),
        ),
      ]),
    ),
  );
}

class _HomePostCard extends StatelessWidget {
  const _HomePostCard({required this.post, this.onTap});
  final PostModel post;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const CircleAvatar(radius: 16, backgroundColor: Color(0xFFE1F3F0),
            child: Icon(Icons.storefront_rounded, size: 17, color: TwimziColors.primary)),
          const SizedBox(width: 9),
          const Expanded(child: Text('Business update', style: TextStyle(fontWeight: FontWeight.w800))),
          Text(_homeTimeAgo(post.createdAt),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: TwimziColors.textSecondary)),
        ]),
        if (post.title.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(post.title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
        ],
        if (post.description.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(post.description, maxLines: 3, overflow: TextOverflow.ellipsis),
        ],
        if (post.images.isNotEmpty) ...[
          const SizedBox(height: 10),
          ClipRRect(borderRadius: BorderRadius.circular(12),
            child: AspectRatio(aspectRatio: 16 / 9,
              child: Image.network(post.images.first, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const ColoredBox(
                  color: Color(0xFFF1F5F9), child: Icon(Icons.image_not_supported_outlined)))),
          ),
        ],
      ]),
    ),
    ),
  );
}

String _homeTimeAgo(DateTime date) {
  final d = DateTime.now().difference(date);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inHours < 1) return '${d.inMinutes}m ago';
  if (d.inDays < 1) return '${d.inHours}h ago';
  if (d.inDays < 7) return '${d.inDays}d ago';
  return '${date.day}/${date.month}/${date.year}';
}
