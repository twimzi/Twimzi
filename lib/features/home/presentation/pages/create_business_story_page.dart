import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../business/presentation/providers/business_provider.dart';
import '../../../media/presentation/providers/media_provider.dart';
import '../widgets/business_stories_strip.dart';

class CreateBusinessStoryPage extends ConsumerStatefulWidget {
  const CreateBusinessStoryPage({super.key});

  @override
  ConsumerState<CreateBusinessStoryPage> createState() => _CreateBusinessStoryPageState();
}

class _CreateBusinessStoryPageState extends ConsumerState<CreateBusinessStoryPage> {
  final _captionController = TextEditingController();
  final _picker = ImagePicker();
  XFile? _image;
  String? _businessId;
  bool _uploading = false;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1440,
    );
    if (image != null && mounted) setState(() => _image = image);
  }

  Future<void> _publish() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      _message('Sign in to add a story.');
      return;
    }
    if (_businessId == null || _image == null) {
      _message('Select a business and choose an image.');
      return;
    }

    setState(() => _uploading = true);
    String? uploadedMediaId;
    try {
      final media = await ref.read(mediaProvider.notifier).uploadImage(
        file: File(_image!.path),
        folder: 'businesses/$_businessId/stories',
        uploadedBy: user.id,
        isPublic: true,
      );
      uploadedMediaId = media.mediaId;

      await Supabase.instance.client.from('business_stories').insert({
        'business_id': _businessId,
        'profile_id': user.id,
        'media_id': media.mediaId,
        'caption': _captionController.text.trim().isEmpty
            ? null
            : _captionController.text.trim(),
        'expires_at': DateTime.now().toUtc().add(const Duration(hours: 24)).toIso8601String(),
        'is_active': true,
      });

      ref.invalidate(activeBusinessStoriesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your story is live for 24 hours.')),
        );
        Navigator.pop(context);
      }
    } catch (error) {
      if (uploadedMediaId != null) {
        try {
          await ref.read(mediaServiceProvider).delete(mediaId: uploadedMediaId);
        } catch (_) {
          // Preserve the original publish error; an orphaned upload can be cleaned up.
        }
      }
      _message('Story could not be published: $error');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    final businesses = ref.watch(myBusinessesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Add a story')),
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
                child: Text('You need an approved, active business profile before adding a story.'),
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
                  labelText: 'Share story as',
                  border: OutlineInputBorder(),
                ),
                items: eligible.map((business) => DropdownMenuItem(
                  value: business.id,
                  child: Text(business.businessName, overflow: TextOverflow.ellipsis),
                )).toList(),
                onChanged: (value) => setState(() => _businessId = value),
              ),
              const SizedBox(height: 18),
              InkWell(
                onTap: _uploading ? null : _pickImage,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  height: 300,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE1F3F0),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFB7DED8)),
                  ),
                  child: _image == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate_outlined, size: 48, color: Color(0xFF0D9488)),
                            SizedBox(height: 10),
                            Text('Choose a story image'),
                            SizedBox(height: 4),
                            Text('JPEG, PNG, WebP or GIF · max 10 MB'),
                          ],
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Image.file(File(_image!.path), fit: BoxFit.cover),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _captionController,
                maxLength: 300,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Caption (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _uploading ? null : _publish,
                icon: _uploading
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send_rounded),
                label: Text(_uploading ? 'Uploading...' : 'Publish story'),
              ),
              const SizedBox(height: 8),
              Text(
                'Stories expire automatically after 24 hours.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}
