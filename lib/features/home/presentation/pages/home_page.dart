import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/bottom_nav_bar.dart';
import '../../../business/data/models/business_model.dart';
import '../../../business/presentation/providers/business_provider.dart';
import '../../../business/presentation/pages/business_page.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../search/presentation/pages/search_page.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _currentIndex = 0;

  late final List<Widget> _pages = [
    _homeTab(),
    const SearchPage(),
    const BusinessPage(),
    const ChatPage(),
    const ProfilePage(),
  ];

  void _openTab(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TwimziColors.background,
      bottomNavigationBar: TwimziBottomNavBar(
        currentIndex: _currentIndex,
        onTap: _openTab,
      ),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton(
              tooltip: 'Open chats',
              onPressed: () => _openTab(3),
              backgroundColor: TwimziColors.primary,
              foregroundColor: Colors.white,
              child: const Icon(Icons.chat_bubble_outline_rounded),
            )
          : null,
      body: SafeArea(child: IndexedStack(index: _currentIndex, children: _pages)),
    );
  }

  Widget _homeTab() {
    final businesses = ref.watch(businessesProvider);
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(businessesProvider),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Row(children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: TwimziColors.primary.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.storefront_rounded, color: TwimziColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('TWIMZI', style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  letterSpacing: 1.5, color: TwimziColors.primary)),
                Text('Discover local businesses',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: TwimziColors.textSecondary)),
              ],
            )),
            IconButton(onPressed: () => _openTab(1), icon: const Icon(Icons.search_rounded)),
          ]),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [TwimziColors.primary, TwimziColors.primaryDark],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Your city. Your community.',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text('Find businesses, products and services around you.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: .88))),
              const SizedBox(height: 18),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: TwimziColors.primaryDark),
                onPressed: () => _openTab(1),
                icon: const Icon(Icons.search_rounded),
                label: const Text('Explore businesses'),
              ),
            ]),
          ),
          const SizedBox(height: 26),
          Row(children: [
            Expanded(child: Text('Discover businesses', style: Theme.of(context).textTheme.titleLarge)),
            TextButton(onPressed: () => _openTab(1), child: const Text('See all')),
          ]),
          const SizedBox(height: 8),
          businesses.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 42),
              child: Center(child: CircularProgressIndicator())),
            error: (error, stack) => _HomeMessage(
              icon: Icons.wifi_off_rounded,
              title: 'Businesses could not be loaded',
              message: 'Check your connection and try again.',
              actionLabel: 'Retry',
              onAction: () => ref.invalidate(businessesProvider)),
            data: (items) {
              if (items.isEmpty) {
                return _HomeMessage(
                  icon: Icons.store_mall_directory_outlined,
                  title: 'Your discovery feed is ready',
                  message: 'New businesses will appear here as they join Twimzi.',
                  actionLabel: 'Search',
                  onAction: () => _openTab(1));
              }
              final recent = [...items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
              final featured = [...items]..sort((a, b) => b.averageRating.compareTo(a.averageRating));
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  height: 206,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: featured.take(8).length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, index) => _BusinessDiscoveryCard(
                      business: featured[index],
                      onTap: () => context.push('/business/${featured[index].id}')),
                  ),
                ),
                const SizedBox(height: 24),
                Text('Recently joined', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                ...recent.take(12).map((business) => _RecentBusinessTile(
                  business: business,
                  onTap: () => context.push('/business/${business.id}'))),
              ]);
            },
          ),
        ],
      ),
    );
  }
}

class _BusinessDiscoveryCard extends StatelessWidget {
  const _BusinessDiscoveryCard({required this.business, required this.onTap});
  final BusinessModel business;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 252,
    child: Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(
                backgroundColor: TwimziColors.primary.withValues(alpha: .10),
                foregroundColor: TwimziColors.primary,
                child: Text(business.businessName.isEmpty ? 'B' : business.businessName[0].toUpperCase())),
              const Spacer(),
              if (business.verificationStatus.toLowerCase() == 'verified')
                const Icon(Icons.verified_rounded, color: TwimziColors.primary, size: 20),
            ]),
            const Spacer(),
            Text(business.businessName, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(business.businessType, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.star_rounded, color: TwimziColors.accent, size: 17),
              const SizedBox(width: 4),
              Text(business.averageRating.toStringAsFixed(1)),
              const SizedBox(width: 6),
              Text('(${business.totalReviews})', style: Theme.of(context).textTheme.bodySmall),
              const Spacer(),
              const Icon(Icons.arrow_forward_rounded, size: 18),
            ]),
          ]),
        ),
      ),
    ),
  );
}

class _RecentBusinessTile extends StatelessWidget {
  const _RecentBusinessTile({required this.business, required this.onTap});
  final BusinessModel business;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: TwimziColors.primary.withValues(alpha: .10),
        foregroundColor: TwimziColors.primary,
        child: Text(business.businessName.isEmpty ? 'B' : business.businessName[0].toUpperCase())),
      title: Text(business.businessName, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(business.businessType),
      trailing: const Icon(Icons.chevron_right_rounded),
    ),
  );
}

class _HomeMessage extends StatelessWidget {
  const _HomeMessage({required this.icon, required this.title, required this.message,
    required this.actionLabel, required this.onAction});
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
    child: Column(children: [
      Icon(icon, size: 38, color: TwimziColors.primary),
      const SizedBox(height: 12),
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 6),
      Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height: 12),
      TextButton(onPressed: onAction, child: Text(actionLabel)),
    ]),
  );
}