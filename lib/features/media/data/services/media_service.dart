import 'dart:io';

abstract class MediaService {
  Future<MediaUploadResponse> upload({
    required File file,
    required String folder,
    required String uploadedBy,
    bool isPublic = true,
  });

  Future<void> delete({
    required String mediaId,
  });

  Future<String?> getUrl({
    required String mediaId,
  });

  /// Resolves URLs for public media records, including media uploaded by
  /// other businesses. The Edge Function only returns records marked public.
  Future<Map<String, String>> getPublicUrls({
    required List<String> mediaIds,
  });
}

class MediaUploadResponse {
  final String mediaId;
  final String objectPath;
  final String publicUrl;

  const MediaUploadResponse({
    required this.mediaId,
    required this.objectPath,
    required this.publicUrl,
  });
}
