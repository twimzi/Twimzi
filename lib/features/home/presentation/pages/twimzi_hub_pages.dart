import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/services/push_notification_service.dart';

import '../../../business/presentation/pages/business_detail_page.dart';
import '../../../business/presentation/providers/business_provider.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import '../../../community/presentation/pages/community_page.dart';
import '../../../offers/presentation/pages/offers_page.dart';
import '../../../product/presentation/pages/product_details_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../profile/presentation/pages/edit_profile_page.dart';
import '../../../profile/presentation/pages/change_password_page.dart';
import '../../../service/presentation/pages/my_bookings_page.dart';
import '../../../service/presentation/pages/service_list_page.dart';

final _hubNewsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final rows = await Supabase.instance.client.from('business_news')
      .select('id,title,slug,category,summary,content,source_name,source_url,featured_image_url,published_at,reading_time_minutes')
      .eq('status', 'published')
      .not('published_at', 'is', null)
      .order('published_at', ascending: false)
      .limit(50);
  return (rows as List).cast<Map<String, dynamic>>();
});

final _hubBlogsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final rows = await Supabase.instance.client.from('blog_posts')
      .select('id,title,slug,excerpt,content,featured_image_url,published_at,created_at')
      .eq('status', 'published')
      .not('published_at', 'is', null)
      .order('published_at', ascending: false)
      .limit(50);
  return (rows as List).cast<Map<String, dynamic>>();
});

final _hubNotificationsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final userId = Supabase.instance.client.auth.currentUser?.id;
  if (userId == null) return [];
  final rows = await Supabase.instance.client.from('notifications')
      .select('id,title,message,notification_type,is_read,read_at,created_at,action_type,action_value')
      .eq('recipient_profile_id', userId)
      .isFilter('deleted_at', null)
      .order('created_at', ascending: false)
      .limit(100);
  return (rows as List).cast<Map<String, dynamic>>();
});

class HubServicesPage extends ConsumerWidget {
  const HubServicesPage({
    super.key,
    this.businessId,
    this.businessName,
  });

  final String? businessId;
  final String? businessName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (businessId != null) {
      return _BusinessServicesPage(
        businessId: businessId!,
        businessName: businessName ?? 'Business',
      );
    }
    final businesses = ref.watch(myBusinessesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Services')),
      body: businesses.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _HubError(message: 'Could not load your businesses.', onRetry: () => ref.invalidate(myBusinessesProvider)),
        data: (items) {
          if (items.isEmpty) return const _HubEmpty(icon: Icons.storefront_outlined, title: 'Add a business first', message: 'Your business services will appear here.');
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Choose a business to view its live service catalogue.', style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 12),
              ...items.map((business) => Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.storefront_outlined)),
                  title: Text(business.businessName),
                  subtitle: const Text('View published and draft services'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => _BusinessServicesPage(businessId: business.id, businessName: business.businessName),
                  )),
                ),
              )),
            ],
          );
        },
      ),
    );
  }
}

class _BusinessServicesPage extends StatefulWidget {
  const _BusinessServicesPage({required this.businessId, required this.businessName});
  final String businessId;
  final String businessName;

  @override
  State<_BusinessServicesPage> createState() => _BusinessServicesPageState();
}

class _BusinessServicesPageState extends State<_BusinessServicesPage> {
  final _client = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> _future;
  bool _saving = false;

  Future<List<Map<String, dynamic>>> _load() => _client.from('services')
      .select('id,service_name,short_description,description,duration_minutes,price,booking_required,home_service_available,is_featured,is_active,created_at')
      .eq('business_id', widget.businessId)
      .isFilter('deleted_at', null)
      .order('created_at', ascending: false);

  @override
  void initState() { super.initState(); _future = _load(); }

  Future<void> _refresh() async { setState(() => _future = _load()); await _future; }

  String _slug(String value) => value.toLowerCase().trim()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');

