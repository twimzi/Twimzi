import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/create_service_request.dart';
import '../providers/service_provider.dart';

final _serviceCategoriesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final rows = await Supabase.instance.client
      .from('categories')
      .select('id,category_name')
      .eq('is_active', true)
      .isFilter('deleted_at', null)
      .order('category_name');
  return (rows as List).cast<Map<String, dynamic>>();
});

class CreateServicePage extends ConsumerStatefulWidget {
  const CreateServicePage({super.key, required this.businessId});

  final String businessId;

  @override
  ConsumerState<CreateServicePage> createState() => _CreateServicePageState();
}

class _CreateServicePageState extends ConsumerState<CreateServicePage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _shortDescription = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _duration = TextEditingController(text: '30');
  String? _categoryId;
  String _pricingType = 'fixed';
  bool _isActive = true;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _shortDescription.dispose();
    _description.dispose();
    _price.dispose();
    _duration.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null || _categoryId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a service category.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      await ref.read(serviceRepositoryProvider).createService(
        CreateServiceRequest(
          businessId: widget.businessId,
          categoryId: _categoryId!,
          serviceCode: 'SRV-$now',
          serviceName: _name.text.trim(),
          shortDescription: _shortDescription.text.trim(),
          description: _description.text.trim(),
          price: double.parse(_price.text.trim()),
          pricingType: _pricingType,
          durationMinutes: int.parse(_duration.text.trim()),
          isFeatured: false,
          isActive: _isActive,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Service created successfully.')),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create service: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(_serviceCategoriesProvider);
    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(title: const Text('Create Service')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Service details',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Describe the service customers can request from your business.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: TwimziColors.textSecondary)),
            const SizedBox(height: 18),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Service name', hintText: 'e.g. Industrial machine repair'),
              validator: (v) => v == null || v.trim().isEmpty ? 'Enter a service name.' : null,
            ),
            const SizedBox(height: 12),
            categories.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Categories could not be loaded.'),
                TextButton(onPressed: () => ref.invalidate(_serviceCategoriesProvider), child: const Text('Retry')),
              ]),
              data: (items) => DropdownButtonFormField<String>(
                value: _categoryId,
                decoration: const InputDecoration(labelText: 'Category'),
                items: items.map((item) => DropdownMenuItem<String>(
                  value: item['id'].toString(),
                  child: Text(item['category_name']?.toString() ?? 'Category'),
                )).toList(),
                onChanged: (value) => setState(() => _categoryId = value),
                validator: (value) => value == null ? 'Select a category.' : null,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _shortDescription,
              maxLength: 160,
              decoration: const InputDecoration(labelText: 'Short description'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              minLines: 4,
              maxLines: 7,
              decoration: const InputDecoration(labelText: 'Full description', alignLabelWithHint: true),
            ),
            const SizedBox(height: 22),
            Text('Pricing & availability',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            TextFormField(
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Starting price (₹)', prefixText: '₹ '),
              validator: (v) {
                final value = double.tryParse((v ?? '').trim());
                return value == null || value < 0 ? 'Enter a valid starting price.' : null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _pricingType,
              decoration: const InputDecoration(labelText: 'Billing unit'),
              items: const [
                DropdownMenuItem(value: 'fixed', child: Text('Fixed price')),
                DropdownMenuItem(value: 'hourly', child: Text('Per hour')),
                DropdownMenuItem(value: 'daily', child: Text('Per day')),
                DropdownMenuItem(value: 'monthly', child: Text('Per month')),
                DropdownMenuItem(value: 'custom', child: Text('Custom quote')),
              ],
              onChanged: (value) => setState(() => _pricingType = value ?? 'fixed'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _duration,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Estimated duration (minutes)'),
              validator: (v) {
                final value = int.tryParse((v ?? '').trim());
                return value == null || value <= 0 ? 'Enter a duration greater than zero.' : null;
              },
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Publish service'),
              subtitle: const Text('Make this service visible to customers.'),
              value: _isActive,
              onChanged: (value) => setState(() => _isActive = value),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.publish_rounded),
              label: Text(_saving ? 'Saving…' : 'Create Service'),
            ),
          ],
        ),
      ),
    );
  }
}
