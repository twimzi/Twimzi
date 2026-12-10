import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../business/data/models/business_model.dart';
import '../../../business/presentation/providers/business_provider.dart';
import '../../../business/presentation/pages/business_page.dart';
import '../../../business/presentation/pages/business_detail_page.dart';
import '../../../offers/presentation/pages/offers_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../search/presentation/pages/search_page.dart';
import '../../../search/presentation/providers/search_provider.dart';
import '../../../product/data/models/product_model.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import '../../../community/presentation/pages/community_composer_page.dart';
import '../../../favorites/presentation/pages/favorites_page.dart';
import '../../../product/presentation/pages/product_list_page.dart';
import '../../../product/presentation/pages/products_page.dart';
import '../../../service/presentation/pages/service_list_page.dart';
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
      ;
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
  final rows = await Supabase.instance.client.rpc('get_public_products', params: {
    'p_search': null,
    'p_limit': 10,
    'p_offset': 0,
  });
  return (rows as List).cast<Map<String, dynamic>>()
      .map(ProductModel.fromJson).toList(growable: false);
});

final _homePostsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final client = Supabase.instance.client;
  List<Map<String, dynamic>> posts;
  try {
    final rows = await client.rpc('get_public_business_feed', params: {
      'p_limit': 48,
      'p_offset': 0,
    });
    posts = (rows as List).cast<Map<String, dynamic>>();
  } catch (_) {
    // Keep the current production RPC path working until the proposed
    // single-call feed function is approved and deployed.
    final businessRows = await client.rpc('get_public_businesses', params: {
      'p_search': null, 'p_limit': 24, 'p_offset': 0,
    });
    final businesses = (businessRows as List).cast<Map<String, dynamic>>();
    final batches = await Future.wait(businesses.map((business) async {
      final rows = await client.rpc('get_public_business_posts', params: {
        'p_business_id': business['id'], 'p_limit': 8, 'p_offset': 0,
      });
      return (rows as List).cast<Map<String, dynamic>>().map((post) => {
        ...post,
        'business_name': business['business_name'] ?? 'Business',
      }).toList();
    }));
    posts = batches.expand((batch) => batch).toList();
    posts.sort((a, b) {
      final pinned = (b['is_pinned'] == true ? 1 : 0) - (a['is_pinned'] == true ? 1 : 0);
      if (pinned != 0) return pinned;
      final featured = (b['is_featured'] == true ? 1 : 0) - (a['is_featured'] == true ? 1 : 0);
      if (featured != 0) return featured;
      final ad = DateTime.tryParse((a['published_at'] ?? a['created_at']).toString()) ?? DateTime(2000);
      final bd = DateTime.tryParse((b['published_at'] ?? b['created_at']).toString()) ?? DateTime(2000);
      return bd.compareTo(ad);
    });
    posts = posts.take(48).toList();
  }
  final ids = posts.map((post) => post['id']).whereType<String>().toList();
  if (ids.isNotEmpty) {
    final links = await client.from('business_post_media')
        .select('post_id,media_id,sort_order')
        .inFilter('post_id', ids)
        .eq('is_active', true)
        .order('sort_order');
    final mediaIds = (links as List)
        .map((row) => row['media_id'])
        .whereType<String>()
        .toSet()
        .toList();
    if (mediaIds.isNotEmpty) {
      final mediaRows = await client.from('media')
          .select('id,object_path,mime_type,is_public')
          .inFilter('id', mediaIds)
          .eq('is_public', true);
      final mediaById = {
        for (final media in (mediaRows as List).cast<Map<String, dynamic>>())
          media['id']: media,
      };
      final imageByPost = <String, String>{};
      for (final link in (links as List).cast<Map<String, dynamic>>()) {
        final postId = link['post_id']?.toString();
        final media = mediaById[link['media_id']];
        final objectPath = media?['object_path']?.toString();
        if (postId != null && objectPath != null &&
            (media?['mime_type']?.toString() ?? '').startsWith('image/')) {
          imageByPost.putIfAbsent(postId, () =>
              'https://twimzi-media.twimziofficial.workers.dev/media/$objectPath');
        }
      }
      for (final post in posts) {
        post['image_url'] = imageByPost[post['id']?.toString()];
      }
    }
  }
  return posts;
});

