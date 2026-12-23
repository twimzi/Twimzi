import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../business/presentation/providers/business_provider.dart';
import '../../../posts/data/datasources/posts_remote_datasource.dart';
import '../../../posts/data/models/post_model.dart';
import '../../../posts/domain/entities/post.dart';
import '../../../home/presentation/pages/home_page.dart';

class CreatePostPage extends ConsumerStatefulWidget {
  const CreatePostPage({super.key});

  @override
  ConsumerState<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends ConsumerState<CreatePostPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  String? _businessId;
  PostType _type = PostType.update;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_businessId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select one of your businesses first.')),
      );
      return;
    }
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to publish a post.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final now = DateTime.now().toUtc();
      final post = PostModel(
        id: const Uuid().v4(),
        businessId: _businessId!,
        title: _title.text.trim(),
        description: _description.text.trim(),
        type: _type,
        images: const [],
        videoUrl: null,
        isActive: true,
        createdAt: now,
        updatedAt: now,
      );
      final source = PostsRemoteDataSourceImpl(
        supabaseClient: Supabase.instance.client,
      );
      await source.createPost(post: post);
      ref.invalidate(communityPostsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your post has been published.')),
        );
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not publish post: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final businesses = ref.watch(myBusinessesProvider);
    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(title: const Text('Create a post')),
      body: businesses.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Your businesses could not be loaded.'),
            TextButton(
              onPressed: () => ref.invalidate(myBusinessesProvider),
              child: const Text('Retry'),
            ),
          ]),
        ),
        data: (items) {
          final active = items.where((b) => b.isActive && b.deletedAt == null).toList();
          if (active.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Text(
                  'You need an active business profile before you can publish a business post.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          _businessId ??= active.first.id;
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text('Share an update with your customers',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text('Posts are published under your selected business.',
                  style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 22),
                DropdownButtonFormField<String>(
                  value: _businessId,
                  decoration: const InputDecoration(labelText: 'Publish as business', border: OutlineInputBorder()),
                  items: active.map((b) => DropdownMenuItem(value: b.id, child: Text(b.businessName, overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (value) => setState(() => _businessId = value),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<PostType>(
                  value: _type,
                  decoration: const InputDecoration(labelText: 'Post type', border: OutlineInputBorder()),
                  items: PostType.values.map((t) => DropdownMenuItem(value: t, child: Text(t.name[0].toUpperCase() + t.name.substring(1)))).toList(),
                  onChanged: (value) { if (value != null) setState(() => _type = value); },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _title,
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: 'Title', hintText: 'What would you like to share?', border: OutlineInputBorder()),
                  validator: (value) => (value == null || value.trim().isEmpty) ? 'Enter a post title.' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  minLines: 4,
                  maxLines: 8,
                  maxLength: 2000,
                  decoration: const InputDecoration(labelText: 'Description', hintText: 'Add useful details for your customers...', alignLabelWithHint: true, border: OutlineInputBorder()),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.publish_rounded),
                  label: Text(_saving ? 'Publishing...' : 'Publish post'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
