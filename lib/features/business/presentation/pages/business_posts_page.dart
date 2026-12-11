import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../posts/presentation/pages/create_business_post_page.dart';

class BusinessPostsPage extends StatefulWidget {
  const BusinessPostsPage({super.key, required this.businessId, required this.businessName});
  final String businessId;
  final String businessName;

  @override
  State<BusinessPostsPage> createState() => _BusinessPostsPageState();
}

class _BusinessPostsPageState extends State<BusinessPostsPage> {
  final _client = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> _future = _load();

  Future<List<Map<String, dynamic>>> _load() async {
    final rows = await _client.from('business_posts')
        .select('id,post_type,title,short_description,description,is_active,published_at,created_at,like_count,comment_count')
        .eq('business_id', widget.businessId)
        .isFilter('deleted_at', null)
        .order('created_at', ascending: false);
    return (rows as List).cast<Map<String, dynamic>>();
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  Future<void> _edit(Map<String, dynamic> post) async {
    final title = TextEditingController(text: post['title']?.toString() ?? '');
    final description = TextEditingController(text: post['description']?.toString() ?? '');
    var active = post['is_active'] == true;
    var saving = false;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(18, 8, 18, MediaQuery.of(context).viewInsets.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Edit post', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                TextField(controller: title, maxLength: 120,
                  decoration: const InputDecoration(labelText: 'Post title')),
                const SizedBox(height: 8),
                TextField(controller: description, minLines: 3, maxLines: 7, maxLength: 3000,
                  decoration: const InputDecoration(labelText: 'Description', alignLabelWithHint: true)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Visible in community'),
                  value: active,
                  onChanged: (value) => setSheetState(() => active = value),
                ),
                const SizedBox(height: 12),
                SizedBox(width: double.infinity, child: FilledButton(
                  onPressed: saving ? null : () async {
                    if (title.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Post title is required.')),
                      );
                      return;
                    }
                    final user = _client.auth.currentUser;
                    if (user == null) return;
                    setSheetState(() => saving = true);
                    try {
                      final cleanDescription = description.text.trim();
                      await _client.from('business_posts').update({
                        'title': title.text.trim(),
                        'short_description': cleanDescription.isEmpty ? null :
                            cleanDescription.length > 220 ? '${cleanDescription.substring(0, 217)}...' : cleanDescription,
                        'description': cleanDescription.isEmpty ? null : cleanDescription,
                        'is_active': active,
                        'updated_by': user.id,
                        'updated_at': DateTime.now().toUtc().toIso8601String(),
                      }).eq('id', post['id'].toString()).eq('business_id', widget.businessId);
                      if (sheetContext.mounted) Navigator.pop(sheetContext, true);
                    } catch (error) {
                      if (sheetContext.mounted) ScaffoldMessenger.of(sheetContext).showSnackBar(
                        SnackBar(content: Text('Post could not be updated: $error')),
                      );
                    } finally {
                      if (sheetContext.mounted) setSheetState(() => saving = false);
                    }
                  },
                  child: Text(saving ? 'Saving...' : 'Save changes'),
                )),
              ],
            ),
          ),
        ),
      ),
    );
    title.dispose();
    description.dispose();
    if (saved == true) await _refresh();
  }

  Future<void> _delete(Map<String, dynamic> post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete post?'),
        content: Text('Delete "${post['title']}" from your business profile?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep post')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final user = _client.auth.currentUser;
      if (user == null) return;
      await _client.from('business_posts').update({
        'is_active': false,
        'deleted_at': DateTime.now().toUtc().toIso8601String(),
        'updated_by': user.id,
      }).eq('id', post['id'].toString()).eq('business_id', widget.businessId);
      await _refresh();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Post could not be deleted: $error')),
      );
    }
  }

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return '';
    return date.toLocal().toString().substring(0, 10);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TwimziColors.background,
    appBar: AppBar(title: const Text('Manage posts'), actions: [
      IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded)),
    ]),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () async {
        await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => CreateBusinessPostPage(businessId: widget.businessId),
        ));
        await _refresh();
      },
      icon: const Icon(Icons.add),
      label: const Text('Create post'),
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Your posts could not be loaded.'),
            TextButton.icon(onPressed: _refresh, icon: const Icon(Icons.refresh), label: const Text('Retry')),
          ]),
        ));
        final rows = snapshot.data ?? const [];
        if (rows.isEmpty) return const Center(child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('You have not published any posts yet. Create your first business update.'),
        ));
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            itemCount: rows.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final post = rows[index];
              final active = post['is_active'] == true;
              return Card(
                child: ListTile(
                  title: Text(post['title']?.toString() ?? 'Business post',
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${(post['post_type'] ?? 'update').toString().toUpperCase()} • ${_date(post['created_at'])} • ${post['like_count'] ?? 0} likes • ${post['comment_count'] ?? 0} comments'),
                  leading: Icon(active ? Icons.article_outlined : Icons.visibility_off_outlined,
                    color: active ? TwimziColors.primary : Colors.grey),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') _edit(post);
                      if (value == 'delete') _delete(post);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit post')),
                      PopupMenuItem(value: 'delete', child: Text('Delete post')),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    ),
  );
}