final _homeStoriesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final rows = await Supabase.instance.client.rpc(
    'get_public_business_stories', params: {'p_limit': 24},
  );
  return (rows as List).cast<Map<String, dynamic>>();
});

final _nearbyPublicBranchesProvider = FutureProvider.family<
    List<Map<String, dynamic>>, ({double latitude, double longitude})>(
  (ref, point) async {
    final client = Supabase.instance.client;
    final allRows = <Map<String, dynamic>>[];
    var offset = 0;
    while (true) {
      final rows = await client.rpc(
        'get_nearby_public_business_branches',
        params: {
          'p_latitude': point.latitude,
          'p_longitude': point.longitude,
          'p_search': null,
          'p_limit': 100,
          'p_offset': offset,
        },
      );
      final page = (rows as List).cast<Map<String, dynamic>>();
      allRows.addAll(page);
      if (page.length < 100) break;
      offset += page.length;
    }
    return allRows;
  },
);

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _currentIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  double? _latitude;
  double? _longitude;
  String _locationLabel = 'Set your location';
  bool _locationBusy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _restoreLocation());
  }

  Future<void> _restoreLocation() async {
    final preferences = await SharedPreferences.getInstance();
    final latitude = preferences.getDouble('twimzi.discovery.latitude');
    final longitude = preferences.getDouble('twimzi.discovery.longitude');
    final label = preferences.getString('twimzi.discovery.label');
    if (latitude != null && longitude != null && mounted) {
      setState(() { _latitude = latitude; _longitude = longitude; _locationLabel = label ?? 'Saved location'; });
      return;
    }
    await _loadCurrentLocation(showErrors: false);
  }

  Future<void> _loadCurrentLocation({bool showErrors = true}) async {
    if (_locationBusy) return;
    setState(() => _locationBusy = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (showErrors && mounted) _showMessage('Turn on device location to find nearby businesses.');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        if (showErrors && mounted) _showMessage('Location permission is needed for nearby discovery.');
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      var label = 'Current location';
      try {
        final places = await Geocoding().placemarkFromCoordinates(position.latitude, position.longitude);
        if (places.isNotEmpty) {
          final p = places.first;
          label = [p.subLocality, p.locality, p.administrativeArea]
              .where((v) => v != null && v.trim().isNotEmpty).take(2).join(', ');
          if (label.isEmpty) label = 'Current location';
        }
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        _locationLabel = label;
      });
      final preferences = await SharedPreferences.getInstance();
      await preferences.setDouble('twimzi.discovery.latitude', position.latitude);
      await preferences.setDouble('twimzi.discovery.longitude', position.longitude);
      await preferences.setString('twimzi.discovery.label', label);
    } catch (error) {
      if (showErrors && mounted) _showMessage('Could not detect location: $error');
    } finally {
      if (mounted) setState(() => _locationBusy = false);
    }
  }

  Future<void> _chooseLocation() async {
    final controller = TextEditingController();
    final address = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.of(sheetContext).viewInsets.bottom + 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Choose your location', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('Search a city, locality or complete address.'),
            const SizedBox(height: 14),
            TextField(controller: controller, autofocus: true, textInputAction: TextInputAction.search,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'e.g. Sarabha Nagar, Ludhiana', border: OutlineInputBorder()),
              onSubmitted: (value) => Navigator.pop(sheetContext, value.trim()),
            ),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: () => Navigator.pop(sheetContext, controller.text.trim()),
              icon: const Icon(Icons.location_searching), label: const Text('Use this location'),
            )),
            TextButton.icon(onPressed: () => Navigator.pop(sheetContext, '__CURRENT__'),
              icon: const Icon(Icons.my_location), label: const Text('Use my current location')),
          ]),
        ),
      ),
    );
    controller.dispose();
    if (!mounted || address == null || address.isEmpty) return;
    if (address == '__CURRENT__') {
      await _loadCurrentLocation();
      return;
    }
    setState(() => _locationBusy = true);
    try {
      final matches = await Geocoding().locationFromAddress(address);
      if (matches.isEmpty) throw Exception('No matching location found.');
      final point = matches.first;
      var label = address;
      try {
        final places = await Geocoding().placemarkFromCoordinates(point.latitude, point.longitude);
        if (places.isNotEmpty) {
          final p = places.first;
          final resolved = [p.subLocality, p.locality, p.administrativeArea]
              .where((v) => v != null && v.trim().isNotEmpty).take(2).join(', ');
          if (resolved.isNotEmpty) label = resolved;
        }
      } catch (_) {}
      if (!mounted) return;
      setState(() { _latitude = point.latitude; _longitude = point.longitude; _locationLabel = label; });
      final preferences = await SharedPreferences.getInstance();
      await preferences.setDouble('twimzi.discovery.latitude', point.latitude);
      await preferences.setDouble('twimzi.discovery.longitude', point.longitude);
      await preferences.setString('twimzi.discovery.label', label);
    } catch (error) {
      if (mounted) _showMessage('Location could not be found: $error');
    } finally {
      if (mounted) setState(() => _locationBusy = false);
    }
  }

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
                _MenuItem(icon: Icons.inventory_2_outlined, title: 'Products catalogue',
                  subtitle: 'Browse products from approved businesses',
                  onTap: () => _menuPush(sheetContext, const ProductsPage())),
                _MenuItem(icon: Icons.handyman_outlined, title: 'Services catalogue',
                  subtitle: 'Browse services from approved businesses',
                  onTap: () => _menuPush(sheetContext, const ServiceListPage())),
                _MenuItem(icon: Icons.local_offer_outlined, title: 'Offers',
                  onTap: () => _menuPush(sheetContext, const OffersPage())),
                _MenuItem(icon: Icons.bookmark_border_rounded, title: 'Saved',
                  onTap: () => _menuPush(sheetContext, const FavoritesPage())),
                _MenuItem(icon: Icons.forum_outlined, title: 'Community',
                  onTap: () => _menuNavigate(sheetContext, 2)),
                _MenuItem(icon: Icons.chat_bubble_outline_rounded, title: 'Messages',
                  subtitle: 'Your live conversations',
                  onTap: () => _menuPush(sheetContext, const ChatPage())),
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
    ref.invalidate(_homeStoriesProvider);
    await Future.wait([
      ref.read(businessesProvider.future),
      ref.read(_homeCategoriesProvider.future),
      ref.read(_homeOffersProvider.future),
      ref.read(_homeProductsProvider.future),
      ref.read(_homePostsProvider.future),
      ref.read(_homeStoriesProvider.future),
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
                  Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
                    builder: (_) => const CommunityComposerPage(isStory: false),
                  )).then((created) {
                    if (created == true) {
                      ref.invalidate(_homePostsProvider);
                    }
                  });
                },
              ),
              _CreateAction(
                icon: Icons.add_a_photo_outlined,
                title: 'Add a story',
                subtitle: 'Share a 24-hour business story',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
                    builder: (_) => const CommunityComposerPage(isStory: true),
                  )).then((created) {
                    if (created == true) {
                      ref.invalidate(_homeStoriesProvider);
                    }
                  });
                },
              ),
              _CreateAction(
                icon: Icons.inventory_2_outlined,
                title: 'Add a product',
                subtitle: 'Manage products from your business dashboard',
                onTap: () {
                  _openBusinessProducts(sheetContext);
                },
              ),
              _CreateAction(
                icon: Icons.local_offer_outlined,
                title: 'Create an offer',
                subtitle: 'Publish an offer for your customers',
                onTap: () {
                  Navigator.pop(sheetContext);
                  setState(() => _currentIndex = 3);
                  _showMessage('Open your business workspace to manage offers.');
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
            icon: Icon(Icons.search_rounded),
            selectedIcon: Icon(Icons.search),
            label: 'Search',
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
    final stories = ref.watch(_homeStoriesProvider);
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
            locationLabel: _locationLabel,
            locationBusy: _locationBusy,
            onLocationTap: _chooseLocation,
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
          const SizedBox(height: 10),
          _StoriesTopStrip(stories: stories, onSeeAll: () => setState(() => _currentIndex = 2), onRetry: () => ref.invalidate(_homeStoriesProvider)),
          const SizedBox(height: 18),
          _QuickShortcuts(
            onTap: (item) {
              if (item == 'Offers') {
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const OffersPage(),
                ));
              } else if (item == 'Community') {
                setState(() => _currentIndex = 2);
              } else if (item == 'Saved') {
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const FavoritesPage(),
                ));
              } else if (item == 'Products') {
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const ProductsPage(),
                ));
              } else if (item == 'Services') {
                Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const ServiceListPage(),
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
          const SizedBox(height: 22),

          const SizedBox(height: 24),
          _SectionHeading(
            title: 'Nearby businesses',
            action: 'Explore',
            onAction: () => setState(() => _currentIndex = 1),
          ),
          const SizedBox(height: 12),
          if (_latitude == null || _longitude == null)
            _EmptyStrip(
              icon: Icons.location_off_outlined,
              title: 'Set your location to see nearby businesses',
              subtitle: 'Allow GPS or choose a city/locality to sort businesses by distance.',
            )
          else
            ref.watch(_nearbyPublicBranchesProvider((latitude: _latitude!, longitude: _longitude!))).when(
              loading: () => const _LoadingStrip(height: 184),
              error: (error, stack) => _InlineState(
                message: 'Nearby businesses could not be loaded.',
                onRetry: () => ref.invalidate(_nearbyPublicBranchesProvider((latitude: _latitude!, longitude: _longitude!))),
              ),
              data: (items) => items.isEmpty
                ? const _EmptyStrip(
                    icon: Icons.storefront_outlined,
                    title: 'No businesses with a mapped location yet',
                    subtitle: 'Businesses appear here once their branch location is saved.',
                  )
                : SizedBox(
                    height: 196,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, index) => _NearbyBusinessCard(
                        business: items[index],
                        onTap: () => context.push('/business/${items[index]['business_id']}'),
                      ),
                    ),
                  ),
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
                : SizedBox(
                    height: 108,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final category = items[index];
                        final name = category['category_name']?.toString().trim();
                        final label = (name == null || name.isEmpty) ? 'Category' : name;
                        final iconName = category['icon_name']?.toString() ?? '';
                        return SizedBox(width: 168, child: _HomeCategoryCard(
                          name: label,
                          icon: _homeCategoryIcon(iconName, label),
                          onTap: () {
                            ref.read(searchProvider.notifier).search(label);
                            setState(() => _currentIndex = 1);
                          },
                        ));
                      },
                    ),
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
            onAction: () => setState(() => _currentIndex = 2),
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
                    children: items.take(8).map((post) => _HomePostCard(post: post)).toList(),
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
      appBar: AppBar(title: const Text('Community'), actions: [
        IconButton(onPressed: () => ref.invalidate(_homePostsProvider),
          icon: const Icon(Icons.refresh_rounded)),
      ]),
      body: feed.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: TextButton(
          onPressed: () => ref.invalidate(_homePostsProvider),
          child: const Text('Retry loading community posts'),
        )),
        data: (items) => items.isEmpty
            ? const Center(child: Padding(
                padding: EdgeInsets.all(28),
                child: Text('No community posts found. Published business updates will appear here.',
                  textAlign: TextAlign.center),
              ))
            : RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(_homePostsProvider);
                  await ref.read(_homePostsProvider.future);
                },
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (context, index) => _HomePostCard(post: items[index]),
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
    required this.locationLabel,
    required this.locationBusy,
    required this.onLocationTap,
  });

  final VoidCallback onMenu;
  final VoidCallback onCreate;
  final VoidCallback onNotifications;
  final VoidCallback onProfile;
  final String? profilePhoto;
  final String locationLabel;
  final bool locationBusy;
  final VoidCallback onLocationTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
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
      ),
      const SizedBox(height: 8),
      InkWell(
        onTap: onLocationTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
          child: Row(children: [
            const Icon(Icons.location_on_rounded, size: 18, color: TwimziColors.primary),
            const SizedBox(width: 6),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('YOUR LOCATION', style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: TwimziColors.textSecondary, fontSize: 9, letterSpacing: .8, fontWeight: FontWeight.w700)),
              Text(locationLabel, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
            ])),
            if (locationBusy) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
            else const Icon(Icons.keyboard_arrow_down_rounded, color: TwimziColors.textSecondary),
          ]),
        ),
      ),
    ],
  );
}

