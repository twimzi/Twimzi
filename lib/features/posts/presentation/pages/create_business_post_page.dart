import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../business/presentation/providers/business_provider.dart';
import '../../../community/presentation/pages/community_page.dart';
import '../../../media/data/services/supabase_media_service.dart';

class CreateBusinessPostPage extends ConsumerStatefulWidget {
  const CreateBusinessPostPage({super.key, this.businessId});

  final String? businessId;

  @override
  ConsumerState<CreateBusinessPostPage> createState() => _CreateBusinessPostPageState();
}

class _CreateBusinessPostPageState extends ConsumerState<CreateBusinessPostPage> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _businessId;
  bool _saving = false;
  File? _selectedImage;
  final _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _businessId = widget.businessId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
      );
      if (picked != null && mounted) setState(() => _selectedImage = File(picked.path));
    } catch (error) {
      _message('Image could not be selected: $error');
    }
  }

  Future<void> _publish() async {
    final user = Supabase.instance.client.auth.currentUser;
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    if (user == null) {
      _message('Sign in to publish a post.');
      return;
    }
    if (_businessId == null || title.isEmpty) {
      _message('Select a business and enter a post title.');
      return;
    }
    setState(() => _saving = true);
    String? uploadedMediaId;
    String? createdPostId;
    try {
      final post = await Supabase.instance.client.from('business_posts').insert({
        'business_id': _businessId,
        'author_profile_id': user.id,
        'created_by': user.id,
        'post_type': 'update',
        'title': title,
        'short_description': description.isEmpty
            ? null
            : description.length > 220
                ? '${description.substring(0, 217)}...'
                : description,
        'description': description.isEmpty ? null : description,
        'published_at': DateTime.now().toUtc().toIso8601String(),
        'is_active': true,
      }).select('id').single();
      createdPostId = post['id'].toString();

      if (_selectedImage != null) {
        final media = await SupabaseMediaService().upload(
          file: _selectedImage!,
          folder: 'business-posts',
          uploadedBy: user.id,
          isPublic: true,
        );
        uploadedMediaId = media.mediaId;
        await Supabase.instance.client.from('business_post_media').insert({
          'post_id': createdPostId,
          'media_id': media.mediaId,
          'media_type': 'image',
          'is_primary': true,
          'sort_order': 0,
          'is_active': true,
        });
      }
      ref.invalidate(communityPostsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your post has been published.')),
        );
        Navigator.pop(context);
      }
    } catch (error) {
      if (createdPostId != null) {
        try {
          await Supabase.instance.client.from('business_posts')
              .delete().eq('id', createdPostId);
        } catch (_) {}
      }
      if (uploadedMediaId != null) {
        try { await SupabaseMediaService().delete(mediaId: uploadedMediaId); } catch (_) {}
      }
      _message(error.toString().contains('Exact business GPS location')
          ? 'Add the exact GPS location to your business Head Office before publishing.'
          : 'Post could not be published: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    final businesses = ref.watch(myBusinessesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Create a post')),
      body: businesses.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Your businesses could not be loaded.')),
        data: (items) {
          final eligible = items.where((business) =>
            business.businessStatus.toLowerCase() == 'approved' &&
            business.isActive && business.deletedAt == null
          ).toList(growable: false);
          if (eligible.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('You need an approved, active business profile before publishing a post.'),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              DropdownButtonFormField<String>(
                value: _businessId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Publish as business',
                  border: OutlineInputBorder(),
                ),
                items: eligible.map((business) => DropdownMenuItem(
                  value: business.id,
                  child: Text(business.businessName, overflow: TextOverflow.ellipsis),
                )).toList(),
                onChanged: (value) => setState(() => _businessId = value),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Post title',
                  hintText: 'What would you like to share?',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descriptionController,
                textCapitalization: TextCapitalization.sentences,
                minLines: 4,
                maxLines: 8,
                maxLength: 3000,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Share details with your community...',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _saving ? null : _pickImage,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(_selectedImage == null ? 'Add post image' : 'Change post image'),
              ),
              if (_selectedImage != null) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.file(
                    _selectedImage!,
                    height: 190,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _saving ? null : () => setState(() => _selectedImage = null),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Remove image'),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _saving ? null : _publish,
                icon: _saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.publish_rounded),
                label: Text(_saving ? 'Publishing...' : 'Publish post'),
              ),
              const SizedBox(height: 10),
              Text(
                'Posts use your business Head Office GPS location and are published to the public community feed.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: TwimziColors.textSecondary,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