  Future<void> _editService([Map<String, dynamic>? service]) async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController(text: service?['service_name']?.toString() ?? '');
    final short = TextEditingController(text: service?['short_description']?.toString() ?? '');
    final description = TextEditingController(text: service?['description']?.toString() ?? '');
    final price = TextEditingController(text: (service?['price'] ?? '').toString() == 'null' ? '' : (service?['price'] ?? '').toString());
    final duration = TextEditingController(text: (service?['duration_minutes'] ?? '').toString() == 'null' ? '' : (service?['duration_minutes'] ?? '').toString());
    var active = service?['is_active'] as bool? ?? true;
    var featured = service?['is_featured'] as bool? ?? false;
    var booking = service?['booking_required'] as bool? ?? false;
    var homeService = service?['home_service_available'] as bool? ?? false;

    await showModalBottomSheet<void>(
      context: context, isScrollControlled: true, showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(builder: (context, setSheetState) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(18, 8, 18, MediaQuery.of(context).viewInsets.bottom + 20),
          child: Form(key: formKey, child: SingleChildScrollView(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(service == null ? 'Add service' : 'Edit service', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Service name'), validator: (v) => v == null || v.trim().isEmpty ? 'Service name is required.' : null),
              const SizedBox(height: 10),
              TextFormField(controller: short, decoration: const InputDecoration(labelText: 'Short description')),
              const SizedBox(height: 10),
              TextFormField(controller: description, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Description')),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextFormField(controller: price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Price (₹)'), validator: (v) => v != null && v.trim().isNotEmpty && double.tryParse(v.trim()) == null ? 'Enter a valid price.' : null)),
                const SizedBox(width: 12),
                Expanded(child: TextFormField(controller: duration, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Duration (minutes)'), validator: (v) => v != null && v.trim().isNotEmpty && int.tryParse(v.trim()) == null ? 'Enter minutes.' : null)),
              ]),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Active'), value: active, onChanged: (v) => setSheetState(() => active = v)),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Featured'), value: featured, onChanged: (v) => setSheetState(() => featured = v)),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Booking required'), value: booking, onChanged: (v) => setSheetState(() => booking = v)),
              SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Home service available'), value: homeService, onChanged: (v) => setSheetState(() => homeService = v)),
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: FilledButton(
                onPressed: _saving ? null : () async {
                  if (!formKey.currentState!.validate()) return;
                  final user = _client.auth.currentUser;
                  if (user == null) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sign in to manage services.')));
                    return;
                  }
                  setState(() => _saving = true);
                  try {
                    final payload = <String, dynamic>{
                      'service_name': name.text.trim(),
                      'slug': '${_slug(name.text)}-${service == null ? DateTime.now().millisecondsSinceEpoch : service['id'].toString().substring(0, 8)}',
                      'short_description': short.text.trim().isEmpty ? null : short.text.trim(),
                      'description': description.text.trim().isEmpty ? null : description.text.trim(),
                      'price': double.tryParse(price.text.trim()) ?? 0,
                      'duration_minutes': int.tryParse(duration.text.trim()),
                      'is_active': active,
                      'is_featured': featured,
                      'booking_required': booking,
                      'home_service_available': homeService,
                      'updated_by': user.id,
                    };
                    if (service == null) {
                      payload.addAll({
                        'business_id': widget.businessId,
                        'service_code': 'SRV-${DateTime.now().microsecondsSinceEpoch}',
                        'created_by': user.id,
                        'keywords': <String>[],
                        'hashtags': <String>[],
                      });
                      await _client.from('services').insert(payload);
                    } else {
                      await _client.from('services').update(payload)
                        .eq('id', service['id']).eq('business_id', widget.businessId);
                    }
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                    await _refresh();
                  } catch (error) {
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Service could not be saved: $error')),
                    );
                  } finally { if (mounted) setState(() => _saving = false); }
                },
                child: Text(_saving ? 'Saving...' : 'Save service'),
              )),
            ],
          ))),
        ),
      )),
    );
    name.dispose(); short.dispose(); description.dispose(); price.dispose(); duration.dispose();
  }

  Future<void> _deleteService(Map<String, dynamic> service) async {
    final confirm = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Delete service?'),
      content: Text('“${service['service_name']}” will be removed from the active catalogue.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
      ],
    ));
    if (confirm != true) return;
    try {
      await _client.from('services').update({
        'deleted_at': DateTime.now().toUtc().toIso8601String(),
        'is_active': false,
        'updated_by': _client.auth.currentUser?.id,
      }).eq('id', service['id']).eq('business_id', widget.businessId);
      await _refresh();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Service could not be deleted: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.businessName, maxLines: 1, overflow: TextOverflow.ellipsis)),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _editService(),
      icon: const Icon(Icons.add_rounded),
      label: const Text('Add service'),
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return _HubError(message: 'Services could not be loaded. Check your connection and access permissions.', onRetry: _refresh);
        final items = snapshot.data ?? [];
        if (items.isEmpty) return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(physics: const AlwaysScrollableScrollPhysics(), children: const [
            SizedBox(height: 180),
            _HubEmpty(icon: Icons.handyman_outlined, title: 'No services yet', message: 'Add your first service to publish it for customers.'),
          ]),
        );
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = items[index];
              final price = (item['price'] as num?)?.toDouble() ?? 0;
              return Card(child: ListTile(
                leading: CircleAvatar(backgroundColor: const Color(0xFFE1F3F0),
                  child: Icon(Icons.handyman_outlined, color: Theme.of(context).colorScheme.primary)),
                title: Text(item['service_name']?.toString() ?? 'Service'),
                subtitle: Text([
                  if ((item['short_description'] ?? '').toString().isNotEmpty) item['short_description'].toString(),
                  '₹${price.toStringAsFixed(0)}',
                  if ((item['duration_minutes'] as num?) != null) '${item['duration_minutes']} min',
                  item['is_active'] == true ? 'Active' : 'Inactive',
                ].join(' • '), maxLines: 3, overflow: TextOverflow.ellipsis),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') _editService(item);
                    if (value == 'toggle') _client.from('services').update({
                      'is_active': !(item['is_active'] == true),
                      'updated_by': _client.auth.currentUser?.id,
                    }).eq('id', item['id']).then((_) => _refresh());
                    if (value == 'delete') _deleteService(item);
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'toggle', child: Text(item['is_active'] == true ? 'Deactivate' : 'Activate')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
                onTap: () => showModalBottomSheet<void>(
                  context: context, showDragHandle: true,
                  builder: (context) => SafeArea(child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(item['service_name']?.toString() ?? 'Service', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 10),
                      Text((item['description'] ?? item['short_description'] ?? 'No description provided.').toString()),
                      const SizedBox(height: 12),
                      Text('Price: ₹${price.toStringAsFixed(0)}'),
                      Text('Status: ${item['is_active'] == true ? 'Active' : 'Inactive'}'),
                    ]),
                  )),
                ),
              ));
            },
          ),
        );
      },
    ),
  );
}