class _StoriesTopStrip extends StatelessWidget {
  const _StoriesTopStrip({required this.stories, required this.onSeeAll, required this.onRetry});
  final AsyncValue<List<Map<String, dynamic>>> stories;
  final VoidCallback onSeeAll;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _SectionHeading(title: 'Stories', action: 'See all', onAction: onSeeAll),
    const SizedBox(height: 8),
    stories.when(
      loading: () => const _LoadingStrip(height: 104),
      error: (error, stack) => _InlineState(message: 'Stories could not be loaded.', onRetry: onRetry),
      data: (items) => items.isEmpty
        ? const _EmptyStrip(icon: Icons.auto_stories_outlined, title: 'No active stories yet',
            subtitle: 'Fresh business stories will appear here for 24 hours.')
        : _HomeStoriesStrip(stories: items),
    ),
  ]);
}

class _NearbyBusinessCard extends StatelessWidget {
  const _NearbyBusinessCard({required this.business, required this.onTap});
  final Map<String, dynamic> business;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final distance = (business['distance_meters'] as num?)?.toDouble() ?? 0;
    final distanceLabel = distance < 1000
      ? '${distance.round()} m away'
      : '${(distance / 1000).toStringAsFixed(1)} km away';
    final name = business['business_name']?.toString() ?? 'Business';
    final city = [business['city'], business['state']]
      .where((value) => value != null && value.toString().trim().isNotEmpty).join(', ');
    return SizedBox(width: 224, child: Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const CircleAvatar(backgroundColor: Color(0xFFE1F3F0),
              child: Icon(Icons.storefront_rounded, color: TwimziColors.primary)),
            const Spacer(),
            Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(color: const Color(0xFFE5F4F1), borderRadius: BorderRadius.circular(20)),
              child: Text(distanceLabel, style: const TextStyle(color: TwimziColors.primary, fontSize: 11, fontWeight: FontWeight.w800))),
          ]),
          const Spacer(),
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          if (city.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4),
            child: Text(city, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall)),
          const SizedBox(height: 5),
          const Text('View business', style: TextStyle(color: TwimziColors.primary, fontWeight: FontWeight.w700, fontSize: 12)),
        ]),
      )),
    ));
  }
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
  if (key.contains('manufactur') || key.contains('industrial') || key.contains('factory')) {
    return Icons.factory_rounded;
  }
  if (key.contains('construction') || key.contains('building') || key.contains('hardware')) {
    return Icons.construction_rounded;
  }
  if (key.contains('professional') || key.contains('legal') || key.contains('law')) {
    return Icons.gavel_rounded;
  }
  if (key.contains('finance') || key.contains('account') || key.contains('bank')) {
    return Icons.account_balance_rounded;
  }
  if (key.contains('logistic') || key.contains('transport') || key.contains('delivery')) {
    return Icons.local_shipping_rounded;
  }
  if (key.contains('pet') || key.contains('vet')) {
    return Icons.pets_rounded;
  }
  if (key.contains('sport') || key.contains('fitness') || key.contains('gym')) {
    return Icons.fitness_center_rounded;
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
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE7ECEB)),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5F4F1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: TwimziColors.primary, size: 24),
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

