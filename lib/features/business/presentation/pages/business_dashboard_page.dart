import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import '../../../home/presentation/pages/twimzi_hub_pages.dart';
import '../../../product/presentation/pages/add_product_page.dart';
import '../../../product/presentation/pages/product_list_page.dart';
import 'business_detail_page.dart';
import 'business_settings_page.dart';
import 'business_media_gallery_page.dart';
import 'business_hours_page.dart';
import 'business_branches_page.dart';
import 'business_support_page.dart';
import 'business_growth_page.dart';
import 'business_posts_page.dart';
import 'business_bookings_page.dart';
import '../../../offers/presentation/pages/business_offers_page.dart';

class BusinessDashboardPage extends StatefulWidget {
  const BusinessDashboardPage({
    super.key,
    required this.businessId,
    required this.businessName,
  });

  final String businessId;
  final String businessName;

  @override
  State<BusinessDashboardPage> createState() => _BusinessDashboardPageState();
}

class _BusinessDashboardPageState extends State<BusinessDashboardPage> {
  final _client = Supabase.instance.client;
  late Future<Map<String, dynamic>> _dashboard;

  @override
  void initState() {
    super.initState();
    _dashboard = _load();
  }

  Future<Map<String, dynamic>> _load() async {
    final results = await Future.wait<dynamic>([
      _client.rpc('get_business_dashboard', params: {'p_business_id': widget.businessId}),
      _client.from('businesses').select('total_views,total_followers,profile_completion,verification_status')
          .eq('id', widget.businessId).maybeSingle(),
      _client.from('products').select('id').eq('business_id', widget.businessId).isFilter('deleted_at', null),
      _client.from('services').select('id').eq('business_id', widget.businessId).isFilter('deleted_at', null),
    ]);
    final analytics = results[0] is Map
        ? Map<String, dynamic>.from(results[0] as Map)
        : <String, dynamic>{};
    final business = results[1] is Map
        ? Map<String, dynamic>.from(results[1] as Map)
        : <String, dynamic>{};
    return {
      'analytics': analytics,
      'business': business,
      'products': (results[2] as List).length,
      'services': (results[3] as List).length,
    };
  }

  Future<void> _refresh() async {
    setState(() => _dashboard = _load());
    await _dashboard;
  }

