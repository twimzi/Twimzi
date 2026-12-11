import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';

class BusinessSupportPage extends StatefulWidget {
  const BusinessSupportPage({super.key, required this.businessId, required this.businessName});
  final String businessId;
  final String businessName;

  @override
  State<BusinessSupportPage> createState() => _BusinessSupportPageState();
}

class _BusinessSupportPageState extends State<BusinessSupportPage> {
  final _client = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _description = TextEditingController();
  String _category = 'business_support';
  String _priority = 'medium';
  bool _loading = true;
  bool _submitting = false;
  String? _error;
  List<Map<String, dynamic>> _tickets = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _subject.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw const AuthException('Sign in to contact business support.');
      final rows = await _client.from('support_tickets')
          .select('id,ticket_number,subject,description,category,priority,status,created_at,resolution')
          .eq('business_id', widget.businessId)
          .order('created_at', ascending: false)
          .limit(50);
      _tickets = (rows as List).cast<Map<String, dynamic>>();
    } catch (error) {
      _error = error.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    final user = _client.auth.currentUser;
    if (user == null) {
      setState(() => _error = 'Sign in to contact business support.');
      return;
    }
    setState(() { _submitting = true; _error = null; });
    try {
      final result = await _client.rpc('create_support_ticket', params: {
        'p_profile_id': user.id,
        'p_subject': _subject.text.trim(),
        'p_description': _description.text.trim(),
        'p_category': _category,
        'p_business_id': widget.businessId,
        'p_priority': _priority,
        'p_metadata': {
          'source': 'android_business_studio',
          'business_name': widget.businessName,
        },
      });
      if (result == null) throw Exception('The support request was not created.');
      final ticket = await _client.from('support_tickets')
          .select('ticket_number')
          .eq('id', result.toString())
          .maybeSingle();
      _subject.clear();
      _description.clear();
      await _load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Support request submitted. Reference: ${ticket?['ticket_number'] ?? result}')),
      );
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'resolved':
      case 'closed': return Colors.green;
      case 'open': return Colors.red;
      default: return Colors.orange;
    }
  }

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return '';
    return date.toLocal().toString().substring(0, 16);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TwimziColors.background,
    appBar: AppBar(title: const Text('Business support'), actions: [
      IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
    ]),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Text('How can we help?', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text('Send a support request for ${widget.businessName}. Track its status below.',
                  style: Theme.of(context).textTheme.bodyMedium),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Card(color: Theme.of(context).colorScheme.errorContainer,
                    child: Padding(padding: const EdgeInsets.all(12), child: Text(_error!))),
                ],
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _formKey,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('New support request', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _category,
                          decoration: const InputDecoration(labelText: 'Category'),
                          items: const [
                            DropdownMenuItem(value: 'business_support', child: Text('Business support')),
                            DropdownMenuItem(value: 'general', child: Text('General')),
                            DropdownMenuItem(value: 'feedback', child: Text('Feedback')),
                            DropdownMenuItem(value: 'grievance', child: Text('Grievance')),
                          ],
                          onChanged: (value) => setState(() => _category = value ?? 'business_support'),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: _priority,
                          decoration: const InputDecoration(labelText: 'Priority'),
                          items: const [
                            DropdownMenuItem(value: 'low', child: Text('Low')),
                            DropdownMenuItem(value: 'medium', child: Text('Medium')),
                            DropdownMenuItem(value: 'high', child: Text('High')),
                            DropdownMenuItem(value: 'critical', child: Text('Critical')),
                          ],
                          onChanged: (value) => setState(() => _priority = value ?? 'medium'),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _subject,
                          maxLength: 200,
                          decoration: const InputDecoration(labelText: 'Subject'),
                          validator: (value) => value == null || value.trim().isEmpty
                              ? 'Enter a subject.' : value.trim().length > 200 ? 'Maximum 200 characters.' : null,
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _description,
                          minLines: 4,
                          maxLines: 8,
                          maxLength: 10000,
                          decoration: const InputDecoration(
                            labelText: 'Describe the issue',
                            alignLabelWithHint: true,
                          ),
                          validator: (value) => value == null || value.trim().isEmpty
                              ? 'Describe your issue.' : value.trim().length > 10000 ? 'Maximum 10,000 characters.' : null,
                        ),
                        const SizedBox(height: 10),
                        SizedBox(width: double.infinity, child: FilledButton.icon(
                          onPressed: _submitting ? null : _submit,
                          icon: _submitting
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.send_outlined),
                          label: Text(_submitting ? 'Submitting...' : 'Submit request'),
                        )),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text('Your support requests', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                if (_tickets.isEmpty)
                  const Card(child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text('No support requests yet. Your submitted requests will appear here.'),
                  ))
                else
                  ..._tickets.map((ticket) => Card(
                    child: ExpansionTile(
                      title: Text(ticket['subject']?.toString() ?? 'Support request'),
                      subtitle: Text('${ticket['ticket_number']} • ${_formatDate(ticket['created_at'])}'),
                      trailing: Text((ticket['status']?.toString() ?? 'open').replaceAll('_', ' ').toUpperCase(),
                        style: TextStyle(color: _statusColor(ticket['status']?.toString() ?? 'open'),
                          fontSize: 10, fontWeight: FontWeight.w800)),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        Align(alignment: Alignment.centerLeft, child: Text(ticket['description']?.toString() ?? '')),
                        if ((ticket['resolution'] ?? '').toString().isNotEmpty) ...[
                          const Divider(),
                          Align(alignment: Alignment.centerLeft,
                            child: Text('Support response: ${ticket['resolution']}')),
                        ],
                      ],
                    ),
                  )),
                const SizedBox(height: 24),
              ],
            ),
          ),
  );
}
