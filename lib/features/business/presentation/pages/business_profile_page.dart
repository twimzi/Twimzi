import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/business_provider.dart';

class BusinessProfilePage extends ConsumerStatefulWidget {
  const BusinessProfilePage({super.key, required this.businessId});
  final String businessId;

  @override
  ConsumerState<BusinessProfilePage> createState() => _BusinessProfilePageState();
}

class _BusinessProfilePageState extends ConsumerState<BusinessProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _type = TextEditingController();
  final _description = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _website = TextEditingController();
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose(); _type.dispose(); _description.dispose(); _email.dispose();
    _phone.dispose(); _whatsapp.dispose(); _website.dispose();
    super.dispose();
  }

  void _load(Map<String, dynamic> b) {
    if (_loaded) return;
    _loaded = true;
    _name.text = b['business_name']?.toString() ?? '';
    _type.text = b['business_type']?.toString() ?? '';
    _description.text = b['description']?.toString() ?? '';
    _email.text = b['email']?.toString() ?? '';
    _phone.text = b['phone']?.toString() ?? '';
    _whatsapp.text = b['whatsapp_number']?.toString() ?? '';
    _website.text = b['website']?.toString() ?? '';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please sign in again.')));
      return;
    }
    setState(() => _saving = true);
    try {
      final response = await Supabase.instance.client.from('businesses').update({
        'business_name': _name.text.trim(),
        'business_type': _type.text.trim(),
        'description': _description.text.trim(),
        'email': _email.text.trim().isEmpty ? null : _email.text.trim(),
        'phone': _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        'whatsapp_number': _whatsapp.text.trim().isEmpty ? null : _whatsapp.text.trim(),
        'website': _website.text.trim().isEmpty ? null : _website.text.trim(),
        'updated_by': userId,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', widget.businessId).eq('owner_profile_id', userId).select('id');
      if (response.isEmpty) throw const PostgrestException(message: 'You do not have permission to edit this business.');
      ref.invalidate(businessProvider(widget.businessId));
      ref.invalidate(myBusinessesProvider);
      ref.invalidate(businessesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Business profile updated.')));
      Navigator.of(context).pop();
    } on PostgrestException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save changes. Please try again.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final business = ref.watch(businessProvider(widget.businessId));
    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(title: const Text('Edit Business Profile')),
      body: business.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text('Business details could not be loaded.')),
        data: (b) {
          _load(b.toJson());
          return Form(
            key: _formKey,
            child: ListView(padding: const EdgeInsets.all(20), children: [
              TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Business name', prefixIcon: Icon(Icons.storefront_outlined)), validator: (v) => v == null || v.trim().isEmpty ? 'Enter business name' : null),
              const SizedBox(height: 14),
              TextFormField(controller: _type, decoration: const InputDecoration(labelText: 'Business type', prefixIcon: Icon(Icons.category_outlined)), validator: (v) => v == null || v.trim().isEmpty ? 'Enter business type' : null),
              const SizedBox(height: 14),
              TextFormField(controller: _description, minLines: 3, maxLines: 6, decoration: const InputDecoration(labelText: 'Description', alignLabelWithHint: true, prefixIcon: Icon(Icons.description_outlined))),
              const SizedBox(height: 14),
              TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Business email', prefixIcon: Icon(Icons.email_outlined)), validator: (v) => v != null && v.trim().isNotEmpty && !RegExp(r'^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$').hasMatch(v.trim()) ? 'Enter a valid email' : null),
              const SizedBox(height: 14),
              TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone', prefixIcon: Icon(Icons.phone_outlined))),
              const SizedBox(height: 14),
              TextFormField(controller: _whatsapp, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'WhatsApp number', prefixIcon: Icon(Icons.chat_outlined))),
              const SizedBox(height: 14),
              TextFormField(controller: _website, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Website', prefixIcon: Icon(Icons.language_outlined))),
              const SizedBox(height: 26),
              FilledButton.icon(onPressed: _saving ? null : _save, icon: _saving ? const SizedBox(width: 18,height: 18,child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save_outlined), label: Text(_saving ? 'Saving…' : 'Save changes')),
            ]),
          );
        },
      ),
    );
  }
}
