import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../business/data/models/business_model.dart';
import '../../../business/presentation/providers/business_provider.dart';
import '../../../media/presentation/providers/media_provider.dart';
import 'story_feed.dart';

class CreateStoryPage extends ConsumerStatefulWidget {
  const CreateStoryPage({super.key});

  @override
  ConsumerState<CreateStoryPage> createState() => _CreateStoryPageState();
}

class _CreateStoryPageState extends ConsumerState<CreateStoryPage> {
  final _captionController = TextEditingController();
  final _picker = ImagePicker();
  XFile? _image;
  String? _businessId;
  bool _publishing = false;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1440,
        maxHeight: 1920,
      );
      if (picked != null && mounted) setState(() => _image = picked);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to select image: $error')),
        );
      }
    }
  }

  Future<void> _publish(BusinessModel business) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      _message('Please sign in to publish a story.');
      return;
    }
    if (_image == null) {
      _message('Choose a photo for your story.');
      return;
    }
    if (business.ownerProfileId != user.id ||
        !business.isActive ||
        business.deletedAt != null) {
      _message('You can publish stories only for your own active business.');
      return;
    }

    setState(() => _publishing = true);
    String? uploadedMediaId;
    try {
      final upload = await ref.read(mediaServiceProvider).upload(
            file: File(_image!.path),
            folder: 'businesses/${business.id}/stories',
            uploadedBy: user.id,
            isPublic: true,
          );
      uploadedMediaId = upload.mediaId;

      final now = DateTime.now().toUtc();
      await Supabase.instance.client.from('business_stories').insert({
        'business_id': business.id,
        'profile_id': user.id,
        'media_id': upload.mediaId,
        'caption': _captionController.text.trim().isEmpty
            ? null
            : _captionController.text.trim(),
        'expires_at': now.add(const Duration(hours: 24)).toIso8601String(),
        'is_active': true,
      });

      ref.invalidate(businessStoriesProvider);
      ref.invalidate(businessesProvider);
      if (mounted) {
        _message('Your story is live for 24 hours.');
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (uploadedMediaId != null) {
        try {
          await ref.read(mediaServiceProvider).delete(
                mediaId: uploadedMediaId,
              );
        } catch (_) {
          // Preserve the original publishing error; an orphaned upload can be
          // cleaned up by the media retention process.
        }
      }
      if (mounted) _message('Could not publish story: $error');
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final businesses = ref.watch(myBusinessesProvider);
    final userId = Supabase.instance.client.auth.currentUser?.id;

    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(title: const Text('Create a story')),
      body: businesses.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Your businesses could not be loaded.'),
              TextButton(
                onPressed: () => ref.invalidate(myBusinessesProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (items) {
          final owned = items
              .where((business) =>
                  business.ownerProfileId == userId &&
                  business.isActive &&
                  business.deletedAt == null)
              .toList(growable: false);
          if (owned.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Text(
                  'You need an active business profile to publish a story.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          _businessId ??= owned.first.id;
          final selected = owned.firstWhere(
            (business) => business.id == _businessId,
            orElse: () => owned.first,
          );

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Share a moment with your customers',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Stories disappear automatically after 24 hours.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                value: selected.id,
                decoration: const InputDecoration(
                  labelText: 'Publish as business',
                  border: OutlineInputBorder(),
                ),
                items: owned
                    .map((business) => DropdownMenuItem(
                          value: business.id,
                          child: Text(
                            business.businessName,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: _publishing
                    ? null
                    : (value) => setState(() => _businessId = value),
              ),
              const SizedBox(height: 16),
              if (_image == null)
                Container(
                  height: 300,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE1E8E7)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.add_photo_alternate_outlined,
                          size: 54, color: TwimziColors.primary),
                      const SizedBox(height: 12),
                      const Text('Add a photo to your story'),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _publishing
                                ? null
                                : () => _pickImage(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Gallery'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _publishing
                                ? null
                                : () => _pickImage(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const Text('Camera'),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              else
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    children: [
                      Image.file(
                        File(_image!.path),
                        width: double.infinity,
                        height: 360,
                        fit: BoxFit.cover,
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: IconButton.filled(
                          onPressed: _publishing
                              ? null
                              : () => setState(() => _image = null),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ),
                      Positioned(
                        bottom: 10,
                        right: 10,
                        child: FilledButton.tonalIcon(
                          onPressed: _publishing
                              ? null
                              : () => _pickImage(ImageSource.gallery),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Change photo'),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              TextField(
                controller: _captionController,
                enabled: !_publishing,
                maxLength: 300,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Caption (optional)',
                  hintText: 'Add a short message...',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _publishing ? null : () => _publish(selected),
                icon: _publishing
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(_publishing ? 'Publishing...' : 'Publish story'),
              ),
            ],
          );
        },
      ),
    );
  }
}