class _HomeStoriesStrip extends StatelessWidget {
  const _HomeStoriesStrip({required this.stories});
  final List<Map<String, dynamic>> stories;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final story in stories) {
      final key = story['business_id']?.toString() ?? story['id'].toString();
      groups.putIfAbsent(key, () => []).add(story);
    }
    final entries = groups.entries.toList();
    return SizedBox(height: 112, child: ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      itemCount: entries.length,
      separatorBuilder: (_, __) => const SizedBox(width: 14),
      itemBuilder: (context, index) {
        final group = entries[index].value;
        final story = group.first;
        final path = story['media_object_path']?.toString() ?? '';
        final url = 'https://twimzi-media.twimziofficial.workers.dev/media/$path';
        final name = story['business_name']?.toString() ?? 'Business';
        return SizedBox(width: 76, child: InkWell(
          onTap: () => showDialog<void>(context: context, barrierColor: Colors.black87,
            builder: (_) => _HomeStoryViewer(stories: group, businessName: name)),
          child: Column(children: [
            Container(padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(shape: BoxShape.circle,
                gradient: LinearGradient(colors: [TwimziColors.primary, Color(0xFFF97316)])),
              child: CircleAvatar(radius: 31, backgroundColor: Colors.white,
                backgroundImage: NetworkImage(url)),
            ),
            const SizedBox(height: 7),
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
          ]),
        ));
      },
    ));
  }
}