class HubNewsPage extends ConsumerWidget {
  const HubNewsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => _EditorialListPage(
    title: 'Business News', provider: _hubNewsProvider,
    summaryKey: 'summary', dateKey: 'published_at', categoryKey: 'category',
    onRefresh: () => ref.invalidate(_hubNewsProvider),
  );
}

class HubBlogsPage extends ConsumerWidget {
  const HubBlogsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => _EditorialListPage(
    title: 'Twimzi Blogs', provider: _hubBlogsProvider,
    summaryKey: 'excerpt', dateKey: 'published_at',
    onRefresh: () => ref.invalidate(_hubBlogsProvider),
  );
}

class _EditorialListPage extends StatelessWidget {
  const _EditorialListPage({required this.title, required this.provider, required this.summaryKey, required this.dateKey, required this.onRefresh, this.categoryKey});
  final String title;
  final FutureProvider<List<Map<String, dynamic>>> provider;
  final String summaryKey;
  final String dateKey;
  final String? categoryKey;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title), actions: [IconButton(onPressed: onRefresh, icon: const Icon(Icons.refresh_rounded))]),
    body: Consumer(builder: (context, ref, _) {
      final result = ref.watch(provider);
      return result.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _HubError(message: 'Content could not be loaded. Please retry.', onRetry: onRefresh),
        data: (items) {
          if (items.isEmpty) return _HubEmpty(icon: title.contains('News') ? Icons.newspaper_outlined : Icons.article_outlined, title: 'No published content yet', message: 'Published $title from the Twimzi website will appear here.');
          return RefreshIndicator(
            onRefresh: () async => onRefresh(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16), itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = items[index];
                final image = item['featured_image_url']?.toString();
                return Card(clipBehavior: Clip.antiAlias, child: InkWell(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _EditorialDetailPage(item: item, summaryKey: summaryKey))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (image != null && image.isNotEmpty) Image.network(image, height: 170, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                    Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (categoryKey != null && (item[categoryKey] ?? '').toString().isNotEmpty) Text(item[categoryKey].toString().toUpperCase(), style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Theme.of(context).colorScheme.primary)),
                      Text(item['title']?.toString() ?? 'Untitled', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text((item[summaryKey] ?? '').toString(), maxLines: 3, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 8),
                      Text(_hubDate(item[dateKey]), style: Theme.of(context).textTheme.labelSmall),
                    ])),
                  ]),
                ));
              },
            ),
          );
        },
      );
    }),
  );
}

