import 'dart:convert';
import 'dart:io';

import 'package:mime/mime.dart';
import 'package:path/path.dart' as path;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'media_service.dart';

class SupabaseMediaService implements MediaService {
  SupabaseMediaService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<MediaUploadResponse> upload({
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
      final message = data is Map ? data['error'] : null;
      throw Exception(message?.toString() ?? 'Media upload failed.');
    }

    return MediaUploadResponse(
      mediaId: data['mediaId'] as String,
      objectPath: data['objectPath'] as String,
      publicUrl: data['publicUrl'] as String,
    );
  }

  @override
  Future<void> delete({required String mediaId}) async {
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
  Future<String?> getUrl({required String mediaId}) async {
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

  @override
  Future<Map<String, String>> getPublicUrls({
    required List<String> mediaIds,
  }) async {
    if (mediaIds.isEmpty) return const {};
    final uniqueIds = mediaIds.toSet().toList(growable: false);
    if (uniqueIds.length > 100) {
      throw ArgumentError('A maximum of 100 media URLs can be resolved at once.');
    }
    final response = await _client.functions.invoke(
      'upload-media',
      body: {
        'action': 'getPublicUrls',
        'mediaIds': uniqueIds,
      },
    );
    final data = response.data;
    if (response.status < 200 || response.status >= 300 || data is! Map) {
      throw Exception(
        data is Map
            ? data['error']?.toString() ?? 'Unable to retrieve public media URLs.'
            : 'Unable to retrieve public media URLs.',
      );
    }
    final rawUrls = data['urls'];
    if (rawUrls is! Map) return const {};
    return rawUrls.map(
      (key, value) => MapEntry(key.toString(), value.toString()),
    );
  }
}
