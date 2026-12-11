import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final activeBusinessStoriesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final response = await Supabase.instance.client.rpc(
    'get_public_business_stories_v2',
    params: {'p_limit': 50},
  );
  final stories = (response as List).cast<Map<String, dynamic>>();
  if (stories.isEmpty) return const [];

  final mediaIds = stories
      .map((story) => story['media_id'].toString())
      .toSet()
      .toList(growable: false);
  final mediaResponse = await Supabase.instance.client.functions.invoke(
    'upload-media',
    body: {'action': 'getUrls', 'mediaIds': mediaIds},
  );
  final mediaData = mediaResponse.data;
  final urls = mediaResponse.status >= 200 &&
          mediaResponse.status < 300 &&
          mediaData is Map &&
          mediaData['urls'] is Map
      ? (mediaData['urls'] as Map).cast<String, dynamic>()
      : <String, dynamic>{};
  final resolved = stories.map((story) => {
    ...story,
    'image_url': urls[story['media_id'].toString()]?.toString(),
  }).toList(growable: false);

  final grouped = <String, List<Map<String, dynamic>>>{};
  for (final story in resolved) {
    grouped.putIfAbsent(story['business_id'].toString(), () => []).add(story);
  }
  return grouped.entries.map((entry) => {
    'business_id': entry.key,
    'business_name': entry.value.first['business_name'],
    'image_url': entry.value.first['image_url'],
    'stories': entry.value,
  }).toList(growable: false);
});

class BusinessStoriesStrip extends ConsumerWidget {
  const BusinessStoriesStrip({super.key, this.onAddStory});

  final VoidCallback? onAddStory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stories = ref.watch(activeBusinessStoriesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Stories', style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
        )),
        const SizedBox(height: 10),
        SizedBox(
          height: 104,
          child: stories.when(
            loading: () => const Center(
              child: SizedBox(width: 22, height: 22,
                child: CircularProgressIndicator(strokeWidth: 2)),
            ),
            error: (_, __) => const Center(child: Text('Stories are temporarily unavailable')),
            data: (items) => items.isEmpty && onAddStory == null
                ? const Center(child: Text('No active stories yet'))
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: items.length + (onAddStory == null ? 0 : 1),
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (context, index) {
                      if (onAddStory != null && index == 0) {
                        return _StoryAvatar(
                          name: 'Your story',
                          imageUrl: null,
                          isAdd: true,
                          onTap: onAddStory,
                        );
                      }
                      final storyIndex = onAddStory == null ? index : index - 1;
                      final story = items[storyIndex];
                      return _StoryAvatar(
                        name: story['business_name'].toString(),
                        imageUrl: story['image_url'] as String?,
                        onTap: () => _showStory(
                          context,
                          (story['stories'] as List).cast<Map<String, dynamic>>(),
                          0,
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  void _showStory(
    BuildContext context,
    List<Map<String, dynamic>> stories,
    int initialIndex,
  ) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black,
      builder: (dialogContext) => _StoryViewer(
        stories: stories,
        initialIndex: initialIndex,
      ),
    );
  }
}

class _StoryAvatar extends StatelessWidget {
  const _StoryAvatar({
    required this.name,
    required this.imageUrl,
    this.isAdd = false,
    this.onTap,
  });

  final String name;
  final String? imageUrl;
  final bool isAdd;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(40),
    child: SizedBox(
      width: 68,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: isAdd ? null : const LinearGradient(
                colors: [Color(0xFF0D9488), Color(0xFFF97316)],
              ),
              border: isAdd ? Border.all(color: Colors.black12) : null,
            ),
            child: CircleAvatar(
              radius: 29,
              backgroundColor: const Color(0xFFE1F3F0),
              backgroundImage: imageUrl == null ? null : NetworkImage(imageUrl!),
              child: imageUrl == null
                  ? Icon(isAdd ? Icons.add_rounded : Icons.storefront_rounded,
                      color: const Color(0xFF0D9488))
                  : null,
            ),
          ),
          const SizedBox(height: 5),
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    ),
  );
}

class _StoryViewer extends StatefulWidget {
  const _StoryViewer({required this.stories, required this.initialIndex});
  final List<Map<String, dynamic>> stories;
  final int initialIndex;

  @override
  State<_StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<_StoryViewer> {
  late final PageController _controller = PageController(initialPage: widget.initialIndex);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog.fullscreen(
    backgroundColor: Colors.black,
    child: Stack(
      children: [
        PageView.builder(
          controller: _controller,
          itemCount: widget.stories.length,
          itemBuilder: (context, index) {
            final story = widget.stories[index];
            final imageUrl = story['image_url'] as String?;
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (imageUrl != null)
                  Expanded(child: Image.network(imageUrl, fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Center(
                      child: Icon(Icons.broken_image_outlined, color: Colors.white, size: 48),
                    )))
                else
                  const Expanded(child: Center(
                    child: Icon(Icons.photo_outlined, color: Colors.white, size: 48),
                  )),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(story['business_name'].toString(),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      if ((story['caption'] ?? '').toString().isNotEmpty)
                        Text(story['caption'].toString(),
                          style: const TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded, color: Colors.white),
            ),
          ),
        ),
      ],
    ),
  );
}