  int _number(dynamic value) => value is num ? value.toInt() : int.tryParse('$value') ?? 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(
        title: const Text('Business dashboard'),
        actions: [
          IconButton(
            tooltip: 'Refresh dashboard',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _dashboard,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 44),
                    const SizedBox(height: 12),
                    const Text('Business performance could not be loaded.'),
                    const SizedBox(height: 8),
                    Text(snapshot.error.toString(), textAlign: TextAlign.center),
                    TextButton.icon(onPressed: _refresh, icon: const Icon(Icons.refresh), label: const Text('Try again')),
                  ],
                ),
              ),
            );
          }
          final data = snapshot.data ?? const <String, dynamic>{};
          final analytics = Map<String, dynamic>.from(data['analytics'] as Map? ?? {});
          final business = Map<String, dynamic>.from(data['business'] as Map? ?? {});
          final businessMetrics = Map<String, dynamic>.from(analytics['business'] as Map? ?? {});
          final productMetrics = Map<String, dynamic>.from(analytics['products'] as Map? ?? {});
          final serviceMetrics = Map<String, dynamic>.from(analytics['services'] as Map? ?? {});
          final offerMetrics = Map<String, dynamic>.from(analytics['offers'] as Map? ?? {});
          final communityMetrics = Map<String, dynamic>.from(analytics['community'] as Map? ?? {});
          final chatMetrics = Map<String, dynamic>.from(analytics['chat'] as Map? ?? {});
          final views = _number(business['total_views'] ?? businessMetrics['views']);
          final followers = _number(business['total_followers'] ?? businessMetrics['followers']);
          final profileCompletion = _number(business['profile_completion']);
          final lastActivity = analytics['summary'] is Map
              ? (analytics['summary']['last_activity']?.toString() ?? '')
              : '';
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.businessName, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: Text('Profile completion', style: Theme.of(context).textTheme.bodyMedium)),
                            Text('$profileCompletion%', style: const TextStyle(fontWeight: FontWeight.w800)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(value: (profileCompletion.clamp(0, 100)) / 100),
                        const SizedBox(height: 8),
                        Text('Verification: ${business['verification_status'] ?? 'Not available'}',
                          style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Business overview', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.65,
                  children: [
                    _MetricCard(title: 'Profile views', value: views, icon: Icons.visibility_outlined),
                    _MetricCard(title: 'Followers', value: followers, icon: Icons.people_outline),
                    _MetricCard(title: 'Products', value: _number(data['products']), icon: Icons.inventory_2_outlined),
                    _MetricCard(title: 'Services', value: _number(data['services']), icon: Icons.handyman_outlined),
                  ],
                ),
                const SizedBox(height: 18),
                Text('Engagement', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                _EngagementRow(label: 'Product views / clicks', value: '${_number(productMetrics['views'])} / ${_number(productMetrics['clicks'])}'),
                _EngagementRow(label: 'Service views / calls', value: '${_number(serviceMetrics['views'])} / ${_number(serviceMetrics['calls'])}'),
                _EngagementRow(label: 'Offer views / clicks', value: '${_number(offerMetrics['views'])} / ${_number(offerMetrics['clicks'])}'),
                _EngagementRow(label: 'Community likes / comments', value: '${_number(communityMetrics['likes'])} / ${_number(communityMetrics['comments'])}'),
                _EngagementRow(label: 'Messages sent', value: '${_number(chatMetrics['messages_sent'])}'),
                if (lastActivity.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Last recorded activity: ${DateTime.tryParse(lastActivity)?.toLocal().toString().substring(0, 16) ?? lastActivity}',
                    style: Theme.of(context).textTheme.bodySmall),
                ],
                const SizedBox(height: 20),
                Text('Business Studio', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                _ActionSection(
                  title: 'Catalogue',
                  subtitle: 'Products and services',
                  icon: Icons.inventory_2_outlined,
                  initiallyExpanded: true,
                  children: [
                    _ActionTile(
                      icon: Icons.inventory_2_outlined,
                      title: 'Manage products',
                      subtitle: 'View, add and update your catalogue',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => ProductListPage(businessId: widget.businessId),
                      )),
                    ),
                    _ActionTile(
                      icon: Icons.add_box_outlined,
                      title: 'Add product',
                      subtitle: 'Publish a product to your business profile',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => AddProductPage(businessId: widget.businessId),
                      )),
                    ),
                    _ActionTile(
                      icon: Icons.handyman_outlined,
                      title: 'Manage services',
                      subtitle: 'Create, edit and manage service listings',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => HubServicesPage(businessId: widget.businessId, businessName: widget.businessName),
                      )),
                    ),
                  ],
                ),
                _ActionSection(
                  title: 'Marketing & customers',
                  subtitle: 'Posts, offers, bookings and conversations',
                  icon: Icons.campaign_outlined,
                  children: [
                    _ActionTile(
                      icon: Icons.article_outlined,
                      title: 'Manage posts',
                      subtitle: 'Create, edit and remove business updates',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => BusinessPostsPage(businessId: widget.businessId, businessName: widget.businessName),
                      )),
                    ),
                    _ActionTile(
                      icon: Icons.local_offer_outlined,
                      title: 'Manage offers',
                      subtitle: 'Create, edit and remove offer drafts',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => BusinessOffersPage(businessId: widget.businessId, businessName: widget.businessName),
                      )),
                    ),
                    _ActionTile(
                      icon: Icons.event_note_outlined,
                      title: 'Customer bookings',
                      subtitle: 'Review, confirm and manage service requests',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => BusinessBookingsPage(businessId: widget.businessId, businessName: widget.businessName),
                      )),
                    ),
                    _ActionTile(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'Customer messages',
                      subtitle: 'Reply to customer enquiries',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => const ChatPage(),
                      )),
                    ),
                  ],
                ),
                _ActionSection(
                  title: 'Business profile & locations',
                  subtitle: 'Public profile, contact details, branches and hours',
                  icon: Icons.storefront_outlined,
                  children: [
                    _ActionTile(
                      icon: Icons.public_outlined,
                      title: 'View public profile',
                      subtitle: 'See how customers view your business',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => BusinessDetailPage(businessId: widget.businessId),
                      )),
                    ),
                    _ActionTile(
                      icon: Icons.storefront_outlined,
                      title: 'Edit business profile',
                      subtitle: 'Update business information and contact details',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => BusinessSettingsPage(businessId: widget.businessId),
                      )),
                    ),
                    _ActionTile(
                      icon: Icons.account_tree_outlined,
                      title: 'Manage branches',
                      subtitle: 'Add and update branch locations',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => BusinessBranchesPage(businessId: widget.businessId),
                      )),
                    ),
                    _ActionTile(
                      icon: Icons.schedule_outlined,
                      title: 'Business hours',
                      subtitle: 'Set weekly opening and closing times',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => BusinessHoursPage(businessId: widget.businessId),
                      )),
                    ),
                    _ActionTile(
                      icon: Icons.photo_library_outlined,
                      title: 'Branding & gallery',
                      subtitle: 'Manage your logo, cover image and business photos',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => BusinessMediaGalleryPage(businessId: widget.businessId),
                      )),
                    ),
                  ],
                ),
                _ActionSection(
                  title: 'Growth & support',
                  subtitle: 'Improve performance and get help',
                  icon: Icons.trending_up_rounded,
                  children: [
                    _ActionTile(
                      icon: Icons.trending_up_rounded,
                      title: 'Growth centre',
                      subtitle: 'Improve your profile and share your business',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => BusinessGrowthPage(businessId: widget.businessId, businessName: widget.businessName),
                      )),
                    ),
                    _ActionTile(
                      icon: Icons.support_agent_outlined,
                      title: 'Business support',
                      subtitle: 'Submit requests and track support tickets',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => BusinessSupportPage(businessId: widget.businessId, businessName: widget.businessName),
                      )),
                    ),
                    _ActionTile(
                      icon: Icons.settings_outlined,
                      title: 'Account settings',
                      subtitle: 'Manage privacy and notification preferences',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => const HubSettingsPage(),
                      )),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.title, required this.value, required this.icon});
  final String title;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Icon(icon, color: TwimziColors.primary, size: 25),
        const SizedBox(width: 10),
        Expanded(child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$value', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            Text(title, style: Theme.of(context).textTheme.bodySmall),
          ],
        )),
      ]),
    ),
  );
}

class _EngagementRow extends StatelessWidget {
  const _EngagementRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
  );
}

class _ActionSection extends StatelessWidget {
  const _ActionSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.children,
    this.initiallyExpanded = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Widget> children;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: ExpansionTile(
      leading: Icon(icon, color: TwimziColors.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(subtitle),
      initiallyExpanded: initiallyExpanded,
      children: children,
    ),
  );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(icon, color: TwimziColors.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    ),
  );
}
