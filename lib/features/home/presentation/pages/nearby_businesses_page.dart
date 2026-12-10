import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/nearby_business_provider.dart';
import '../providers/selected_location_provider.dart';
import '../widgets/home_location_selector.dart';

class NearbyBusinessesPage extends ConsumerStatefulWidget {
  const NearbyBusinessesPage({super.key});

  @override
  ConsumerState<NearbyBusinessesPage> createState() => _NearbyBusinessesPageState();
}

class _NearbyBusinessesPageState extends ConsumerState<NearbyBusinessesPage> {
  static const _pageSize = 30;
  final _scrollController = ScrollController();
  final List<NearbyBusiness> _items = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;
  SelectedLocation? _activeLocation;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFirstPage());
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  bool _sameLocation(SelectedLocation? a, SelectedLocation? b) =>
      a?.state == b?.state &&
      a?.latitude == b?.latitude &&
      a?.longitude == b?.longitude;

  Future<void> _loadFirstPage() async {
    final location = ref.read(selectedLocationProvider);
    if (location == null) {
      if (mounted) setState(() {
        _activeLocation = null;
        _items.clear();
        _loading = false;
        _hasMore = false;
      });
      return;
    }
    setState(() {
      _activeLocation = location;
      _loading = true;
      _loadingMore = false;
      _error = null;
      _items.clear();
      _hasMore = true;
    });
    try {
      final result = await fetchNearbyBusinesses(location, limit: _pageSize);
      if (!mounted || !_sameLocation(ref.read(selectedLocationProvider), location)) return;
      setState(() {
        _items.addAll(result);
        _hasMore = result.length == _pageSize;
        _loading = false;
      });
    } catch (error) {
      if (mounted) setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    final location = _activeLocation;
    if (location == null || _loading || _loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final result = await fetchNearbyBusinesses(
        location,
        limit: _pageSize,
        offset: _items.length,
      );
      if (!mounted || !_sameLocation(ref.read(selectedLocationProvider), location)) return;
      setState(() {
        _items.addAll(result);
        _hasMore = result.length == _pageSize;
        _loadingMore = false;
      });
    } catch (error) {
      if (mounted) setState(() {
        _loadingMore = false;
        _error = error.toString();
      });
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter < 500) _loadMore();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SelectedLocation?>(selectedLocationProvider, (previous, next) {
      if (!_sameLocation(previous, next)) _loadFirstPage();
    });

    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(
        title: const Text('Nearby businesses'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadFirstPage,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: HomeLocationSelector(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null && _items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('Nearby businesses could not be loaded.'),
                              TextButton(onPressed: _loadFirstPage, child: const Text('Try again')),
                            ],
                          ),
                        ),
                      )
                    : _activeLocation == null
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(28),
                              child: Text('Choose your current or manual location to see businesses in that state.'),
                            ),
                          )
                        : _items.isEmpty
                            ? const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(28),
                                  child: Text('No approved businesses with mapped branches were found in this state.'),
                                ),
                              )
                            : RefreshIndicator(
                                onRefresh: _loadFirstPage,
                                child: ListView.separated(
                                  controller: _scrollController,
                                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                                  itemCount: _items.length + (_loadingMore || _hasMore ? 1 : 0),
                                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    if (index >= _items.length) {
                                      return Padding(
                                        padding: const EdgeInsets.all(18),
                                        child: Center(
                                          child: _loadingMore
                                              ? const CircularProgressIndicator()
                                              : TextButton(
                                                  onPressed: _loadMore,
                                                  child: const Text('Load more'),
                                                ),
                                        ),
                                      );
                                    }
                                    final business = _items[index];
                                    return Card(
                                      margin: EdgeInsets.zero,
                                      child: ListTile(
                                        onTap: () => context.push('/business/${business.businessId}'),
                                        leading: const CircleAvatar(
                                          backgroundColor: Color(0xFFE1F3F0),
                                          child: Icon(Icons.storefront_rounded, color: TwimziColors.primary),
                                        ),
                                        title: Text(business.name,
                                          maxLines: 1, overflow: TextOverflow.ellipsis),
                                        subtitle: Text([
                                          business.businessType,
                                          if (business.city.isNotEmpty) business.city,
                                        ].join(' • ')),
                                        trailing: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text(business.distanceLabel,
                                              style: const TextStyle(
                                                color: TwimziColors.primary,
                                                fontWeight: FontWeight.w800,
                                              )),
                                            if (business.rating > 0)
                                              Text('★ ${business.rating.toStringAsFixed(1)}',
                                                style: Theme.of(context).textTheme.labelSmall),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
          ),
        ],
      ),
    );
  }
}
