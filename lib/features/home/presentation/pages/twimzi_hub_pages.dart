import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../business/presentation/providers/business_provider.dart';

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
      .select('id,title,message,notification_type,is_read,created_at,action_type,action_value')
      .eq('recipient_profile_id', userId)
      .isFilter('deleted_at', null)
      .order('created_at', ascending: false)
      .limit(100);
  return (rows as List).cast<Map<String, dynamic>>();
});

class HubServicesPage extends ConsumerWidget {
  const HubServicesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
  late Future<List<Map<String, dynamic>>> _future;

  Future<List<Map<String, dynamic>>> _load() => Supabase.instance.client.from('services')
      .select('id,service_name,short_description,description,duration_minutes,price,is_featured,is_active,created_at')
      .eq('business_id', widget.businessId)
      .isFilter('deleted_at', null)
      .order('created_at', ascending: false);

  @override
  void initState() { super.initState(); _future = _load(); }

  Future<void> _refresh() async { setState(() => _future = _load()); await _future; }

  Future<void> _editService(Map<String, dynamic>? service) async {
    final name = TextEditingController(text: service?['service_name']?.toString() ?? '');
    final summary = TextEditingController(text: service?['short_description']?.toString() ?? '');
    final description = TextEditingController(text: service?['description']?.toString() ?? '');
    final price = TextEditingController(text: service?['price']?.toString() ?? '0');
    final duration = TextEditingController(text: service?['duration_minutes']?.toString() ?? '30');
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(service == null ? 'Add service' : 'Edit service'),
      content: Form(key: formKey, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Service name'), validator: (v) => v == null || v.trim().isEmpty ? 'Enter a service name' : null),
        TextFormField(controller: summary, decoration: const InputDecoration(labelText: 'Short description')),
        TextFormField(controller: description, decoration: const InputDecoration(labelText: 'Description'), maxLines: 3),
        TextFormField(controller: price, decoration: const InputDecoration(labelText: 'Price (₹)'), keyboardType: const TextInputType.numberWithOptions(decimal: true), validator: (v) => double.tryParse(v ?? '') == null || double.parse(v!) < 0 ? 'Enter a valid price' : null),
        TextFormField(controller: duration, decoration: const InputDecoration(labelText: 'Duration (minutes)'), keyboardType: TextInputType.number, validator: (v) => int.tryParse(v ?? '') == null || int.parse(v!) < 1 ? 'Enter a valid duration' : null),
      ]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
        FilledButton(onPressed: () { if (formKey.currentState!.validate()) Navigator.pop(dialogContext, true); }, child: const Text('Save')),
      ],
    ));
    if (saved != true || !mounted) return;
    try {
      final values = {
        'service_name': name.text.trim(),
        'short_description': summary.text.trim(),
        'description': description.text.trim(),
        'price': double.parse(price.text),
        'duration_minutes': int.parse(duration.text),
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (service == null) {
        final suffix = DateTime.now().microsecondsSinceEpoch.toString();
        final slug = name.text.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return _HubError(message: 'Services could not be loaded. Check your connection and access permissions.', onRetry: _refresh);
        final items = snapshot.data ?? [];
        if (items.isEmpty) return const _HubEmpty(icon: Icons.handyman_outlined, title: 'No services yet', message: 'Tap Add service to create the first service for this business.');
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = items[index];
              final price = (item['price'] as num?)?.toDouble();
              return Card(child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.handyman_outlined)),
                title: Text(item['service_name']?.toString() ?? 'Service'),
                subtitle: Text([
                  if ((item['short_description'] ?? '').toString().isNotEmpty) item['short_description'].toString(),
                  if (price != null) '₹${price.toStringAsFixed(0)}',
                  if ((item['duration_minutes'] as num?) != null) '${item['duration_minutes']} min',
                  item['is_active'] == true ? 'Active' : 'Inactive',
                ].join(' • '), maxLines: 3, overflow: TextOverflow.ellipsis),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') _editService(item);
                    if (value == 'toggle') _toggleService(item, item['is_active'] != true);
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
      ])),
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
          await Supabase.instance.client.from('notifications').update({'is_read': true, 'read_at': DateTime.now().toIso8601String()}).eq('recipient_profile_id', userId).eq('is_read', false);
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
              return Card(color: item['is_read'] == true ? null : Theme.of(context).colorScheme.primaryContainer.withValues(alpha: .35),
                child: ListTile(
                  leading: Icon(item['is_read'] == true ? Icons.notifications_none : Icons.notifications_active_outlined),
                  title: Text(item['title']?.toString() ?? 'Notification'),
                  subtitle: Text('${item['message'] ?? ''}\n${_hubDate(item['created_at'])}'),
                  isThreeLine: true,
                  onTap: () async {
                    if (item['is_read'] != true) {
                      await Supabase.instance.client.from('notifications').update({'is_read': true, 'read_at': DateTime.now().toIso8601String()}).eq('id', item['id']);
                      ref.invalidate(_hubNotificationsProvider);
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
      final row = await _client.from('user_preferences').select().eq('profile_id', id).maybeSingle();
      if (!mounted) return;
      setState(() { _values = row ?? {}; _loading = false; });
    } catch (e) { if (mounted) setState(() { _loading = false; _error = 'Settings could not be loaded.'; }); }
  }

  Future<void> _set(String key, bool value) async {
    final id = _client.auth.currentUser?.id;
    if (id == null) return;
    final previous = _values[key] as bool?;
    setState(() { _values[key] = value; _saving = true; _error = null; });
    try {
      await _client.from('user_preferences').upsert({'profile_id': id, key: value, 'updated_at': DateTime.now().toIso8601String()}, onConflict: 'profile_id');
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
), '');
        await Supabase.instance.client.from('services').insert({
          ...values,
          'business_id': widget.businessId,
          'service_code': 'SRV-$suffix',
          'slug': '$slug-$suffix',
          'is_active': true,
          'is_featured': false,
        });
      } else {
        await Supabase.instance.client.from('services').update(values).eq('id', service['id']);
      }
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Service saved.'))); await _refresh(); }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save service: $e')));
    }
  }

  Future<void> _toggleService(Map<String, dynamic> service, bool active) async {
    try {
      await Supabase.instance.client.from('services').update({'is_active': active, 'updated_at': DateTime.now().toIso8601String()}).eq('id', service['id']);
      await _refresh();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update service: $e')));
    }
  }

  Future<void> _deleteService(Map<String, dynamic> service) async {
    final confirm = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Delete service?'),
      content: Text('“${service['service_name']}” will be removed from your active catalogue.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
      ],
    ));
    if (confirm != true) return;
    try {
      await Supabase.instance.client.from('services').update({'deleted_at': DateTime.now().toIso8601String(), 'is_active': false}).eq('id', service['id']);
      await _refresh();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not delete service: $e')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.businessName, maxLines: 1, overflow: TextOverflow.ellipsis)),
    floatingActionButton: FloatingActionButton.extended(onPressed: () => _editService(null), icon: const Icon(Icons.add), label: const Text('Add service')),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return _HubError(message: 'Services could not be loaded. Check your connection and access permissions.', onRetry: _refresh);
        final items = snapshot.data ?? [];
        if (items.isEmpty) return const _HubEmpty(icon: Icons.handyman_outlined, title: 'No services yet', message: 'This business has no service records in Twimzi.');
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = items[index];
              final price = (item['price'] as num?)?.toDouble();
              return Card(child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.handyman_outlined)),
                title: Text(item['service_name']?.toString() ?? 'Service'),
                subtitle: Text([
                  if ((item['short_description'] ?? '').toString().isNotEmpty) item['short_description'].toString(),
                  if (price != null) '₹${price.toStringAsFixed(0)}',
                  if ((item['duration_minutes'] as num?) != null) '${item['duration_minutes']} min',
                  item['is_active'] == true ? 'Active' : 'Inactive',
                ].join(' • '), maxLines: 3, overflow: TextOverflow.ellipsis),
                trailing: item['is_featured'] == true ? const Icon(Icons.star_rounded, color: Colors.amber) : null,
                onTap: () => showModalBottomSheet<void>(
                  context: context, showDragHandle: true,
                  builder: (context) => SafeArea(child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(item['service_name']?.toString() ?? 'Service', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 10),
                      Text((item['description'] ?? item['short_description'] ?? 'No description provided.').toString()),
                      const SizedBox(height: 12),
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
      ])),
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
          await Supabase.instance.client.from('notifications').update({'is_read': true, 'read_at': DateTime.now().toIso8601String()}).eq('recipient_profile_id', userId).eq('is_read', false);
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
              return Card(color: item['is_read'] == true ? null : Theme.of(context).colorScheme.primaryContainer.withValues(alpha: .35),
                child: ListTile(
                  leading: Icon(item['is_read'] == true ? Icons.notifications_none : Icons.notifications_active_outlined),
                  title: Text(item['title']?.toString() ?? 'Notification'),
                  subtitle: Text('${item['message'] ?? ''}\n${_hubDate(item['created_at'])}'),
                  isThreeLine: true,
                  onTap: () async {
                    if (item['is_read'] != true) {
                      await Supabase.instance.client.from('notifications').update({'is_read': true, 'read_at': DateTime.now().toIso8601String()}).eq('id', item['id']);
                      ref.invalidate(_hubNotificationsProvider);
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
      final row = await _client.from('user_preferences').select().eq('profile_id', id).maybeSingle();
      if (!mounted) return;
      setState(() { _values = row ?? {}; _loading = false; });
    } catch (e) { if (mounted) setState(() { _loading = false; _error = 'Settings could not be loaded.'; }); }
  }

  Future<void> _set(String key, bool value) async {
    final id = _client.auth.currentUser?.id;
    if (id == null) return;
    final previous = _values[key] as bool?;
    setState(() { _values[key] = value; _saving = true; _error = null; });
    try {
      await _client.from('user_preferences').upsert({'profile_id': id, key: value, 'updated_at': DateTime.now().toIso8601String()}, onConflict: 'profile_id');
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
