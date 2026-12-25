import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../business/presentation/providers/business_provider.dart';
import 'create_story_page.dart';
import 'story_feed.dart';

final communityPostsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final response = await Supabase.instance.client
      .from('business_posts')
      .select(
        'id,business_id,post_type,title,short_description,description,'
        'created_at,like_count,comment_count,share_count,is_featured',
      )
      .eq('is_active', true)
      .isFilter('deleted_at', null)
      .order('is_pinned', ascending: false)
      .order('created_at', ascending: false)
      .limit(50);
  return (response as List).map((row) {
    final post = Map<String, dynamic>.from(row as Map);
    post['type'] = post['post_type'] ?? 'update';
    post['description'] = post['description'] ?? post['short_description'] ?? '';
    return post;
  }).toList();
});

class CommunityPage extends ConsumerWidget {
  const CommunityPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posts = ref.watch(communityPostsProvider);
    final businesses = ref.watch(businessesProvider);
    final businessNames = businesses.maybeWhen(
      data: (items) => {
        for (final business in items) business.id: business.businessName,
      },
      orElse: () => <String, String>{},
    );

    Future<void> createStory() async {
      await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => const CreateStoryPage(),
        ),
      );
      ref.invalidate(businessStoriesProvider);
    }

    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(
        title: const Text('Community'),
        actions: [
          IconButton(
            tooltip: 'Refresh feed',
            onPressed: () {
              ref.invalidate(communityPostsProvider);
              ref.invalidate(businessStoriesProvider);
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          StoryStrip(onCreate: createStory),
          Expanded(
            child: posts.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => _CommunityState(
                icon: Icons.cloud_off_outlined,
                title: 'Community feed unavailable',
                message: 'Please check your connection and try again.',
                action: 'Retry',
                onPressed: () => ref.invalidate(communityPostsProvider),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(communityPostsProvider);
                      ref.invalidate(businessStoriesProvider);
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 70),
                        _CommunityState(
                          icon: Icons.forum_outlined,
                          title: 'Your community is getting started',
                          message:
                              'Business updates and announcements will appear here.',
                        ),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(communityPostsProvider);
                    ref.invalidate(businessStoriesProvider);
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _CommunityPostCard(
                      post: items[index],
                      businessName: businessNames[
                              items[index]['business_id']?.toString()] ??
                          'Twimzi business',
                    ),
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

class _CommunityPostCard extends StatelessWidget {
  const _CommunityPostCard({required this.post, required this.businessName});
  final Map<String, dynamic> post;
  final String businessName;

  @override
  Widget build(BuildContext context) {
    final images = (post['images'] as List?)?.whereType<String>().toList() ??
        const <String>[];
    final createdAt = DateTime.tryParse(post['created_at']?.toString() ?? '');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFE1F3F0),
                  child: Icon(Icons.storefront_outlined,
                      color: TwimziColors.primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(businessName,
                          style: Theme.of(context).textTheme.titleSmall),
                      Text(
                        createdAt == null
                            ? 'Recently shared'
                            : _relativeDate(createdAt),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Chip(
                  label: Text(
                    (post['type'] ?? 'update')
                        .toString()
                        .replaceAll('_', ' '),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              post['title']?.toString() ?? '',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            if ((post['description'] ?? '').toString().trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(post['description'].toString()),
            ],
            if (images.isNotEmpty) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  images.first,
                  width: double.infinity,
                  height: 220,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _relativeDate(DateTime date) {
    final difference = DateTime.now().difference(date.toLocal());
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    return '${date.toLocal().day}/${date.toLocal().month}/${date.toLocal().year}';
  }
}

class _CommunityState extends StatelessWidget {
  const _CommunityState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onPressed,
  });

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
              const SizedBox(height: 14),
              Text(title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              if (action != null) ...[
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: onPressed,
                  child: Text(action!),
                ),
              ],
            ],
          ),
        ),
      );
}
