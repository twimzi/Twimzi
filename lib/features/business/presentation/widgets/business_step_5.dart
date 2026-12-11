import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';

import '../providers/business_registration_provider.dart';

class BusinessStep5 extends ConsumerStatefulWidget {
  const BusinessStep5({super.key});

  @override
  ConsumerState<BusinessStep5> createState() => _BusinessStep5State();
}

class _BusinessStep5State extends ConsumerState<BusinessStep5> {
  bool _acceptTerms = false;
  final Set<String> _viewedDocumentIds = <String>{};
  late Future<List<Map<String, dynamic>>> _legalDocuments;

  @override
  void initState() {
    super.initState();
    _legalDocuments = _loadLegalDocuments();
  }

  Future<List<Map<String, dynamic>>> _loadLegalDocuments() async {
    final now = DateTime.now().toUtc().toIso8601String();
    final rows = await Supabase.instance.client
        .from('legal_documents')
        .select('id,title,document_type,version,summary,content')
        .eq('is_active', true)
        .eq('requires_acceptance', true)
        .eq('review_status', 'approved')
        .not('published_at', 'is', null)
        .inFilter('audience', ['all', 'business'])
        .lte('effective_from', now)
        .or('expires_at.is.null,expires_at.gt.$now')
        .order('display_order');
    return (rows as List).cast<Map<String, dynamic>>();
  }

  Future<void> _showLegalDocument(Map<String, dynamic> document) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(document['title']?.toString() ?? 'Legal document'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              (document['content'] ?? document['summary'] ?? '').toString(),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
    if (mounted) {
      setState(() => _viewedDocumentIds.add(document['id'].toString()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final registration = ref.watch(businessRegistrationProvider);

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _legalDocuments,
      builder: (context, documentsSnapshot) {
        final documents = documentsSnapshot.data ?? const <Map<String, dynamic>>[];
        final documentsReady = documentsSnapshot.hasData && documents.isNotEmpty;
        final documentsReviewed = documentsReady && documents.every((document) => _viewedDocumentIds.contains(document['id'].toString()));

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Review & Submit', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 10),
            Text('Please review your business information and the required policies before submitting.',
              style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.store),
                      title: const Text('Business information'),
                      subtitle: Text(
                        '${registration.businessName}\n'
                        '${registration.businessType} • ${registration.category}\n'
                        '${registration.tagline}',
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.location_on),
                      title: const Text('Location'),
                      subtitle: Text(
                        '${registration.address}\n'
                        '${registration.city}, ${registration.state}\n'
                        '${registration.country} ${registration.postalCode}\n'
                        'GPS: ${registration.latitude?.toStringAsFixed(6) ?? 'Missing'}, ${registration.longitude?.toStringAsFixed(6) ?? 'Missing'}',
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.phone),
                      title: const Text('Contact'),
                      subtitle: Text(
                        'Phone: ${registration.phone}\n'
                        'WhatsApp: ${registration.whatsapp}\n'
                        'Email: ${registration.email}\n'
                        'Website: ${registration.website}',
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.image),
                      title: const Text('Branding'),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(registration.logo != null ? '✓ Logo selected' : '✗ Logo not selected'),
                          Text(registration.coverImage != null ? '✓ Cover selected' : '✗ Cover not selected'),
                          Text('${registration.galleryImages.length} gallery images'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('Required policies', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text('Open and review each policy. The current version of every required document will be recorded with your business registration.',
              style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 10),
            if (documentsReady)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('Reviewed ${_viewedDocumentIds.length} of ${documents.length} required policies.',
                  style: Theme.of(context).textTheme.bodySmall),
              ),
            if (documentsSnapshot.connectionState == ConnectionState.waiting)
              const Center(child: Padding(
                padding: EdgeInsets.all(18),
                child: CircularProgressIndicator(),
              ))
            else if (documentsSnapshot.hasError)
              Card(child: ListTile(
                leading: const Icon(Icons.cloud_off_outlined),
                title: const Text('Required policies could not be loaded.'),
                subtitle: const Text('You cannot submit until the current policies are available.'),
                trailing: IconButton(
                  onPressed: () => setState(() => _legalDocuments = _loadLegalDocuments()),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ))
            else if (documents.isEmpty)
              const Card(child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No current required business policies were returned. Please try again later.'),
              ))
            else
              Card(
                child: Column(
                  children: documents.map((document) => ListTile(
                    leading: const Icon(Icons.policy_outlined),
                    title: Text(document['title']?.toString() ?? 'Policy'),
                    subtitle: Text('Version ${document['version']}'),
                    trailing: const Icon(Icons.open_in_new_rounded),
                    onTap: () => _showLegalDocument(document),
                  )).toList(),
                ),
              ),
            const SizedBox(height: 12),
            CheckboxListTile(
              value: _acceptTerms,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('I confirm that my business information is accurate and I have read and accept all required policies listed above.'),
              onChanged: documentsReviewed
                  ? (value) => setState(() => _acceptTerms = value ?? false)
                  : null,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: registration.isSubmitting
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.check_circle),
              label: Text(registration.isSubmitting ? 'Creating business...' : 'Submit business'),
              onPressed: !_acceptTerms || !documentsReviewed || registration.isSubmitting
                  ? null
                  : () async {
                      try {
                        final businessId = await ref
                            .read(businessRegistrationProvider.notifier)
                            .submitBusiness();

                        if (!context.mounted) return;
                        if (businessId == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please complete all required information.')),
                          );
                          return;
                        }

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Business created successfully.')),
                        );
                        ref.read(businessRegistrationProvider.notifier).reset();
                        Navigator.pop(context);
                      } catch (error) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(error.toString())),
                        );
                      }
                    },
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline, color: TwimziColors.primary),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text('Your business will be created as a draft for website review. You can then complete your catalogue, services, locations and profile details in Business Studio.'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
