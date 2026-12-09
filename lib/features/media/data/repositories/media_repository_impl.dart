import 'dart:convert';
import 'dart:io';

import 'package:mime/mime.dart';
import 'package:path/path.dart' as path;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'media_repository.dart';

class MediaRepositoryImpl implements MediaRepository {
  MediaRepositoryImpl({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<MediaUploadResult> uploadImage({
    required File file,
    required String folder,
    required String uploadedBy,
    bool isPublic = true,
  }) async {
    final currentUser = _client.auth.currentUser;
    if (currentUser == null) {
      throw StateError('Sign in before uploading media.');
    }
    if (currentUser.id != uploadedBy) {
      throw StateError('You can only upload media for your own account.');
    }
    if (!isPublic) {
      throw UnsupportedError('Private media uploads are not enabled yet.');
    }

    final bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > 10 * 1024 * 1024) {
      throw ArgumentError('Choose an image between 1 byte and 10 MB.');
    }
    final mimeType = lookupMimeType(file.path);
    const supportedTypes = {
      'image/jpeg',
      'image/png',
      'image/webp',
      'image/gif',
    };
    if (mimeType == null || !supportedTypes.contains(mimeType)) {
      throw ArgumentError('Only JPEG, PNG, WebP and GIF images are supported.');
    }

    final response = await _client.functions.invoke(
      'upload-media',
      body: {
        'action': 'upload',
        'folder': folder,
        'fileName': path.basename(file.path),
        'mimeType': mimeType,
        'fileBase64': base64Encode(bytes),
        'isPublic': true,
      },
    );

    final data = response.data;
    if (response.status < 200 || response.status >= 300 || data is! Map) {
      throw Exception(
        data is Map
            ? data['error']?.toString() ?? 'Image upload failed.'
            : 'Image upload failed.',
      );
    }

    return MediaUploadResult(
      mediaId: data['mediaId'] as String,
      objectPath: data['objectPath'] as String,
      publicUrl: data['publicUrl'] as String,
    );
  }

  @override
  Future<void> deleteMedia({required String mediaId}) async {
    final response = await _client.functions.invoke(
      'upload-media',
      body: {'action': 'delete', 'mediaId': mediaId},
    );
    final data = response.data;
    if (response.status < 200 || response.status >= 300 || data is! Map) {
      throw Exception(
        data is Map
            ? data['error']?.toString() ?? 'Media deletion failed.'
            : 'Media deletion failed.',
      );
    }
  }

  @override
  Future<String?> getPublicUrl({required String mediaId}) async {
    final response = await _client.functions.invoke(
      'upload-media',
      body: {'action': 'getUrl', 'mediaId': mediaId},
    );
    final data = response.data;
    if (response.status == 404) return null;
    if (response.status < 200 || response.status >= 300 || data is! Map) {
      throw Exception(
        data is Map
            ? data['error']?.toString() ?? 'Unable to retrieve media URL.'
            : 'Unable to retrieve media URL.',
      );
    }
    return data['publicUrl'] as String?;
  }
}
