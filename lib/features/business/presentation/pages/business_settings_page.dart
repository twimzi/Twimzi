import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';

class BusinessSettingsPage extends StatefulWidget {
  const BusinessSettingsPage({
    super.key,
    required this.businessId,
  });

  final String businessId;

  @override
  State<BusinessSettingsPage> createState() => _BusinessSettingsPageState();
}

class _BusinessSettingsPageState extends State<BusinessSettingsPage> {
  final _client = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _type = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _website = TextEditingController();
  final _gst = TextEditingController();
  final _pan = TextEditingController();
  final _year = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String? _success;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _type.dispose();
    _email.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    _website.dispose();
    _gst.dispose();
    _pan.dispose();
    _year.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw Exception('Please sign in again.');
      final row = await _client.from('businesses')
          .select('business_name,description,business_type,email,phone,whatsapp_number,website,gst_number,pan_number,established_year')
          .eq('id', widget.businessId)
          .eq('owner_profile_id', user.id)
          .isFilter('deleted_at', null)
          .maybeSingle();
      if (row == null) throw Exception('Business not found or access denied.');
      _name.text = row['business_name']?.toString() ?? '';
      _description.text = row['description']?.toString() ?? '';
      _type.text = row['business_type']?.toString() ?? '';
      _email.text = row['email']?.toString() ?? '';
      _phone.text = row['phone']?.toString() ?? '';
      _whatsapp.text = row['whatsapp_number']?.toString() ?? '';
      _website.text = row['website']?.toString() ?? '';
      _gst.text = row['gst_number']?.toString() ?? '';
      _pan.text = row['pan_number']?.toString() ?? '';
      _year.text = row['established_year']?.toString() ?? '';
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final user = _client.auth.currentUser;
    if (user == null) {
      setState(() => _error = 'Your session has expired. Please sign in again.');
      return;
    }
    setState(() { _saving = true; _error = null; _success = null; });
    try {
      final year = int.tryParse(_year.text.trim());
      if (_year.text.trim().isNotEmpty &&
          (year == null || year < 1800 || year > DateTime.now().year)) {
        throw Exception('Enter a valid established year.');
      }
      await _client.from('businesses').update({
        'business_name': _name.text.trim(),
        'description': _description.text.trim().isEmpty ? null : _description.text.trim(),
        'business_type': _type.text.trim(),
        'email': _email.text.trim().isEmpty ? null : _email.text.trim(),
        'phone': _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        'whatsapp_number': _whatsapp.text.trim().isEmpty ? null : _whatsapp.text.trim(),
        'website': _website.text.trim().isEmpty ? null : _website.text.trim(),
        'gst_number': _gst.text.trim().isEmpty ? null : _gst.text.trim(),
        'pan_number': _pan.text.trim().isEmpty ? null : _pan.text.trim(),
        'established_year': year,
        'updated_by': user.id,
      }).eq('id', widget.businessId).eq('owner_profile_id', user.id);
      if (!mounted) return;
      setState(() => _success = 'Business profile updated successfully.');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TwimziColors.background,
    appBar: AppBar(title: const Text('Business profile settings')),
    body: _loading
      ? const Center(child: CircularProgressIndicator())
      : _error != null && _name.text.isEmpty
        ? Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(_error!, textAlign: TextAlign.center),
              TextButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Try again')),
            ]),
          ))
        : Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_error != null) _MessageBanner(message: _error!, isError: true),
                if (_success != null) _MessageBanner(message: _success!, isError: false),
                Text('Business information', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Business name'), validator: (v) => v == null || v.trim().isEmpty ? 'Business name is required.' : null),
                const SizedBox(height: 12),
                TextFormField(controller: _type, decoration: const InputDecoration(labelText: 'Business type')),
                const SizedBox(height: 12),
                TextFormField(controller: _description, minLines: 3, maxLines: 6, decoration: const InputDecoration(labelText: 'Business description')),
                const SizedBox(height: 22),
                Text('Contact details', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Business email')),
                const SizedBox(height: 12),
                TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone number')),
                const SizedBox(height: 12),
                TextFormField(controller: _whatsapp, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'WhatsApp number')),
                const SizedBox(height: 12),
                TextFormField(controller: _website, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Website')),
                const SizedBox(height: 22),
                Text('Business details', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                TextFormField(controller: _year, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Established year')),
                const SizedBox(height: 12),
                TextFormField(controller: _gst, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'GST number')),
                const SizedBox(height: 12),
                TextFormField(controller: _pan, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'PAN number')),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Saving...' : 'Save business profile'),
                ),
              ],
            ),
          ),
  );
}

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({required this.message, required this.isError});
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: isError ? Theme.of(context).colorScheme.errorContainer : const Color(0xFFE1F3F0),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(message),
      ),
    ),
  );
}