class _HomeStoryViewer extends StatefulWidget {
  const _HomeStoryViewer({required this.stories, required this.businessName});
  final List<Map<String, dynamic>> stories;
  final String businessName;

  @override
  State<_HomeStoryViewer> createState() => _HomeStoryViewerState();
}

class _HomeStoryViewerState extends State<_HomeStoryViewer> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final story = widget.stories[_index];
    final path = story['media_object_path']?.toString() ?? '';
    final url = 'https://twimzi-media.twimziofficial.workers.dev/media/$path';
    return Dialog(backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 28),
      child: SizedBox(height: MediaQuery.of(context).size.height * .78,
        child: Stack(fit: StackFit.expand, children: [
          Image.network(url, fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Center(
              child: Icon(Icons.broken_image_outlined, color: Colors.white))),
          Positioned.fill(child: Row(children: [
            Expanded(child: GestureDetector(behavior: HitTestBehavior.translucent,
              onTap: () => setState(() => _index = (_index - 1).clamp(0, widget.stories.length - 1)))),
            Expanded(child: GestureDetector(behavior: HitTestBehavior.translucent,
              onTap: () {
                if (_index < widget.stories.length - 1) setState(() => _index++);
                else Navigator.pop(context);
              })),
          ])),
          Positioned(top: 12, left: 12, right: 12,
            child: Row(children: [
              Expanded(child: Text(widget.businessName,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
              IconButton(onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, color: Colors.white)),
            ])),
          if (story['caption'] != null && story['caption'].toString().isNotEmpty)
            Positioned(bottom: 18, left: 16, right: 16,
              child: Text(story['caption'].toString(),
                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600))),
        ]),
      ),
    );
  }
}

