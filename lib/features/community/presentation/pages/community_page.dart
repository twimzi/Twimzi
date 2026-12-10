import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';

final _communityPostsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final rows = await Supabase.instance.client.rpc(
    'get_public_business_community_feed',
    params: {'p_limit': 40, 'p_offset': 0},
  );
  return (rows as List).cast<Map<String, dynamic>>();
});

class CommunityPage extends ConsumerWidget {
  const CommunityPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posts = ref.watch(_communityPostsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Community'),
        actions: [
          IconButton(
            tooltip: 'Refresh feed',
            onPressed: () => ref.invalidate(_communityPostsProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: posts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.wifi_off_rounded, size: 42),
                const SizedBox(height: 12),
                const Text('Community feed could not be loaded.'),
                TextButton(
                  onPressed: () => ref.invalidate(_communityPostsProvider),
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
        data: (items) => items.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Text('No public business posts yet. Check back soon.'),
                ),
              )
            : RefreshIndicator(
                onRefresh: () async => ref.invalidate(_communityPostsProvider),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) => _CommunityPostCard(
                    post: items[index],
                    onOpenBusiness: () {
                      final businessId = items[index]['business_id'].toString();
                      context.push('/business/$businessId');
                    },
                    onOpenPost: () => _showPostDetails(context, items[index]),
                    onRefresh: () => ref.invalidate(_communityPostsProvider),
                  ),
                ),
              ),
      ),
    );
  }

  void _showPostDetails(BuildContext context, Map<String, dynamic> post) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _PostDetailsSheet(post: post),
    );
  }
}

class _CommunityPostCard extends ConsumerStatefulWidget {
  const _CommunityPostCard({
    required this.post,
    required this.onOpenBusiness,
    required this.onOpenPost,
    required this.onRefresh,
  });

  final Map<String, dynamic> post;
  final VoidCallback onOpenBusiness;
  final VoidCallback onOpenPost;
  final VoidCallback onRefresh;

  @override
  ConsumerState<_CommunityPostCard> createState() => _CommunityPostCardState();
}

class _CommunityPostCardState extends ConsumerState<_CommunityPostCard> {
  bool _isLiked = false;
  bool _likeLoading = false;

  @override
  void initState() {
    super.initState();
    _loadLikeState();
  }

  Future<void> _loadLikeState() async {
    if (Supabase.instance.client.auth.currentUser == null) return;
    try {
      final result = await Supabase.instance.client.rpc(
        'is_business_post_liked',
        params: {'p_post_id': widget.post['id']},
      );
      if (mounted) setState(() => _isLiked = result == true);
    } catch (_) {
      // The feed remains usable if like status cannot be retrieved.
    }
  }

  Future<void> _toggleLike() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to like posts.')),
      );
      return;
    }
    if (_likeLoading) return;
    setState(() => _likeLoading = true);
    try {
      await Supabase.instance.client.rpc(
        _isLiked ? 'unlike_business_post' : 'like_business_post',
        params: {'p_post_id': widget.post['id'], 'p_profile_id': userId},
      );
      if (mounted) {
        setState(() => _isLiked = !_isLiked);
        widget.onRefresh();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update like: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _likeLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final businessName = post['business_name']?.toString() ?? 'Business';
    final title = post['title']?.toString() ?? '';
    final description = (post['short_description'] ?? post['description'] ?? '').toString();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            onTap: widget.onOpenBusiness,
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFE1F3F0),
              child: Icon(Icons.storefront_rounded, color: TwimziColors.primary),
            ),
            title: Text(businessName, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(post['post_type']?.toString() ?? 'Business update'),
            trailing: PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'share') {
                  final handle = post['public_handle']?.toString();
                  final url = handle != null && handle.isNotEmpty
                      ? 'https://www.twimzi.com/@$handle'
                      : 'https://www.twimzi.com/business/${post['business_id']}';
                  await Clipboard.setData(ClipboardData(text: url));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Business link copied.')),
                    );
                  }
                } else if (value == 'save') {
                  try {
                    await Supabase.instance.client.rpc(
                      'save_business_post',
                      params: {'p_post_id': post['id']},
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Post saved.')),
                      );
                    }
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Could not save post: $error')),
                      );
                    }
                  }
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'save', child: Text('Save post')),
                PopupMenuItem(value: 'share', child: Text('Copy business link')),
              ],
            ),
          ),
          InkWell(
            onTap: widget.onOpenPost,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title.isNotEmpty)
                    Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    )),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(description, maxLines: 4, overflow: TextOverflow.ellipsis),
                  ],
                  const SizedBox(height: 10),
                  Text('View post details', style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: TwimziColors.primary,
                  )),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: _likeLoading ? null : _toggleLike,
                  icon: Icon(_isLiked ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined, size: 18),
                  label: Text('${_isLiked ? 'Liked' : 'Like'} ${post['like_count'] ?? 0}'),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: widget.onOpenPost,
                  icon: const Icon(Icons.mode_comment_outlined, size: 18),
                  label: Text('Comment ${post['comment_count'] ?? 0}'),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: widget.onOpenBusiness,
                  icon: const Icon(Icons.storefront_outlined, size: 18),
                  label: const Text('Business'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PostDetailsSheet extends ConsumerStatefulWidget {
  const _PostDetailsSheet({required this.post});
  final Map<String, dynamic> post;

  @override
  ConsumerState<_PostDetailsSheet> createState() => _PostDetailsSheetState();
}

class _PostDetailsSheetState extends ConsumerState<_PostDetailsSheet> {
  final _commentController = TextEditingController();
  List<Map<String, dynamic>> _comments = [];
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    try {
      final result = await Supabase.instance.client.rpc(
        'get_public_business_post_comments',
        params: {'p_post_id': widget.post['id'], 'p_limit': 50, 'p_offset': 0},
      );
      if (!mounted) return;
      setState(() {
        _comments = (result as List).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendComment() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    final text = _commentController.text.trim();
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to comment.')),
      );
      return;
    }
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await Supabase.instance.client.from('business_post_comments').insert({
        'post_id': widget.post['id'],
        'profile_id': userId,
        'comment': text,
        'status': 'active',
      });
      _commentController.clear();
      await _loadComments();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Comment could not be sent: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.of(context).viewInsets.bottom + 20),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * .78,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(post['title']?.toString() ?? 'Post details',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text((post['description'] ?? post['short_description'] ?? '').toString()),
                      const SizedBox(height: 18),
                      Text('Comments', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      if (_loading)
                        const Center(child: CircularProgressIndicator())
                      else if (_comments.isEmpty)
                        const Text('Be the first to comment.')
                      else
                        ..._comments.map((comment) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                          title: Text(comment['comment']?.toString() ?? ''),
                          subtitle: Text(DateTime.tryParse(comment['created_at']?.toString() ?? '')?.toLocal().toString().split('.').first ?? ''),
                        )),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Write a comment...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _sendComment,
                    icon: _sending
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
