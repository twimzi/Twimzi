import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _activeBusinessStoriesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final now = DateTime.now().toUtc().toIso8601String();
  final rows = await Supabase.instance.client
      .from('business_stories')
      .select('id,business_id,caption,created_at,expires_at,media_id')
      .eq('is_active', true)
      .isFilter('deleted_at', null)
      .gt('expires_at', now)
      .order('created_at', ascending: false)
      .limit(60);

  final stories = (rows as List).cast<Map<String, dynamic>>();
  if (stories.isEmpty) return const [];

  final businessIds = stories.map((e) => e['business_id'].toString()).toSet().toList();
  final businesses = await Supabase.instance.client
      .from('businesses')
      .select('id,business_name')
      .inFilter('id', businessIds)
      .eq('is_active', true)
      .isFilter('deleted_at', null);

  final businessMap = {
    for (final business in (businesses as List).cast<Map<String, dynamic>>())
      business['id'].toString(): business['business_name']?.toString() ?? 'Business',
  };

  final mediaIds = stories
      .map((e) => e['media_id'])
      .whereType<String>()
      .toSet()
      .toList();
  final mediaRows = mediaIds.isEmpty
      ? <Map<String, dynamic>>[]
      : (await Supabase.instance.client
          .from('media')
          .select('id,bucket_name,object_path,is_public')
          .inFilter('id', mediaIds)
           as List)
          .cast<Map<String, dynamic>>();
  final mediaMap = {for (final item in mediaRows) item['id'].toString(): item};

  final grouped = <String, List<Map<String, dynamic>>>{};
  for (final story in stories) {
    final businessId = story['business_id'].toString();
    if (!businessMap.containsKey(businessId)) continue;
    final media = mediaMap[story['media_id']?.toString()];
    String? imageUrl;
    if (media != null) {
      final storage = Supabase.instance.client.storage.from(
        media['bucket_name'].toString(),
      );
      if (media['is_public'] == true) {
        imageUrl = storage.getPublicUrl(media['object_path'].toString());
      } else {
        final signed = await storage.createSignedUrl(
          media['object_path'].toString(), 3600,
        );
        imageUrl = signed;
      }
    }
    grouped.putIfAbsent(businessId, () => []).add({
      ...story,
      'business_name': businessMap[businessId],
      'image_url': imageUrl,
    });
  }
  return grouped.entries.map((entry) => {
    'business_id': entry.key,
    'business_name': businessMap[entry.key],
    'image_url': entry.value.first['image_url'],
    'stories': entry.value,
  }).toList(growable: false);
});

class BusinessStoriesStrip extends ConsumerWidget {
  const BusinessStoriesStrip({super.key, this.onAddStory});

  final VoidCallback? onAddStory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stories = ref.watch(_activeBusinessStoriesProvider);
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
            data: (items) => ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _StoryAvatar(
                    name: 'Your story',
                    imageUrl: null,
                    isAdd: true,
                    onTap: onAddStory,
                  );
                }
                final story = items[index - 1];
                return _StoryAvatar(
                  name: story['business_name'].toString(),
                  imageUrl: story['image_url'] as String?,
                  onTap: () => _showStory(context, (items[index - 1]['stories'] as List).cast<Map<String, dynamic>>(), 0),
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