class _HomePostCard extends StatefulWidget {
  const _HomePostCard({required this.post});
  final Map<String, dynamic> post;

  @override
  State<_HomePostCard> createState() => _HomePostCardState();
}

class _HomePostCardState extends State<_HomePostCard> {
  final _client = Supabase.instance.client;
  bool _liked = false;
  bool _saved = false;
  bool _busy = false;
  late int _likes;
  late int _saves;
  late int _shares;

  String get _postId => widget.post['id'].toString();

  @override
  void initState() {
    super.initState();
    _likes = (widget.post['like_count'] as num?)?.toInt() ?? 0;
    _saves = (widget.post['save_count'] as num?)?.toInt() ?? 0;
    _shares = (widget.post['share_count'] as num?)?.toInt() ?? 0;
    _loadInteractionState();
  }

  Future<void> _loadInteractionState() async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    try {
      final likeRow = await _client.from('business_post_likes').select('id')
          .eq('post_id', _postId).eq('profile_id', user.id).maybeSingle();
      final saved = await _client.rpc('is_business_post_saved',
          params: {'p_post_id': _postId});
      if (!mounted) return;
      setState(() {
        _liked = likeRow != null;
        _saved = saved == true;
      });
    } catch (_) {}
  }

  Future<bool> _requireUser() async {
    if (_client.auth.currentUser != null) return true;
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sign in to interact with community posts.')),
    );
    return false;
  }

  Future<void> _toggleLike() async {
    if (_busy || !await _requireUser()) return;
    setState(() => _busy = true);
    try {
      final userId = _client.auth.currentUser!.id;
      await _client.rpc(_liked ? 'unlike_business_post' : 'like_business_post',
          params: {'p_post_id': _postId, 'p_profile_id': userId});
      final count = await _client.rpc('get_business_post_likes_count',
          params: {'p_post_id': _postId});
      if (mounted) setState(() {
        _liked = !_liked;
        _likes = (count as num?)?.toInt() ?? _likes;
      });
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Like could not be updated: $error')),
      );
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _toggleSave() async {
    if (_busy || !await _requireUser()) return;
    setState(() => _busy = true);
    try {
      await _client.rpc(_saved ? 'unsave_business_post' : 'save_business_post',
          params: {'p_post_id': _postId});
      final count = await _client.rpc('get_business_post_save_count',
          params: {'p_post_id': _postId});
      if (mounted) setState(() {
        _saved = !_saved;
        _saves = (count as num?)?.toInt() ?? _saves;
      });
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save could not be updated: $error')),
      );
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _sharePost() async {
    if (_busy || !await _requireUser()) return;
    setState(() => _busy = true);
    try {
      await _client.rpc('share_business_post', params: {
        'p_post_id': _postId, 'p_share_type': 'internal',
      });
      final count = await _client.rpc('get_business_post_share_count',
          params: {'p_post_id': _postId});
      if (mounted) setState(() => _shares = (count as num?)?.toInt() ?? _shares);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post shared to your Twimzi activity.')),
      );
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Post could not be shared: $error')),
      );
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _openComments() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PostCommentsSheet(postId: _postId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final title = post['title']?.toString() ?? '';
    final description = (post['short_description'] ?? post['description'] ?? '').toString();
    final imageUrl = post['image_url']?.toString();
    final date = DateTime.tryParse((post['published_at'] ?? post['created_at']).toString()) ?? DateTime.now();
    final commentCount = (post['comment_count'] as num?)?.toInt() ?? 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          final businessId = post['business_id']?.toString();
          if (businessId != null && businessId.isNotEmpty) {
            Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => BusinessDetailPage(businessId: businessId),
            ));
          }
        },
        child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const CircleAvatar(radius: 18, backgroundColor: Color(0xFFE1F3F0),
              child: Icon(Icons.storefront_rounded, size: 18, color: TwimziColors.primary)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(post['business_name']?.toString() ?? 'Business',
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(_homeTimeAgo(date), style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: TwimziColors.textSecondary)),
            ])),
            if (post['is_pinned'] == true)
              const Icon(Icons.push_pin_rounded, color: TwimziColors.primary, size: 18),
            if (post['is_featured'] == true)
              const Padding(padding: EdgeInsets.only(left: 5),
                child: Icon(Icons.star_rounded, color: Colors.orange, size: 19)),
          ]),
          if (title.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          ],
          if (description.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(description, maxLines: 5, overflow: TextOverflow.ellipsis),
          ],
          if (imageUrl != null && imageUrl.isNotEmpty) ...[
            const SizedBox(height: 12),
            ClipRRect(borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 300),
                child: SizedBox(width: double.infinity,
                  child: Image.network(imageUrl, fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox(height: 120,
                      child: ColoredBox(color: Color(0xFFF1F5F9),
                        child: Icon(Icons.image_not_supported_outlined))),
                  ),
                ),
              ),
            ),
          ],
          const Divider(height: 22),
          Row(children: [
            _PostAction(icon: _liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              label: '$_likes', active: _liked, onTap: _toggleLike),
            _PostAction(icon: Icons.mode_comment_outlined, label: '$commentCount', onTap: _openComments),
            _PostAction(icon: _saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              label: '$_saves', active: _saved, onTap: _toggleSave),
            _PostAction(icon: Icons.share_outlined, label: '$_shares', onTap: _sharePost),
          ]),
          if (_busy) const LinearProgressIndicator(minHeight: 2),
        ]),
        ),
      ),
    );
  }
}

