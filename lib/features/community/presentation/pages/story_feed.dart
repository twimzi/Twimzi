import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../media/presentation/providers/media_provider.dart';
import 'create_story_page.dart';

class BusinessStoryItem {
  const BusinessStoryItem({
    required this.id,
    required this.businessId,
    required this.profileId,
    required this.mediaId,
    required this.caption,
    required this.imageUrl,
    required this.businessName,
    required this.createdAt,
    required this.expiresAt,
  });

  final String id;
  final String businessId;
  final String profileId;
  final String mediaId;
  final String? caption;
  final String imageUrl;
  final String businessName;
  final DateTime createdAt;
  final DateTime expiresAt;
}

final businessStoriesProvider =
    FutureProvider<List<BusinessStoryItem>>((ref) async {
  final now = DateTime.now().toUtc();
  final rows = await Supabase.instance.client
      .from('business_stories')
      .select(
        'id,business_id,profile_id,media_id,caption,created_at,expires_at,'
        'businesses!inner(business_name)',
      )
      .eq('is_active', true)
      .isFilter('deleted_at', null)
      .gt('expires_at', now.toIso8601String())
      .order('created_at', ascending: false)
      .limit(100);

  final data = (rows as List).cast<Map<String, dynamic>>();
  if (data.isEmpty) return const [];

  final mediaIds = data.map((row) => row['media_id'] as String).toSet().toList();
  final urls = await ref
      .read(mediaServiceProvider)
      .getPublicUrls(mediaIds: mediaIds);

  return data.map((row) {
    final business = row['businesses'] as Map<String, dynamic>;
    final createdAt = DateTime.parse(row['created_at'] as String).toLocal();
    return BusinessStoryItem(
      id: row['id'] as String,
      businessId: row['business_id'] as String,
      profileId: row['profile_id'] as String,
      mediaId: row['media_id'] as String,
      caption: row['caption'] as String?,
      imageUrl: urls[row['media_id']] ?? '',
      businessName: business['business_name']?.toString() ?? 'Twimzi business',
      createdAt: createdAt,
      expiresAt: DateTime.parse(row['expires_at'] as String).toLocal(),
    );
  }).where((story) => story.imageUrl.isNotEmpty).toList(growable: false);
});

class StoryStrip extends ConsumerWidget {
  const StoryStrip({super.key, this.onCreate});

  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stories = ref.watch(businessStoriesProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Business stories',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh stories',
                visualDensity: VisualDensity.compact,
                onPressed: () => ref.invalidate(businessStoriesProvider),
                icon: const Icon(Icons.refresh_rounded, size: 20),
              ),
            ],
          ),
          SizedBox(
            height: 104,
            child: stories.when(
              loading: () => const Center(
                child: SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              error: (error, stack) => Center(
                child: TextButton.icon(
                  onPressed: () => ref.invalidate(businessStoriesProvider),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Stories unavailable · Retry'),
                ),
              ),
              data: (items) {
                final grouped = <String, List<BusinessStoryItem>>{};
                for (final story in items) {
                  grouped.putIfAbsent(story.businessId, () => []).add(story);
                }
                final groups = grouped.values.toList()
                  ..sort((a, b) => b.first.createdAt.compareTo(a.first.createdAt));

                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: groups.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _StoryBubble(
                        label: 'Add story',
                        isAdd: true,
                        onTap: onCreate,
                      );
                    }
                    final group = groups[index - 1];
                    return _StoryBubble(
                      label: group.first.businessName,
                      imageUrl: group.first.imageUrl,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => StoryViewerPage(stories: group),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryBubble extends StatelessWidget {
  const _StoryBubble({
    required this.label,
    required this.onTap,
    this.imageUrl,
    this.isAdd = false,
  });

  final String label;
  final String? imageUrl;
  final bool isAdd;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 72,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: isAdd
                      ? null
                      : const LinearGradient(
                          colors: [Color(0xFFF97316), Color(0xFF0D9488)],
                        ),
                  border: isAdd
                      ? Border.all(color: TwimziColors.primary, width: 1.5)
                      : null,
                ),
                child: CircleAvatar(
                  radius: 29,
                  backgroundColor: const Color(0xFFE1F3F0),
                  backgroundImage: imageUrl == null ? null : NetworkImage(imageUrl!),
                  child: imageUrl == null
                      ? Icon(
                          isAdd ? Icons.add_rounded : Icons.storefront_rounded,
                          color: TwimziColors.primary,
                          size: 25,
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
      );
}

class StoryViewerPage extends StatefulWidget {
  const StoryViewerPage({super.key, required this.stories});

  final List<BusinessStoryItem> stories;

  @override
  State<StoryViewerPage> createState() => _StoryViewerPageState();
}

class _StoryViewerPageState extends State<StoryViewerPage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final story = widget.stories[_index];
    final remaining = story.expiresAt.difference(DateTime.now());
    final expiryLabel = remaining.inHours >= 1
        ? '${remaining.inHours}h left'
        : '${remaining.inMinutes.clamp(0, 59)}m left';

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              itemCount: widget.stories.length,
              onPageChanged: (index) => setState(() => _index = index),
              itemBuilder: (context, index) => InteractiveViewer(
                child: Center(
                  child: Image.network(
                    widget.stories[index].imageUrl,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white,
                      size: 56,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 14,
              right: 14,
              child: Column(
                children: [
                  Row(
                    children: List.generate(widget.stories.length, (index) {
                      return Expanded(
                        child: Container(
                          height: 3,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: index <= _index
                                ? Colors.white
                                : Colors.white38,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: Color(0xFFE1F3F0),
                        child: Icon(Icons.storefront_rounded,
                            color: TwimziColors.primary),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          story.businessName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        expiryLabel,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        color: Colors.white,
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if ((story.caption ?? '').trim().isNotEmpty)
              Positioned(
                left: 20,
                right: 20,
                bottom: 28,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    story.caption!,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
              ),
            if (widget.stories.length > 1)
              Positioned(
                left: 0,
                top: 90,
                bottom: 70,
                width: MediaQuery.sizeOf(context).width / 3,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () {
                    if (_index > 0) setState(() => _index--);
                  },
                ),
              ),
            if (widget.stories.length > 1)
              Positioned(
                right: 0,
                top: 90,
                bottom: 70,
                width: MediaQuery.sizeOf(context).width / 3,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () {
                    if (_index < widget.stories.length - 1) {
                      setState(() => _index++);
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
