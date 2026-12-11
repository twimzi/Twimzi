import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../business/presentation/providers/business_provider.dart';
import '../../../media/data/repositories/media_repository_impl.dart';

class CommunityComposerPage extends ConsumerStatefulWidget {
  const CommunityComposerPage({super.key, required this.isStory});
  final bool isStory;

  @override
  ConsumerState<CommunityComposerPage> createState() => _CommunityComposerPageState();
}

class _CommunityComposerPageState extends ConsumerState<CommunityComposerPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();
  File? _image;
  String? _businessId;
  bool _publishing = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 88,
      maxWidth: 2000,
    );
    if (picked == null) return;
    final file = File(picked.path);
    if (await file.length() > 10 * 1024 * 1024) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose an image smaller than 10 MB.')),
      );
      return;
    }
    if (mounted) setState(() => _image = file);
  }

  String _slug(String value) => value
      .toLowerCase()
      .trim()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');

  Future<void> _publish() async {
    if (!_formKey.currentState!.validate()) return;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to publish community content.')),
      );
      return;
    }
    if (_businessId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a business first.')),
      );
      return;
    }
    if (_image == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose an image to publish.')),
      );
      return;
    }

    setState(() => _publishing = true);
    try {
      final mediaRepository = MediaRepositoryImpl();
      if (widget.isStory) {
        final media = await mediaRepository.uploadImage(
          file: _image!,
          folder: 'businesses/$_businessId/stories',
          uploadedBy: user.id,
          isPublic: true,
        );
        await Supabase.instance.client.from('business_stories').insert({
          'business_id': _businessId,
          'profile_id': user.id,
          'media_id': media.mediaId,
          'caption': _descriptionController.text.trim().isEmpty
              ? null : _descriptionController.text.trim(),
          'expires_at': DateTime.now().toUtc().add(const Duration(hours: 24)).toIso8601String(),
          'is_active': true,
        });
      } else {
        final title = _titleController.text.trim();
        final post = await Supabase.instance.client.from('business_posts').insert({
          'business_id': _businessId,
          'author_profile_id': user.id,
          'created_by': user.id,
          'post_type': 'update',
          'title': title,
          'slug': '${_slug(title)}-${DateTime.now().millisecondsSinceEpoch}',
          'short_description': _descriptionController.text.trim(),
          'description': _descriptionController.text.trim(),
          'is_active': true,
          'published_at': DateTime.now().toUtc().toIso8601String(),
        }).select('id').single();
        final media = await mediaRepository.uploadImage(
          file: _image!,
          folder: 'businesses/$_businessId/posts/${post['id']}',
          uploadedBy: user.id,
          isPublic: true,
        );
        await Supabase.instance.client.from('business_post_media').insert({
          'post_id': post['id'],
          'media_id': media.mediaId,
          'media_type': 'image',
          'sort_order': 0,
          'is_primary': true,
          'is_active': true,
        });
      }

      ref.invalidate(myBusinessesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.isStory
            ? 'Story published for 24 hours.'
            : 'Your business post is now published.')),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not publish: $error')),
      );
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final businesses = ref.watch(myBusinessesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(widget.isStory ? 'Add a Story' : 'Create a Post')),
      body: businesses.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Your businesses could not be loaded: $error', textAlign: TextAlign.center),
        )),
        data: (items) {
          if (items.isEmpty) {
            return const Center(child: Padding(
              padding: EdgeInsets.all(28),
              child: Text('You need an active business profile to publish a post or story.', textAlign: TextAlign.center),
            ));
          }
          _businessId ??= items.first.id;
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Text(widget.isStory
                    ? 'Share a photo with your customers. Stories disappear after 24 hours.'
                    : 'Publish an update that appears in the Twimzi Community feed.',
                  style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 18),
                DropdownButtonFormField<String>(
                  value: _businessId,
                  decoration: const InputDecoration(labelText: 'Business', border: OutlineInputBorder()),
                  items: items.map((business) => DropdownMenuItem(
                    value: business.id, child: Text(business.businessName),
                  )).toList(),
                  onChanged: (value) => setState(() => _businessId = value),
                ),
                if (!widget.isStory) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(labelText: 'Post title', border: OutlineInputBorder()),
                    validator: (value) => value == null || value.trim().isEmpty ? 'Enter a post title.' : null,
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: widget.isStory ? 500 : 2000,
                  decoration: InputDecoration(
                    labelText: widget.isStory ? 'Caption (optional)' : 'What would you like to share?',
                    border: const OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => !widget.isStory && (value == null || value.trim().isEmpty)
                      ? 'Add a description for your post.' : null,
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _publishing ? null : _pickImage,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 220,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF5F3),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: TwimziColors.primary.withValues(alpha: .25)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _image == null
                        ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.add_photo_alternate_outlined, size: 42, color: TwimziColors.primary),
                            SizedBox(height: 8),
                            Text('Choose an image · up to 10 MB'),
                          ]))
                        : Image.file(_image!, width: double.infinity, fit: BoxFit.contain),
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: _publishing ? null : _publish,
                  icon: _publishing
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.publish_rounded),
                  label: Text(_publishing ? 'Publishing...' : widget.isStory ? 'Publish Story' : 'Publish Post'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
