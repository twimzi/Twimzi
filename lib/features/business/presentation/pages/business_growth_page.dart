import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';

class BusinessGrowthPage extends StatefulWidget {
  const BusinessGrowthPage({super.key, required this.businessId, required this.businessName});
  final String businessId;
  final String businessName;

  @override
  State<BusinessGrowthPage> createState() => _BusinessGrowthPageState();
}

class _BusinessGrowthPageState extends State<BusinessGrowthPage> {
  final _client = Supabase.instance.client;
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _business = {};
  int _products = 0;
  int _services = 0;
  int _posts = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw const AuthException('Sign in to view your growth centre.');
      final business = await _client.from('businesses')
          .select('id,business_name,slug,business_type,description,phone,whatsapp_number,website,established_year,profile_completion,verification_status,business_status')
          .eq('id', widget.businessId)
          .eq('owner_profile_id', user.id)
          .isFilter('deleted_at', null)
          .single();
      final counts = await Future.wait<List<dynamic>>([
        _client.from('products').select('id').eq('business_id', widget.businessId).eq('is_active', true).isFilter('deleted_at', null),
        _client.from('services').select('id').eq('business_id', widget.businessId).eq('is_active', true).isFilter('deleted_at', null),
        _client.from('business_posts').select('id').eq('business_id', widget.businessId).eq('is_active', true).isFilter('deleted_at', null),
      ]);
      _business = business;
      _products = counts[0].length;
      _services = counts[1].length;
      _posts = counts[2].length;
    } catch (error) {
      _error = error.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<_GrowthItem> get _checklist => [
    _GrowthItem('Business name', 15, (_business['business_name'] ?? '').toString().trim().isNotEmpty, 'Use your official business name.'),
    _GrowthItem('Business type', 10, (_business['business_type'] ?? '').toString().trim().isNotEmpty, 'Select the most accurate business type.'),
    _GrowthItem('Business description', 20, (_business['description'] ?? '').toString().trim().length >= 40, 'Write at least 40 characters explaining what you offer.'),
    _GrowthItem('Phone or WhatsApp', 15, (_business['phone'] ?? '').toString().trim().isNotEmpty || (_business['whatsapp_number'] ?? '').toString().trim().isNotEmpty, 'Give customers a way to contact you.'),
    _GrowthItem('Website', 10, (_business['website'] ?? '').toString().trim().isNotEmpty, 'Add your business website if available.'),
    _GrowthItem('Established year', 5, _business['established_year'] != null, 'Add the year your business started.'),
    _GrowthItem('Products or services', 15, _products > 0 || _services > 0, 'Publish at least one product or service.'),
    _GrowthItem('Community updates', 10, _posts > 0, 'Share a useful update with your community.'),
  ];

  int get _score => _checklist.where((item) => item.complete).fold(0, (sum, item) => sum + item.points);

  String get _profileUrl {
    final slug = _business['slug']?.toString();
    return 'https://www.twimzi.com/businesses/${(slug == null || slug.isEmpty) ? widget.businessId : slug}';
  }

  Future<void> _copyProfileLink() async {
    await Clipboard.setData(ClipboardData(text: _profileUrl));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Business profile link copied.')),
    );
  }

  Future<void> _openProfile() async {
    final uri = Uri.tryParse(_profileUrl);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TwimziColors.background,
    appBar: AppBar(title: const Text('Growth centre'), actions: [
      IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
    ]),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? Center(child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_error!, textAlign: TextAlign.center),
                  TextButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Retry')),
                ]),
              ))
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(widget.businessName, style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 6),
                          Text('Your business profile health', style: Theme.of(context).textTheme.bodyMedium),
                          const SizedBox(height: 16),
                          Row(children: [
                            SizedBox(
                              width: 82,
                              height: 82,
                              child: Stack(alignment: Alignment.center, children: [
                                SizedBox.expand(child: CircularProgressIndicator(
                                  value: _score / 100,
                                  strokeWidth: 8,
                                  backgroundColor: TwimziColors.primary.withValues(alpha: .12),
                                )),
                                Text('$_score%', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                              ]),
                            ),
                            const SizedBox(width: 16),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(_score >= 85 ? 'Excellent foundation' : _score >= 65 ? 'Good progress' : _score >= 40 ? 'Room to improve' : 'Let’s build your profile',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text('${_checklist.where((item) => item.complete).length} of ${_checklist.length} growth actions completed.',
                                style: Theme.of(context).textTheme.bodySmall),
                            ])),
                          ]),
                          const SizedBox(height: 16),
                          Wrap(spacing: 8, runSpacing: 8, children: [
                            FilledButton.icon(onPressed: _copyProfileLink, icon: const Icon(Icons.copy_rounded), label: const Text('Copy profile link')),
                            OutlinedButton.icon(onPressed: _openProfile, icon: const Icon(Icons.open_in_new_rounded), label: const Text('View website profile')),
                          ]),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: _MetricCard(label: 'Products', value: _products.toString(), icon: Icons.inventory_2_outlined)),
                      const SizedBox(width: 8),
                      Expanded(child: _MetricCard(label: 'Services', value: _services.toString(), icon: Icons.handyman_outlined)),
                      const SizedBox(width: 8),
                      Expanded(child: _MetricCard(label: 'Posts', value: _posts.toString(), icon: Icons.article_outlined)),
                    ]),
                    const SizedBox(height: 20),
                    Text('Profile growth checklist', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    ..._checklist.map((item) => Card(
                      child: ListTile(
                        leading: Icon(item.complete ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                          color: item.complete ? Colors.green : TwimziColors.primary),
                        title: Text(item.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(item.complete ? 'Completed' : item.tip),
                        trailing: Text('+ ${item.points}%', style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    )),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text('Keep your profile complete, publish useful updates and maintain accurate business details to help customers discover and trust your business.',
                          style: Theme.of(context).textTheme.bodyMedium),
                      ),
                    ),
                  ],
                ),
              ),
  );
}

class _GrowthItem {
  const _GrowthItem(this.label, this.points, this.complete, this.tip);
  final String label;
  final int points;
  final bool complete;
  final String tip;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Column(children: [
        Icon(icon, color: TwimziColors.primary),
        const SizedBox(height: 6),
        Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ]),
    ),
  );
}