class _EditorialDetailPage extends StatelessWidget {
  const _EditorialDetailPage({required this.item, required this.summaryKey});
  final Map<String, dynamic> item;
  final String summaryKey;
  @override
  Widget build(BuildContext context) {
    final image = item['featured_image_url']?.toString();
    return Scaffold(appBar: AppBar(title: const Text('Article')),
      body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (image != null && image.isNotEmpty) ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.network(image, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink())),
        const SizedBox(height: 16),
        Text(item['title']?.toString() ?? '', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(_hubDate(item['published_at']), style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 16),
        SelectableText((item['content'] ?? item[summaryKey] ?? '').toString()),
        if ((item['source_url'] ?? '').toString().isNotEmpty)
          TextButton.icon(
            onPressed: () async {
              final uri = Uri.tryParse(item['source_url'].toString());
              if (uri == null || !uri.hasScheme ||
                  (uri.scheme != 'https' && uri.scheme != 'http')) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('This source link is invalid.')),
                );
                return;
              }
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            },
            icon: const Icon(Icons.open_in_new),
            label: const Text('Open source'),
          ),
      ])),
    );
  }
}


Future<void> _openNotificationAction(
  BuildContext context,
  Map<String, dynamic> notification,
) async {
  final type = (notification['action_type'] ?? '').toString().trim().toLowerCase();
  final value = (notification['action_value'] ?? '').toString().trim();

  if (value.startsWith('https://') || value.startsWith('http://') ||
      type == 'url' || type == 'external_url') {
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme ||
        (uri.scheme != 'https' && uri.scheme != 'http')) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
    return;
  }

  Widget? destination;
  if (type.contains('business') && value.isNotEmpty) {
    destination = BusinessDetailPage(businessId: value);
  } else if (type.contains('product') && value.isNotEmpty) {
    destination = ProductDetailsPage(productId: value);
  } else if (type.contains('service')) {
    destination = ServiceListPage(initialQuery: value);
  } else if (type.contains('booking')) {
    destination = const MyBookingsPage();
  } else if (type.contains('chat') || type.contains('conversation')) {
    destination = ChatPage(
      initialConversationId: value.isEmpty ? null : value,
    );
  } else if (type.contains('community') || type.contains('post') ||
      type.contains('story')) {
    destination = const CommunityPage();
  } else if (type.contains('offer')) {
    destination = const OffersPage();
  } else if (type.contains('profile')) {
    destination = const ProfilePage();
  }

  if (destination != null && context.mounted) {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => destination!),
    );
  }
}