class _PostAction extends StatelessWidget {
  const _PostAction({required this.icon, required this.label, required this.onTap, this.active = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  @override
  Widget build(BuildContext context) => Expanded(child: InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 18, color: active ? Colors.red : TwimziColors.textSecondary),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ]),
    ),
  ));
}

class _PostCommentsSheet extends StatefulWidget {
  const _PostCommentsSheet({required this.postId});
  final String postId;
  @override
  State<_PostCommentsSheet> createState() => _PostCommentsSheetState();
}

class _PostCommentsSheetState extends State<_PostCommentsSheet> {
  final _client = Supabase.instance.client;
  final _controller = TextEditingController();
  late Future<List<Map<String, dynamic>>> _comments;
  bool _sending = false;

  Future<List<Map<String, dynamic>>> _load() async {
    final rows = await _client.rpc('get_public_business_post_comments',
      params: {'p_post_id': widget.postId, 'p_limit': 50, 'p_offset': 0});
    return (rows as List).cast<Map<String, dynamic>>();
  }

  @override
  void initState() { super.initState(); _comments = _load(); }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  Future<void> _send() async {
    final user = _client.auth.currentUser;
    final value = _controller.text.trim();
    if (user == null || value.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await _client.from('business_post_comments').insert({
        'post_id': widget.postId,
        'profile_id': user.id,
        'comment': value,
        'created_by': user.id,
        'status': 'active',
      });
      _controller.clear();
      setState(() => _comments = _load());
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Comment could not be sent: $error')),
      );
    } finally { if (mounted) setState(() => _sending = false); }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(height: MediaQuery.of(context).size.height * .72,
        child: Column(children: [
          Padding(padding: const EdgeInsets.all(16),
            child: Text('Comments', style: Theme.of(context).textTheme.titleLarge)),
          Expanded(child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _comments,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              if (snapshot.hasError) return Center(child: Text('Comments unavailable: ${snapshot.error}'));
              final rows = snapshot.data ?? [];
              if (rows.isEmpty) return const Center(child: Text('Be the first to comment.'));
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: rows.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (context, index) {
                  final row = rows[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                    title: Text(row['comment']?.toString() ?? ''),
                    subtitle: Text(_homeTimeAgo(DateTime.tryParse(row['created_at']?.toString() ?? '') ?? DateTime.now())),
                  );
                },
              );
            },
          )),
          Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(children: [
              Expanded(child: TextField(
                controller: _controller,
                minLines: 1, maxLines: 3,
                decoration: const InputDecoration(hintText: 'Write a comment...', border: OutlineInputBorder()),
              )),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: _sending ? null : _send,
                icon: _sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send_rounded)),
            ]),
          ),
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
