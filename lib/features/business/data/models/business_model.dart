class BusinessModel {
  final String id;
  final String ownerProfileId;

  final String businessCode;
  final String businessName;
  final String? legalName;
  final String? slug;
  final String? handle;
  final String? shareUrl;
  final String? description;

  final String businessType;

  final String? email;
  final String? phone;
  final String? whatsappNumber;
  final String? website;

  final String? logoMediaId;
  final String? coverMediaId;

  final int? establishedYear;

  final String? gstNumber;
  final String? panNumber;

  final String verificationStatus;
  final String businessStatus;

  final double averageRating;
  final int totalReviews;
  final int totalFollowers;
  final int totalViews;

  final bool isActive;

  final String? businessTypeId;
  final String? languageId;
  final String? currencyId;

  final DateTime createdAt;
  final DateTime updatedAt;

  final String? createdBy;
  final String? updatedBy;

  final DateTime? deletedAt;

  const BusinessModel({
    required this.id,
    required this.ownerProfileId,
    required this.businessCode,
    required this.businessName,
    this.legalName,
    this.slug,
    this.handle,
    this.shareUrl,
    this.description,
    required this.businessType,
    this.email,
    this.phone,
    this.whatsappNumber,
    this.website,
    this.logoMediaId,
    this.coverMediaId,
    this.establishedYear,
    this.gstNumber,
    this.panNumber,
    required this.verificationStatus,
    required this.businessStatus,
    required this.averageRating,
    required this.totalReviews,
    required this.totalFollowers,
    required this.totalViews,
    required this.isActive,
    this.businessTypeId,
    this.languageId,
    this.currencyId,
    required this.createdAt,
    required this.updatedAt,
    this.createdBy,
    this.updatedBy,
    this.deletedAt,
  });

  factory BusinessModel.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now().toUtc();
    return BusinessModel(
      id: json['id'].toString(),
      ownerProfileId: json['owner_profile_id']?.toString() ?? '',
      businessCode: json['business_code']?.toString() ?? '',
      businessName: json['business_name']?.toString() ?? 'Business',
      legalName: json['legal_name']?.toString(),
      slug: json['slug']?.toString(),
      handle: (json['public_handle'] ?? json['handle'])?.toString(),
      shareUrl: json['share_url']?.toString(),
      description: json['description']?.toString(),
      businessType: json['business_type']?.toString() ?? 'Business',
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      whatsappNumber: json['whatsapp_number']?.toString(),
      website: json['website']?.toString(),
      logoMediaId: json['logo_media_id']?.toString(),
      coverMediaId: json['cover_media_id']?.toString(),
      establishedYear: (json['established_year'] as num?)?.toInt(),
      gstNumber: json['gst_number']?.toString(),
      panNumber: json['pan_number']?.toString(),
      verificationStatus: json['verification_status']?.toString() ?? 'pending',
      businessStatus: json['business_status']?.toString() ?? 'approved',
      averageRating: (json['average_rating'] as num?)?.toDouble() ?? 0,
      totalReviews: (json['total_reviews'] as num?)?.toInt() ?? 0,
      totalFollowers: (json['total_followers'] as num?)?.toInt() ?? 0,
      totalViews: (json['total_views'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] as bool? ?? true,
      businessTypeId: json['business_type_id']?.toString(),
      languageId: json['language_id']?.toString(),
      currencyId: json['currency_id']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? now,
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '') ?? now,
      createdBy: json['created_by']?.toString(),
      updatedBy: json['updated_by']?.toString(),
      deletedAt: json['deleted_at'] == null
          ? null
          : DateTime.tryParse(json['deleted_at'].toString()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'owner_profile_id': ownerProfileId,
      'business_code': businessCode,
      'business_name': businessName,
      'legal_name': legalName,
      'slug': slug,
      'public_handle': handle,
      'share_url': shareUrl,
      'description': description,
      'business_type': businessType,
      'email': email,
      'phone': phone,
      'whatsapp_number': whatsappNumber,
      'website': website,
      'logo_media_id': logoMediaId,
      'cover_media_id': coverMediaId,
      'established_year': establishedYear,
      'gst_number': gstNumber,
      'pan_number': panNumber,
      'verification_status': verificationStatus,
      'business_status': businessStatus,
      'average_rating': averageRating,
      'total_reviews': totalReviews,
      'total_followers': totalFollowers,
      'total_views': totalViews,
      'is_active': isActive,
      'business_type_id': businessTypeId,
      'language_id': languageId,
      'currency_id': currencyId,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'created_by': createdBy,
      'updated_by': updatedBy,
      'deleted_at': deletedAt?.toIso8601String(),
    };
  }
}