import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/create_business_request.dart';
import '../models/business_model.dart';
import '../../../media/data/services/supabase_media_service.dart';

class BusinessRepository {
  BusinessRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String _normalizeHandle(String value) => value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9_]+'), '_')
      .replaceAll(RegExp(r'_+'), '_')
      .replaceAll(RegExp(r'^_|_
  BusinessModel _publicBusiness(dynamic row) {
    if (row is! Map) {
      throw const FormatException('Business response was not an object.');
    }
    return BusinessModel.fromJson(Map<String, dynamic>.from(row));
  }

  Future<List<BusinessModel>> getBusinesses() async {
    final response = await _client.rpc(
      'get_public_business_directory',
      params: {'p_query': null, 'p_limit': 100, 'p_offset': 0},
    );
    if (response is! List) {
      throw const FormatException('Business directory returned an invalid response.');
    }
    return response.map(_publicBusiness).toList(growable: false);
  }

  Future<List<BusinessModel>> getMyBusinesses() async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];

    final response = await _client
        .from('businesses')
        .select()
        .eq('owner_profile_id', user.id)
        .isFilter('deleted_at', null)
        .order('business_name');

    return (response as List)
        .map((row) => BusinessModel.fromJson(row as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<BusinessModel> getBusiness(String id) async {
    final response = await _client.rpc(
      'get_public_business_profile',
      params: {'p_business_id': id},
    );
    if (response != null) return _publicBusiness(response);

    // Owners may preview their own draft or pending business; public users
    // remain restricted to the approved public RPC above.
    final user = _client.auth.currentUser;
    if (user != null) {
      final ownBusiness = await _client.from('businesses')
          .select()
          .eq('id', id)
          .eq('owner_profile_id', user.id)
          .isFilter('deleted_at', null)
          .maybeSingle();
      if (ownBusiness != null) return BusinessModel.fromJson(ownBusiness);
    }
    throw const PostgrestException(message: 'Business not found or not publicly available.');
  }

  Future<BusinessModel?> getBusinessByHandle(String handle) async {
    final response = await _client.rpc(
      'get_public_business_profile_by_handle',
      params: {'p_handle': handle.trim()},
    );
    return response == null ? null : _publicBusiness(response);
  }

  Future<bool> handleExists(String handle) async {
    final available = await _client.rpc(
      'is_business_handle_available',
      params: {'requested_handle': handle.trim()},
    );
    return available != true;
  }

  Future<List<BusinessModel>> searchBusinesses(String keyword) async {
    final response = await _client.rpc(
      'get_public_business_directory',
      params: {
        'p_query': keyword.trim().isEmpty ? null : keyword.trim(),
        'p_limit': 100,
        'p_offset': 0,
      },
    );
    if (response is! List) {
      throw const FormatException('Business search returned an invalid response.');
    }
    return response.map(_publicBusiness).toList(growable: false);
  }

  Future<String> createBusiness(CreateBusinessRequest request) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('User not authenticated.');

    final now = DateTime.now().millisecondsSinceEpoch;
    final slug = request.businessName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final customHandle = request.handle?.trim().isNotEmpty == true;
    var handle = _normalizeHandle(
      customHandle ? request.handle! : request.businessName,
    );
    if (handle.length < 3) {
      handle = 'business_${now.toString().substring(now.toString().length - 6)}';
    }
    if (handle.length > 30) {
      handle = '${handle.substring(0, 23)}_${now.toString().substring(now.toString().length - 6)}';
    }
    if (!await handleExists(handle)) {
      if (customHandle) {
        throw const PostgrestException(message: 'This business handle is already in use or invalid.');
      }
      final suffix = now.toString().substring(now.toString().length - 6);
      final prefix = handle.length > 23 ? handle.substring(0, 23) : handle;
      handle = '${prefix}_$suffix';
      if (!await handleExists(handle)) {
        throw const PostgrestException(message: 'A unique business handle could not be generated. Please edit the handle and try again.');
      }
    }

    final response = await _client
        .from('businesses')
        .insert({
          'owner_profile_id': user.id,
          'business_code': 'BUS-$now',
          'business_name': request.businessName.trim(),
          'legal_name': request.businessName.trim(),
          'slug': slug,
          'public_handle': handle,
          'share_url': 'https://www.twimzi.com/@$handle',
          'description': request.description.trim(),
          'business_type': request.businessType,
          'email': request.email.trim().isEmpty ? null : request.email.trim(),
          'phone': request.phone.trim(),
          'whatsapp_number': request.whatsapp.trim().isEmpty ? null : request.whatsapp.trim(),
          'website': request.website.trim().isEmpty ? null : request.website.trim(),
        })
        .select('id')
        .single();

    final businessId = response['id'] as String;
    final mediaService = SupabaseMediaService(client: _client);
    final uploadedMediaIds = <String>[];
    try {
      await _client.from('business_branches').insert({
        'business_id': businessId,
        'branch_code': 'MAIN-$now',
        'branch_name': 'Head Office',
        'branch_type': 'Main Branch',
        'phone': request.phone.trim(),
        'whatsapp_number': request.whatsapp.trim().isEmpty ? null : request.whatsapp.trim(),
        'address_line_1': request.address.trim(),
        'city': request.city.trim(),
        'state': request.state.trim(),
        'country': request.country.trim().isEmpty ? 'India' : request.country.trim(),
        'postal_code': request.postalCode.trim().isEmpty ? null : request.postalCode.trim(),
        'latitude': request.latitude,
        'longitude': request.longitude,
        'is_head_office': true,
        'created_by': user.id,
        'updated_by': user.id,
      });

      final categoryName = request.category.trim();
      final category = await _client
          .from('categories')
          .select('id')
          .ilike('category_name', categoryName)
          .eq('is_active', true)
          .isFilter('deleted_at', null)
          .maybeSingle();
      if (category == null) {
        throw PostgrestException(message: 'The selected business category is no longer available. Please choose another category.');
      }
      await _client.from('business_categories').insert({
        'business_id': businessId,
        'category_id': category['id'],
        'is_primary': true,
        'created_by': user.id,
        'updated_by': user.id,
      });

      if (request.logo != null) {
        final upload = await mediaService.upload(
          file: request.logo!,
          folder: 'businesses/$businessId/logo',
          uploadedBy: user.id,
        );
        uploadedMediaIds.add(upload.mediaId);
        await _client.from('businesses').update({
          'logo_media_id': upload.mediaId,
        }).eq('id', businessId).eq('owner_profile_id', user.id);
      }

      if (request.coverImage != null) {
        final upload = await mediaService.upload(
          file: request.coverImage!,
          folder: 'businesses/$businessId/cover',
          uploadedBy: user.id,
        );
        uploadedMediaIds.add(upload.mediaId);
        await _client.from('businesses').update({
          'cover_media_id': upload.mediaId,
        }).eq('id', businessId).eq('owner_profile_id', user.id);
      }

      for (var index = 0; index < request.galleryImages.length; index++) {
        final upload = await mediaService.upload(
          file: request.galleryImages[index],
          folder: 'businesses/$businessId/gallery',
          uploadedBy: user.id,
        );
        uploadedMediaIds.add(upload.mediaId);
        await _client.from('business_media').insert({
          'business_id': businessId,
          'media_id': upload.mediaId,
          'display_order': index,
        });
      }

      // The registration wizard only submits after the user accepts the
      // business terms. Record the exact active document versions.
      final legalNow = DateTime.now().toUtc().toIso8601String();
      final legalDocuments = await _client
          .from('legal_documents')
          .select('id,version')
          .eq('is_active', true)
          .eq('requires_acceptance', true)
          .eq('review_status', 'approved')
          .not('published_at', 'is', null)
          .inFilter('audience', ['all', 'business'])
          .lte('effective_from', legalNow)
          .or('expires_at.is.null,expires_at.gt.$legalNow');
      final acceptanceRows = (legalDocuments as List)
          .cast<Map<String, dynamic>>()
          .map((document) => <String, dynamic>{
                'profile_id': user.id,
                'legal_document_id': document['id'],
                'accepted_version': document['version'],
                'acceptance_source': 'app',
                'metadata': {'business_id': businessId, 'flow': 'business_registration'},
              })
          .toList(growable: false);
      if (acceptanceRows.isNotEmpty) {
        await _client.from('user_policy_acceptance').upsert(
          acceptanceRows,
          onConflict: 'profile_id,legal_document_id,accepted_version',
          ignoreDuplicates: true,
        );
      }
    } catch (error) {
      try {
        await _client.from('business_media').delete().eq('business_id', businessId);
        await _client.from('business_categories').delete().eq('business_id', businessId);
        await _client.from('business_branches').delete().eq('business_id', businessId);
        await _client.from('businesses').update({
          'is_active': false,
          'deleted_at': DateTime.now().toIso8601String(),
        }).eq('id', businessId).eq('owner_profile_id', user.id);
      } catch (_) {
        // Keep the original creation error; cleanup is best-effort.
      }
      for (final mediaId in uploadedMediaIds) {
        try {
          await mediaService.delete(mediaId: mediaId);
        } catch (_) {
          // Orphan cleanup can be retried by the media maintenance workflow.
        }
      }
      rethrow;
    }

    return businessId;
  }

  Future<void> updateBusiness(BusinessModel business) async {
    await _client
        .from('businesses')
        .update(business.toJson())
        .eq('id', business.id)
        .eq('owner_profile_id', _client.auth.currentUser!.id);
  }

  Future<void> updateHandle({
    required String businessId,
    required String handle,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('Sign in to update your business handle.');
    final normalized = _normalizeHandle(handle);
    if (normalized.isEmpty) {
      throw const PostgrestException(message: 'Enter a valid business handle.');
    }
    final current = await _client.from('businesses')
        .select('public_handle')
        .eq('id', businessId)
        .eq('owner_profile_id', user.id)
        .maybeSingle();
    if (current == null) {
      throw const PostgrestException(message: 'Business not found or access denied.');
    }
    final currentHandle = current['public_handle']?.toString().toLowerCase();
    if (currentHandle == normalized) return;
    if (await handleExists(normalized)) {
      throw const PostgrestException(message: 'This business handle is already in use.');
    }
    await _client
        .from('businesses')
        .update({
          'public_handle': normalized,
          'share_url': 'https://www.twimzi.com/@$normalized',
        })
        .eq('id', businessId)
        .eq('owner_profile_id', user.id);
  }

  Future<void> deleteBusiness(String id) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('Sign in to manage businesses.');
    await _client
        .from('businesses')
        .update({'is_active': false, 'deleted_at': DateTime.now().toIso8601String()})
        .eq('id', id)
        .eq('owner_profile_id', user.id);
  }

  Future<bool> businessExists(String id) async {
    final response = await _client.rpc(
      'get_public_business_profile',
      params: {'p_business_id': id},
    );
    return response != null;
  }

  Future<int> totalBusinesses() async => (await getBusinesses()).length;

  Stream<List<BusinessModel>> watchBusinesses() => Stream.fromFuture(getBusinesses());

  Stream<List<BusinessModel>> watchMyBusinesses() {
    final user = _client.auth.currentUser;
    if (user == null) return Stream.value(const []);
    return _client
        .from('businesses')
        .stream(primaryKey: const ['id'])
        .eq('owner_profile_id', user.id)
        .order('business_name')
        .map((rows) => rows
            .where((row) => row['deleted_at'] == null)
            .map(BusinessModel.fromJson)
            .toList(growable: false));
  }
}
), '');

  BusinessModel _publicBusiness(dynamic row) {
    if (row is! Map) {
      throw const FormatException('Business response was not an object.');
    }
    return BusinessModel.fromJson(Map<String, dynamic>.from(row));
  }

  Future<List<BusinessModel>> getBusinesses() async {
    final response = await _client.rpc(
      'get_public_business_directory',
      params: {'p_query': null, 'p_limit': 100, 'p_offset': 0},
    );
    if (response is! List) {
      throw const FormatException('Business directory returned an invalid response.');
    }
    return response.map(_publicBusiness).toList(growable: false);
  }

  Future<List<BusinessModel>> getMyBusinesses() async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];

    final response = await _client
        .from('businesses')
        .select()
        .eq('owner_profile_id', user.id)
        .isFilter('deleted_at', null)
        .order('business_name');

    return (response as List)
        .map((row) => BusinessModel.fromJson(row as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<BusinessModel> getBusiness(String id) async {
    final response = await _client.rpc(
      'get_public_business_profile',
      params: {'p_business_id': id},
    );
    if (response != null) return _publicBusiness(response);

    // Owners may preview their own draft or pending business; public users
    // remain restricted to the approved public RPC above.
    final user = _client.auth.currentUser;
    if (user != null) {
      final ownBusiness = await _client.from('businesses')
          .select()
          .eq('id', id)
          .eq('owner_profile_id', user.id)
          .isFilter('deleted_at', null)
          .maybeSingle();
      if (ownBusiness != null) return BusinessModel.fromJson(ownBusiness);
    }
    throw const PostgrestException(message: 'Business not found or not publicly available.');
  }

  Future<BusinessModel?> getBusinessByHandle(String handle) async {
    final response = await _client.rpc(
      'get_public_business_profile_by_handle',
      params: {'p_handle': handle.trim()},
    );
    return response == null ? null : _publicBusiness(response);
  }

  Future<bool> handleExists(String handle) async {
    final available = await _client.rpc(
      'is_business_handle_available',
      params: {'requested_handle': handle.trim()},
    );
    return available != true;
  }

  Future<List<BusinessModel>> searchBusinesses(String keyword) async {
    final response = await _client.rpc(
      'get_public_business_directory',
      params: {
        'p_query': keyword.trim().isEmpty ? null : keyword.trim(),
        'p_limit': 100,
        'p_offset': 0,
      },
    );
    if (response is! List) {
      throw const FormatException('Business search returned an invalid response.');
    }
    return response.map(_publicBusiness).toList(growable: false);
  }

  Future<String> createBusiness(CreateBusinessRequest request) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('User not authenticated.');

    final now = DateTime.now().millisecondsSinceEpoch;
    final slug = request.businessName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final handle = (request.handle?.trim().isNotEmpty == true
            ? request.handle!.trim()
            : slug)
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9-]+'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');

    if (handle.isEmpty || !await (handleExists(handle))) {
      throw const PostgrestException(message: 'This business handle is already in use or invalid.');
    }

    final response = await _client
        .from('businesses')
        .insert({
          'owner_profile_id': user.id,
          'business_code': 'BUS-$now',
          'business_name': request.businessName.trim(),
          'legal_name': request.businessName.trim(),
          'slug': slug,
          'public_handle': handle,
          'share_url': 'https://www.twimzi.com/@$handle',
          'description': request.description.trim(),
          'business_type': request.businessType,
          'email': request.email.trim().isEmpty ? null : request.email.trim(),
          'phone': request.phone.trim(),
          'whatsapp_number': request.whatsapp.trim().isEmpty ? null : request.whatsapp.trim(),
          'website': request.website.trim().isEmpty ? null : request.website.trim(),
        })
        .select('id')
        .single();

    final businessId = response['id'] as String;
    final mediaService = SupabaseMediaService(client: _client);
    final uploadedMediaIds = <String>[];
    try {
      await _client.from('business_branches').insert({
        'business_id': businessId,
        'branch_code': 'MAIN-$now',
        'branch_name': 'Head Office',
        'branch_type': 'Main Branch',
        'phone': request.phone.trim(),
        'whatsapp_number': request.whatsapp.trim().isEmpty ? null : request.whatsapp.trim(),
        'address_line_1': request.address.trim(),
        'city': request.city.trim(),
        'state': request.state.trim(),
        'country': request.country.trim().isEmpty ? 'India' : request.country.trim(),
        'postal_code': request.postalCode.trim().isEmpty ? null : request.postalCode.trim(),
        'latitude': request.latitude,
        'longitude': request.longitude,
        'is_head_office': true,
        'created_by': user.id,
        'updated_by': user.id,
      });

      final categoryName = request.category.trim();
      final category = await _client
          .from('categories')
          .select('id')
          .ilike('category_name', categoryName)
          .eq('is_active', true)
          .isFilter('deleted_at', null)
          .maybeSingle();
      if (category == null) {
        throw PostgrestException(message: 'The selected business category is no longer available. Please choose another category.');
      }
      await _client.from('business_categories').insert({
        'business_id': businessId,
        'category_id': category['id'],
        'is_primary': true,
        'created_by': user.id,
        'updated_by': user.id,
      });

      if (request.logo != null) {
        final upload = await mediaService.upload(
          file: request.logo!,
          folder: 'businesses/$businessId/logo',
          uploadedBy: user.id,
        );
        uploadedMediaIds.add(upload.mediaId);
        await _client.from('businesses').update({
          'logo_media_id': upload.mediaId,
        }).eq('id', businessId).eq('owner_profile_id', user.id);
      }

      if (request.coverImage != null) {
        final upload = await mediaService.upload(
          file: request.coverImage!,
          folder: 'businesses/$businessId/cover',
          uploadedBy: user.id,
        );
        uploadedMediaIds.add(upload.mediaId);
        await _client.from('businesses').update({
          'cover_media_id': upload.mediaId,
        }).eq('id', businessId).eq('owner_profile_id', user.id);
      }

      for (var index = 0; index < request.galleryImages.length; index++) {
        final upload = await mediaService.upload(
          file: request.galleryImages[index],
          folder: 'businesses/$businessId/gallery',
          uploadedBy: user.id,
        );
        uploadedMediaIds.add(upload.mediaId);
        await _client.from('business_media').insert({
          'business_id': businessId,
          'media_id': upload.mediaId,
          'display_order': index,
        });
      }

      // The registration wizard only submits after the user accepts the
      // business terms. Record the exact active document versions.
      final legalNow = DateTime.now().toUtc().toIso8601String();
      final legalDocuments = await _client
          .from('legal_documents')
          .select('id,version')
          .eq('is_active', true)
          .eq('requires_acceptance', true)
          .eq('review_status', 'approved')
          .not('published_at', 'is', null)
          .inFilter('audience', ['all', 'business'])
          .lte('effective_from', legalNow)
          .or('expires_at.is.null,expires_at.gt.$legalNow');
      final acceptanceRows = (legalDocuments as List)
          .cast<Map<String, dynamic>>()
          .map((document) => <String, dynamic>{
                'profile_id': user.id,
                'legal_document_id': document['id'],
                'accepted_version': document['version'],
                'acceptance_source': 'app',
                'metadata': {'business_id': businessId, 'flow': 'business_registration'},
              })
          .toList(growable: false);
      if (acceptanceRows.isNotEmpty) {
        await _client.from('user_policy_acceptance').upsert(
          acceptanceRows,
          onConflict: 'profile_id,legal_document_id,accepted_version',
          ignoreDuplicates: true,
        );
      }
    } catch (error) {
      try {
        await _client.from('business_media').delete().eq('business_id', businessId);
        await _client.from('business_branches').delete().eq('business_id', businessId);
        await _client.from('businesses').update({
          'is_active': false,
          'deleted_at': DateTime.now().toIso8601String(),
        }).eq('id', businessId).eq('owner_profile_id', user.id);
      } catch (_) {
        // Keep the original creation error; cleanup is best-effort.
      }
      for (final mediaId in uploadedMediaIds) {
        try {
          await mediaService.delete(mediaId: mediaId);
        } catch (_) {
          // Orphan cleanup can be retried by the media maintenance workflow.
        }
      }
      rethrow;
    }

    return businessId;
  }

  Future<void> updateBusiness(BusinessModel business) async {
    await _client
        .from('businesses')
        .update(business.toJson())
        .eq('id', business.id)
        .eq('owner_profile_id', _client.auth.currentUser!.id);
  }

  Future<void> updateHandle({
    required String businessId,
    required String handle,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('Sign in to update your business handle.');
    final normalized = handle.trim().toLowerCase();
    if (normalized.isEmpty) {
      throw const PostgrestException(message: 'Enter a valid business handle.');
    }
    final current = await _client.from('businesses')
        .select('public_handle')
        .eq('id', businessId)
        .eq('owner_profile_id', user.id)
        .maybeSingle();
    if (current == null) {
      throw const PostgrestException(message: 'Business not found or access denied.');
    }
    final currentHandle = current['public_handle']?.toString().toLowerCase();
    if (currentHandle == normalized) return;
    if (await handleExists(normalized)) {
      throw const PostgrestException(message: 'This business handle is already in use.');
    }
    await _client
        .from('businesses')
        .update({
          'public_handle': normalized,
          'share_url': 'https://www.twimzi.com/@$normalized',
        })
        .eq('id', businessId)
        .eq('owner_profile_id', user.id);
  }

  Future<void> deleteBusiness(String id) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('Sign in to manage businesses.');
    await _client
        .from('businesses')
        .update({'is_active': false, 'deleted_at': DateTime.now().toIso8601String()})
        .eq('id', id)
        .eq('owner_profile_id', user.id);
  }

  Future<bool> businessExists(String id) async {
    final response = await _client.rpc(
      'get_public_business_profile',
      params: {'p_business_id': id},
    );
    return response != null;
  }

  Future<int> totalBusinesses() async => (await getBusinesses()).length;

  Stream<List<BusinessModel>> watchBusinesses() => Stream.fromFuture(getBusinesses());

  Stream<List<BusinessModel>> watchMyBusinesses() {
    final user = _client.auth.currentUser;
    if (user == null) return Stream.value(const []);
    return _client
        .from('businesses')
        .stream(primaryKey: const ['id'])
        .eq('owner_profile_id', user.id)
        .order('business_name')
        .map((rows) => rows
            .where((row) => row['deleted_at'] == null)
            .map(BusinessModel.fromJson)
            .toList(growable: false));
  }
}
