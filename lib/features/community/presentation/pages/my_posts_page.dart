import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../business/presentation/providers/business_provider.dart';
import 'create_post_page.dart';

final myPostsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final businesses = await ref.watch(myBusinessesProvider.future);
  final ids = businesses.map((item) => item.id).toList(growable: false);
  if (ids.isEmpty) return const [];
  final rows = await Supabase.instance.client
      .from('posts')
      .select('id,business_id,title,description,type,images,is_active,created_at,updated_at')
      .inFilter('business_id', ids)
      .order('created_at', ascending: false)
      .limit(100);
  return (rows as List).cast<Map<String, dynamic>>();
});

class MyPostsPage extends ConsumerStatefulWidget {
  const MyPostsPage({super.key});

  @override
  ConsumerState<MyPostsPage> createState() => _MyPostsPageState();
}

class _MyPostsPageState extends ConsumerState<MyPostsPage> {
  String _filter = 'All';

  Future<void> _createPost() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const CreatePostPage()),
    );
    ref.invalidate(myPostsProvider);
  }

  Future<void> _deletePost(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete post?'),
        content: const Text('This post will be permanently deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await Supabase.instance.client.from('posts').delete().eq('id', id);
      ref.invalidate(myPostsProvider);
      ref.invalidate(myPostsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Post deleted.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not delete post: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final posts = ref.watch(myPostsProvider);
    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(
        title: const Text('My Posts'),
        actions: [
          IconButton(
            tooltip: 'Refresh posts',
            onPressed: () => ref.invalidate(myPostsProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createPost,
        backgroundColor: TwimziColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Create Post'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'All', label: Text('All')),
                ButtonSegment(value: 'Published', label: Text('Published')),
                ButtonSegment(value: 'Inactive', label: Text('Inactive')),
              ],
              selected: {_filter},
              onSelectionChanged: (value) => setState(() => _filter = value.first),
            ),
          ),
          Expanded(
            child: posts.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => _MyPostsState(
                icon: Icons.cloud_off_outlined,
                title: 'Posts could not be loaded',
                message: 'Check your connection and try again.',
                action: 'Retry',
                onPressed: () => ref.invalidate(myPostsProvider),
              ),
              data: (items) {
                final filtered = items.where((post) {
                  final active = post['is_active'] == true;
                  if (_filter == 'Published') return active;
                  if (_filter == 'Inactive') return !active;
                  return true;
                }).toList(growable: false);
                if (filtered.isEmpty) {
                  return _MyPostsState(
                    icon: Icons.article_outlined,
                    title: items.isEmpty ? 'No posts yet' : 'No $_filter posts',
                    message: 'Share business updates with your Twimzi community.',
                    action: items.isEmpty ? 'Create Post' : null,
                    onPressed: items.isEmpty ? _createPost : null,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(myPostsProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final post = filtered[index];
                      final active = post['is_active'] == true;
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(14),
                          leading: CircleAvatar(
                            backgroundColor: TwimziColors.primary.withValues(alpha: .10),
                            child: const Icon(Icons.article_outlined, color: TwimziColors.primary),
                          ),
                          title: Text(post['title']?.toString() ?? 'Untitled post', maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(post['description']?.toString() ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 6),
                                Text(active ? 'Published' : 'Inactive',
                                  style: TextStyle(
                                    color: active ? TwimziColors.primary : TwimziColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  )),
                              ],
                            ),
                          ),
                          trailing: IconButton(
                            tooltip: 'Delete post',
                            onPressed: () => _deletePost(post['id'].toString()),
                            icon: const Icon(Icons.delete_outline_rounded),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MyPostsState extends StatelessWidget {
  const _MyPostsState({required this.icon, required this.title, required this.message, this.action, this.onPressed});
  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: TwimziColors.primary),
          const SizedBox(height: 12),
          Text(title, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          if (action != null && onPressed != null) ...[
            const SizedBox(height: 14),
            FilledButton(onPressed: onPressed, child: Text(action!)),
          ],
        ],
      ),
    ),
  );
}