class HubNotificationsPage extends ConsumerWidget {
  const HubNotificationsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(_hubNotificationsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications'), actions: [
        TextButton(onPressed: () async {
          final userId = Supabase.instance.client.auth.currentUser?.id;
          if (userId == null) return;
          await Supabase.instance.client.rpc('mark_all_notifications_read', params: {'p_profile_id': userId});
          ref.invalidate(_hubNotificationsProvider);
        }, child: const Text('Mark all read')),
      ]),
      body: notifications.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _HubError(message: 'Notifications could not be loaded.', onRetry: () => ref.invalidate(_hubNotificationsProvider)),
        data: (items) {
          if (items.isEmpty) return const _HubEmpty(icon: Icons.notifications_none_rounded, title: 'You are all caught up', message: 'New activity and account updates will appear here.');
          return RefreshIndicator(onRefresh: () async => ref.invalidate(_hubNotificationsProvider), child: ListView.separated(
            padding: const EdgeInsets.all(12), itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (context, index) {
              final item = items[index];
              return Card(color: item['read_at'] != null ? null : Theme.of(context).colorScheme.primaryContainer.withValues(alpha: .35),
                child: ListTile(
                  leading: Icon(item['read_at'] != null ? Icons.notifications_none : Icons.notifications_active_outlined),
                  title: Text(item['title']?.toString() ?? 'Notification'),
                  subtitle: Text('${item['message'] ?? ''}\n${_hubDate(item['created_at'])}'),
                  isThreeLine: true,
                  onTap: () async {
                    if (item['read_at'] == null) {
                      await Supabase.instance.client.rpc(
                        'mark_notification_read',
                        params: {'p_notification_id': item['id']},
                      );
                      ref.invalidate(_hubNotificationsProvider);
                    }
                    if (context.mounted) {
                      await _openNotificationAction(context, item);
                    }
                  },
                ),
              );
            },
          ));
        },
      ),
    );
  }
}

class HubSettingsPage extends StatefulWidget {
  const HubSettingsPage({super.key});
  @override
  State<HubSettingsPage> createState() => _HubSettingsPageState();
}

