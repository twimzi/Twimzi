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
  final _client = Supabase.instance.client;
  late final PageController _controller = PageController(initialPage: widget.initialIndex);
  final Set<String> _likedStoryIds = <String>{};
  int _currentIndex = 0;
  bool _reactionBusy = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _loadLikeState(_currentIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadLikeState(int index) async {
    final user = _client.auth.currentUser;
    if (user == null || index < 0 || index >= widget.stories.length) return;
    final storyId = widget.stories[index]['id'].toString();
    try {
      final existing = await _client.from('business_story_reactions')
          .select('id')
          .eq('story_id', storyId)
          .eq('profile_id', user.id)
          .maybeSingle();
      if (!mounted) return;
      setState(() {
        if (existing != null) {
          _likedStoryIds.add(storyId);
        } else {
          _likedStoryIds.remove(storyId);
        }
      });
    } catch (_) {
      // Story viewing remains available if reaction state cannot be fetched.
    }
  }

  Future<void> _toggleLike(Map<String, dynamic> story) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to react to stories.')),
      );
      return;
    }
    if (_reactionBusy) return;
    final storyId = story['id'].toString();
    setState(() => _reactionBusy = true);
    try {
      final existing = await _client.from('business_story_reactions')
          .select('id')
          .eq('story_id', storyId)
          .eq('profile_id', user.id)
          .maybeSingle();
      if (existing != null) {
        await _client.from('business_story_reactions')
            .delete()
            .eq('id', existing['id'].toString());
        if (mounted) setState(() => _likedStoryIds.remove(storyId));
      } else {
        await _client.from('business_story_reactions').insert({
          'story_id': storyId,
          'profile_id': user.id,
          'reaction_type': 'like',
        });
        if (mounted) setState(() => _likedStoryIds.add(storyId));
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Story reaction could not be saved: $error')),
      );
    } finally {
      if (mounted) setState(() => _reactionBusy = false);
    }
  }

  Future<void> _showComments(Map<String, dynamic> story) async {
    final user = _client.auth.currentUser;
    final controller = TextEditingController();
    var submitting = false;
    late Future<List<Map<String, dynamic>>> commentsFuture = _loadComments(story['id'].toString());

    Future<void> refreshComments(StateSetter setSheetState) async {
      setSheetState(() => commentsFuture = _loadComments(story['id'].toString()));
      await commentsFuture;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(18, 8, 18, MediaQuery.of(context).viewInsets.bottom + 18),
            child: SizedBox(
              height: MediaQuery.of(context).size.height * .65,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Story comments', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 10),
                  Expanded(
                    child: FutureBuilder<List<Map<String, dynamic>>>(
                      future: commentsFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (snapshot.hasError) {
                          return Center(child: TextButton(
                            onPressed: () => refreshComments(setSheetState),
                            child: const Text('Could not load comments. Retry'),
                          ));
                        }
                        final rows = snapshot.data ?? const [];
                        if (rows.isEmpty) return const Center(child: Text('No comments yet. Start the conversation.'));
                        return ListView.separated(
                          itemCount: rows.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) => ListTile(
                            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                            title: Text(rows[index]['comment']?.toString() ?? ''),
                            subtitle: Text(DateTime.tryParse(rows[index]['created_at']?.toString() ?? '')?.toLocal().toString().substring(0, 16) ?? ''),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: TextField(
                      controller: controller,
                      minLines: 1,
                      maxLines: 3,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        hintText: 'Write a comment...',
                        border: OutlineInputBorder(),
                        counterText: '',
                      ),
                    )),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: submitting ? null : () async {
                        if (user == null) {
                          ScaffoldMessenger.of(sheetContext).showSnackBar(
                            const SnackBar(content: Text('Sign in to comment on stories.')),
                          );
                          return;
                        }
                        if (controller.text.trim().isEmpty) return;
                        setSheetState(() => submitting = true);
                        try {
                          await _client.from('business_story_comments').insert({
                            'story_id': story['id'].toString(),
                            'profile_id': user.id,
                            'created_by': user.id,
                            'comment': controller.text.trim(),
                          });
                          controller.clear();
                          await refreshComments(setSheetState);
                        } catch (error) {
                          if (sheetContext.mounted) ScaffoldMessenger.of(sheetContext).showSnackBar(
                            SnackBar(content: Text('Comment could not be sent: $error')),
                          );
                        } finally {
                          setSheetState(() => submitting = false);
                        }
                      },
                      icon: submitting
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.send_rounded),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    controller.dispose();
  }

  Future<List<Map<String, dynamic>>> _loadComments(String storyId) async {
    final rows = await _client.from('business_story_comments')
        .select('id,profile_id,comment,created_at')
        .eq('story_id', storyId)
        .eq('status', 'active')
        .isFilter('deleted_at', null)
        .order('created_at');
    return (rows as List).cast<Map<String, dynamic>>();
  }

  @override
  Widget build(BuildContext context) => Dialog.fullscreen(
    backgroundColor: Colors.black,
    child: Stack(
      children: [
        PageView.builder(
          controller: _controller,
          itemCount: widget.stories.length,
          onPageChanged: (index) {
            setState(() => _currentIndex = index);
            _loadLikeState(index);
          },
          itemBuilder: (context, index) {
            final story = widget.stories[index];
            final imageUrl = story['image_url'] as String?;
            final storyId = story['id'].toString();
            final liked = _likedStoryIds.contains(storyId);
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
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Column(
                    children: [
                      Text(story['business_name'].toString(),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      if ((story['caption'] ?? '').toString().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(story['caption'].toString(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white)),
                        ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            onPressed: _reactionBusy ? null : () => _toggleLike(story),
                            icon: Icon(liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              color: liked ? Colors.redAccent : Colors.white, size: 28),
                          ),
                          IconButton(
                            onPressed: () => _showComments(story),
                            icon: const Icon(Icons.mode_comment_outlined, color: Colors.white, size: 26),
                          ),
                          Text('${index + 1} / ${widget.stories.length}',
                            style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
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
