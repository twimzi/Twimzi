import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../media/data/services/supabase_media_service.dart';

class BusinessMediaGalleryPage extends StatefulWidget {
  const BusinessMediaGalleryPage({super.key, required this.businessId});
  final String businessId;

  @override
  State<BusinessMediaGalleryPage> createState() => _BusinessMediaGalleryPageState();
}

class _BusinessMediaGalleryPageState extends State<BusinessMediaGalleryPage> {
  final _client = Supabase.instance.client;
  final _picker = ImagePicker();
  late final SupabaseMediaService _media = SupabaseMediaService(client: _client);
  bool _loading = true;
  bool _savingLogo = false;
  bool _savingCover = false;
  bool _addingGallery = false;
  String? _logoId;
  String? _coverId;
  String? _logoUrl;
  String? _coverUrl;
  List<Map<String, dynamic>> _gallery = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw const AuthException('Sign in to manage business media.');
      final business = await _client
          .from('businesses')
          .select('logo_media_id,cover_media_id')
          .eq('id', widget.businessId)
          .eq('owner_profile_id', user.id)
          .isFilter('deleted_at', null)
          .maybeSingle();
      if (business == null) throw const PostgrestException(message: 'Business not found or access denied.');
      _logoId = business['logo_media_id']?.toString();
      _coverId = business['cover_media_id']?.toString();
      final rows = await _client
          .from('business_media')
          .select('id,media_id,display_order')
          .eq('business_id', widget.businessId)
          .order('display_order');
      _gallery = (rows as List).cast<Map<String, dynamic>>();
      _logoUrl = _logoId == null ? null : await _media.getUrl(mediaId: _logoId!);
      _coverUrl = _coverId == null ? null : await _media.getUrl(mediaId: _coverId!);
      for (final item in _gallery) {
        item['public_url'] = await _media.getUrl(mediaId: item['media_id'].toString());
      }
    } catch (error) {
      _error = error.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickAndUpload(String kind) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      _message('Sign in to manage business media.');
      return;
    }
    final isLogo = kind == 'logo';
    final isCover = kind == 'cover';
    setState(() {
      if (isLogo) _savingLogo = true;
      if (isCover) _savingCover = true;
      if (!isLogo && !isCover) _addingGallery = true;
      _error = null;
    });
    String? uploadedId;
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1800,
      );
      if (picked == null) return;
      final upload = await _media.upload(
        file: File(picked.path),
        folder: 'businesses/${widget.businessId}/$kind',
        uploadedBy: user.id,
        isPublic: true,
      );
      uploadedId = upload.mediaId;

      if (isLogo || isCover) {
        final oldId = isLogo ? _logoId : _coverId;
        await _client.from('businesses').update({
          (isLogo ? 'logo_media_id' : 'cover_media_id'): upload.mediaId,
          'updated_by': user.id,
        }).eq('id', widget.businessId).eq('owner_profile_id', user.id);
        if (isLogo) {
          _logoId = upload.mediaId;
          _logoUrl = upload.publicUrl;
        } else {
          _coverId = upload.mediaId;
          _coverUrl = upload.publicUrl;
        }
        if (oldId != null && oldId != upload.mediaId) {
          try { await _media.delete(mediaId: oldId); } catch (_) {}
        }
      } else {
        final inserted = await _client.from('business_media').insert({
          'business_id': widget.businessId,
          'media_id': upload.mediaId,
          'display_order': _gallery.length,
        }).select('id,media_id,display_order').single();
        _gallery = [..._gallery, {
          ...inserted,
          'public_url': upload.publicUrl,
        }];
      }
      uploadedId = null;
      if (mounted) _message('Business media updated.');
    } catch (error) {
      if (uploadedId != null) {
        try { await _media.delete(mediaId: uploadedId); } catch (_) {}
      }
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() {
          _savingLogo = false;
          _savingCover = false;
          _addingGallery = false;
        });
      }
    }
  }

  Future<void> _removeGalleryItem(Map<String, dynamic> item) async {
    try {
      await _client.from('business_media')
          .delete()
          .eq('id', item['id'].toString())
          .eq('business_id', widget.businessId);
      setState(() => _gallery.removeWhere((row) => row['id'] == item['id']));
      await _media.delete(mediaId: item['media_id'].toString());
      _message('Gallery image removed.');
    } catch (error) {
      _message('Could not remove image: $error');
    }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Widget _imagePreview(String? url, {double height = 150, double? width}) {
    if (url == null || url.isEmpty) {
      return Container(
        height: height,
        width: width,
        color: TwimziColors.primary.withValues(alpha: .08),
        child: const Center(child: Icon(Icons.image_outlined, size: 40, color: TwimziColors.primary)),
      );
    }
    return Image.network(
      url,
      height: height,
      width: width,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        height: height,
        width: width,
        color: TwimziColors.primary.withValues(alpha: .08),
        child: const Icon(Icons.broken_image_outlined, color: TwimziColors.primary),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TwimziColors.background,
    appBar: AppBar(
      title: const Text('Branding & gallery'),
      actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (_error != null) Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                ),
                Text('Business logo', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                Row(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(16), child: _imagePreview(_logoUrl, height: 104, width: 104)),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Use a clear square logo so customers can recognize your business.'),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _savingLogo ? null : () => _pickAndUpload('logo'),
                      icon: _savingLogo ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.upload_outlined),
                      label: Text(_savingLogo ? 'Uploading...' : 'Upload logo'),
                    ),
                  ])),
                ]),
                const SizedBox(height: 24),
                Text('Cover image', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                ClipRRect(borderRadius: BorderRadius.circular(16), child: _imagePreview(_coverUrl, height: 160, width: double.infinity)),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _savingCover ? null : () => _pickAndUpload('cover'),
                    icon: _savingCover ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.image_outlined),
                    label: Text(_savingCover ? 'Uploading...' : 'Upload cover'),
                  ),
                ),
                const SizedBox(height: 24),
                Row(children: [
                  Expanded(child: Text('Gallery', style: Theme.of(context).textTheme.titleLarge)),
                  FilledButton.tonalIcon(
                    onPressed: _addingGallery ? null : () => _pickAndUpload('gallery'),
                    icon: _addingGallery ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Add image'),
                  ),
                ]),
                const SizedBox(height: 12),
                if (_gallery.isEmpty)
                  const Card(child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: Text('Your business gallery is empty. Add photos of your products, premises or work.')),
                  ))
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _gallery.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemBuilder: (context, index) {
                      final item = _gallery[index];
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: _imagePreview(item['public_url']?.toString(), height: 160, width: double.infinity),
                          ),
                          Positioned(
                            top: 6,
                            right: 6,
                            child: IconButton.filled(
                              tooltip: 'Remove image',
                              onPressed: () => _removeGalleryItem(item),
                              icon: const Icon(Icons.delete_outline_rounded),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
  );
}