class _HubSettingsPageState extends State<HubSettingsPage> {
  Map<String, dynamic> _values = {};
  bool _loading = true;
  bool _saving = false;
  String? _error;
  final _client = Supabase.instance.client;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final id = _client.auth.currentUser?.id;
    if (id == null) { setState(() { _loading = false; _error = 'Please sign in to manage settings.'; }); return; }
    try {
      final row = await _client.from('user_preferences').select().eq('profile_id', id).isFilter('deleted_at', null).maybeSingle();
      if (!mounted) return;
      setState(() { _values = row ?? {}; _loading = false; });
      if (_values['receive_push_notifications'] == true) {
        unawaited(PushNotificationService.refreshRegistration(requestPermission: true));
      }
    } catch (e) { if (mounted) setState(() { _loading = false; _error = 'Settings could not be loaded.'; }); }
  }

  Future<void> _openWebPage(String path) async {
    final uri = Uri.https('www.twimzi.com', path);
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This page could not be opened.')),
      );
    }
  }

  Future<void> _changeEmail() async {
    final controller = TextEditingController(
      text: _client.auth.currentUser?.email ?? '',
    );
    final email = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change email address'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'New email address',
            hintText: 'name@example.com',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (email == null || email.isEmpty) return;
    final current = _client.auth.currentUser?.email?.toLowerCase();
    if (email.toLowerCase() == current) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a different email address.')),
        );
      }
      return;
    }
    try {
      await _client.auth.updateUser(UserAttributes(email: email));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Email change requested. Confirm the verification email to complete it.'),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update email: $error')),
        );
      }
    }
  }

  Future<void> _set(String key, bool value) async {
    final id = _client.auth.currentUser?.id;
    if (id == null) return;
    final previous = _values[key] as bool?;
    setState(() { _values[key] = value; _saving = true; _error = null; });
    try {
      await _client.from('user_preferences').upsert({
        'profile_id': id,
        key: value,
        'is_active': true,
        'deleted_at': null,
        'updated_by': id,
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'profile_id');
      if (key == 'receive_push_notifications') {
        await PushNotificationService.refreshRegistration();
      }
    } catch (e) {
      if (mounted) setState(() { if (previous == null) { _values.remove(key); } else { _values[key] = previous; } _error = 'Could not save this setting. Check your account permissions.'; });
    } finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings'), actions: [if (_saving) const Padding(padding: EdgeInsets.all(16), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)))]),
    body: _loading ? const Center(child: CircularProgressIndicator()) : _error != null && _values.isEmpty
      ? _HubError(message: _error!, onRetry: _load)
      : ListView(padding: const EdgeInsets.all(16), children: [
        if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        Text('Account & security', style: Theme.of(context).textTheme.titleMedium),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.person_outline_rounded),
              title: const Text('Personal information'),
              subtitle: const Text('Update your name, phone, photo and profile'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const EditProfilePage(),
              )),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.lock_outline_rounded),
              title: const Text('Change password'),
              subtitle: const Text('Update your account password'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const ChangePasswordPage(),
              )),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.alternate_email_rounded),
              title: const Text('Change email address'),
              subtitle: const Text('Update your sign-in email with verification'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _changeEmail,
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.notifications_outlined),
              title: const Text('Notification centre'),
              subtitle: const Text('View alerts and account activity'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const HubNotificationsPage(),
              )),
            ),
          ]),
        ),
        const SizedBox(height: 20),
        Text('Notifications', style: Theme.of(context).textTheme.titleMedium),
        _HubSwitch(title: 'Push notifications', value: _values['receive_push_notifications'] as bool? ?? true, onChanged: (v) => _set('receive_push_notifications', v)),
        _HubSwitch(title: 'Email notifications', value: _values['receive_email_notifications'] as bool? ?? true, onChanged: (v) => _set('receive_email_notifications', v)),
        _HubSwitch(title: 'SMS notifications', value: _values['receive_sms_notifications'] as bool? ?? false, onChanged: (v) => _set('receive_sms_notifications', v)),
        _HubSwitch(title: 'Marketing updates', value: _values['marketing_notifications'] as bool? ?? false, onChanged: (v) => _set('marketing_notifications', v)),
        const Divider(height: 28),
        Text('Privacy', style: Theme.of(context).textTheme.titleMedium),
        _HubSwitch(title: 'Show online status', value: _values['show_online_status'] as bool? ?? true, onChanged: (v) => _set('show_online_status', v)),
        _HubSwitch(title: 'Show phone number', value: _values['show_phone_number'] as bool? ?? false, onChanged: (v) => _set('show_phone_number', v)),
        _HubSwitch(title: 'Show email address', value: _values['show_email'] as bool? ?? false, onChanged: (v) => _set('show_email', v)),
        _HubSwitch(title: 'Location access', value: _values['location_enabled'] as bool? ?? true, onChanged: (v) => _set('location_enabled', v)),
        const Divider(height: 28),
        Text('Legal & help', style: Theme.of(context).textTheme.titleMedium),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Privacy policy'),
              trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              onTap: () => _openWebPage('/privacy-policy'),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('Terms & conditions'),
              trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              onTap: () => _openWebPage('/terms-and-conditions'),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.groups_outlined),
              title: const Text('Community guidelines'),
              trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              onTap: () => _openWebPage('/community-guidelines'),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.support_agent_outlined),
              title: const Text('Contact Twimzi support'),
              trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              onTap: () => _openWebPage('/contact'),
            ),
          ]),
        ),
      ]),
  );
}

class _HubSwitch extends StatelessWidget {
  const _HubSwitch({required this.title, required this.value, required this.onChanged});
  final String title; final bool value; final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => SwitchListTile(title: Text(title), value: value, onChanged: onChanged, contentPadding: EdgeInsets.zero);
}

class _HubError extends StatelessWidget {
  const _HubError({required this.message, required this.onRetry});
  final String message; final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.cloud_off_outlined, size: 48), const SizedBox(height: 12), Text(message, textAlign: TextAlign.center), const SizedBox(height: 12), FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Retry')),
  ])));
}

class _HubEmpty extends StatelessWidget {
  const _HubEmpty({required this.icon, required this.title, required this.message});
  final IconData icon; final String title; final String message;
  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 52, color: Theme.of(context).colorScheme.primary), const SizedBox(height: 14), Text(title, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center), const SizedBox(height: 8), Text(message, textAlign: TextAlign.center),
  ])));
}

String _hubDate(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '');
  if (date == null) return 'Date unavailable';
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
