/// Legal document registry. Missing documents are never replaced with
/// fabricated policy text or invented addresses/contact details.
class LegalDocument {
  const LegalDocument({
    required this.id,
    required this.titleKey,
    required this.status,
    this.url,
    this.notes,
  });
  final String id;
  final String titleKey;
  final LegalDocumentStatus status;
  final Uri? url;
  final String? notes;
}

enum LegalDocumentStatus { available, requiresOwnerAndCounselReview }

class LegalDocuments {
  LegalDocuments._();
  static const documents = <LegalDocument>[
    LegalDocument(
      id: 'privacy',
      titleKey: 'privacy_policy',
      status: LegalDocumentStatus.requiresOwnerAndCounselReview,
      notes: 'No canonical privacy-policy URL or approved policy text was found in the app repository.',
    ),
    LegalDocument(
      id: 'terms',
      titleKey: 'terms_conditions',
      status: LegalDocumentStatus.requiresOwnerAndCounselReview,
      notes: 'No canonical terms URL or approved terms text was found in the app repository.',
    ),
    LegalDocument(
      id: 'refund',
      titleKey: 'refund_policy',
      status: LegalDocumentStatus.requiresOwnerAndCounselReview,
      notes: 'No approved refund policy was found in the app repository.',
    ),
    LegalDocument(
      id: 'community',
      titleKey: 'community_guidelines',
      status: LegalDocumentStatus.requiresOwnerAndCounselReview,
      notes: 'No approved community-guidelines document was found in the app repository.',
    ),
    LegalDocument(
      id: 'grievance',
      titleKey: 'grievance_redressal',
      status: LegalDocumentStatus.requiresOwnerAndCounselReview,
      notes: 'No approved grievance officer details or grievance policy were found in the app repository.',
    ),
  ];
  static bool get allRequiredDocumentsAvailable => documents.every(
    (document) => document.status == LegalDocumentStatus.available && document.url != null,
  );
}
