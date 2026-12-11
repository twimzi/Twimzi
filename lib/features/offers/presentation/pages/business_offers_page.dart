import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';

class BusinessOffersPage extends StatefulWidget {
  const BusinessOffersPage({super.key, required this.businessId, required this.businessName});
  final String businessId;
  final String businessName;

  @override
  State<BusinessOffersPage> createState() => _BusinessOffersPageState();
}

class _BusinessOffersPageState extends State<BusinessOffersPage> {
  final _client = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> _future = _load();

  Future<List<Map<String, dynamic>>> _load() async {
    final rows = await _client.from('offers')
        .select('id,title,short_description,coupon_code,discount_type,discount_value,start_at,end_at,status,is_active,visibility')
        .eq('business_id', widget.businessId)
        .isFilter('deleted_at', null)
        .order('created_at', ascending: false);
    return (rows as List).cast<Map<String, dynamic>>();
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  String _slug(String value) => value.toLowerCase().trim()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');

  Future<void> _edit([Map<String, dynamic>? offer]) async {
    final title = TextEditingController(text: offer?['title']?.toString() ?? '');
    final description = TextEditingController(text: offer?['short_description']?.toString() ?? '');
    final coupon = TextEditingController(text: offer?['coupon_code']?.toString() ?? '');
    final discount = TextEditingController(text: offer?['discount_value']?.toString() ?? '');
    var discountType = offer?['discount_type']?.toString() ?? 'percentage';
    var start = DateTime.tryParse(offer?['start_at']?.toString() ?? '') ?? DateTime.now();
    var end = DateTime.tryParse(offer?['end_at']?.toString() ?? '') ?? DateTime.now().add(const Duration(days: 7));
    final formKey = GlobalKey<FormState>();
    var saving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(18, 8, 18, MediaQuery.of(context).viewInsets.bottom + 20),
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(offer == null ? 'Create offer draft' : 'Edit offer draft',
                      style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 14),
                    TextFormField(controller: title, maxLength: 100,
                      decoration: const InputDecoration(labelText: 'Offer title'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Enter an offer title.' : null),
                    const SizedBox(height: 8),
                    TextFormField(controller: description, maxLength: 220,
                      decoration: const InputDecoration(labelText: 'Short description')),
                    const SizedBox(height: 8),
                    TextFormField(controller: coupon,
                      decoration: const InputDecoration(labelText: 'Coupon code (optional)')),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(child: DropdownButtonFormField<String>(
                        initialValue: discountType,
                        decoration: const InputDecoration(labelText: 'Discount type'),
                        items: const [
                          DropdownMenuItem(value: 'percentage', child: Text('Percentage')),
                          DropdownMenuItem(value: 'fixed', child: Text('Fixed amount')),
                        ],
                        onChanged: (value) => setSheetState(() => discountType = value ?? 'percentage'),
                      )),
                      const SizedBox(width: 10),
                      Expanded(child: TextFormField(
                        controller: discount,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Discount value'),
                        validator: (v) {
                          final value = double.tryParse(v?.trim() ?? '');
                          if (value == null || value <= 0) return 'Enter a value greater than zero.';
                          if (discountType == 'percentage' && value > 100) return 'Percentage cannot exceed 100.';
                          return null;
                        },
                      )),
                    ]),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Start date'),
                      subtitle: Text(_formatDate(start)),
                      trailing: const Icon(Icons.calendar_today_outlined),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: start,
                          firstDate: DateTime.now().subtract(const Duration(days: 365)),
                          lastDate: DateTime.now().add(const Duration(days: 730)),
                        );
                        if (picked != null) setSheetState(() => start = picked);
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('End date'),
                      subtitle: Text(_formatDate(end)),
                      trailing: const Icon(Icons.event_outlined),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: end.isBefore(start) ? start : end,
                          firstDate: start,
                          lastDate: DateTime.now().add(const Duration(days: 730)),
                        );
                        if (picked != null) setSheetState(() => end = picked);
                      },
                    ),
                    const SizedBox(height: 12),
                    SizedBox(width: double.infinity, child: FilledButton(
                      onPressed: saving ? null : () async {
                        if (!formKey.currentState!.validate()) return;
                        if (!end.isAfter(start)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('End date must be after start date.')),
                          );
                          return;
                        }
                        final user = _client.auth.currentUser;
                        if (user == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Sign in to manage offers.')),
                          );
                          return;
                        }
                        setSheetState(() => saving = true);
                        try {
                          final payload = <String, dynamic>{
                            'title': title.text.trim(),
                            'slug': _slug(title.text) + '-' + DateTime.now().millisecondsSinceEpoch.toString(),
                            'short_description': description.text.trim().isEmpty ? null : description.text.trim(),
                            'coupon_code': coupon.text.trim().isEmpty ? null : coupon.text.trim(),
                            'offer_type': 'discount',
                            'discount_type': discountType,
                            'discount_value': double.parse(discount.text.trim()),
                            'start_at': DateTime(start.year, start.month, start.day).toUtc().toIso8601String(),
                            'end_at': DateTime(end.year, end.month, end.day, 23, 59, 59).toUtc().toIso8601String(),
                            'visibility': 'public',
                            'status': 'draft',
                            'is_active': false,
                            'updated_by': user.id,
                            'updated_at': DateTime.now().toUtc().toIso8601String(),
                          };
                          if (offer == null) {
                            payload.addAll({
                              'business_id': widget.businessId,
                              'created_by': user.id,
                            });
                            await _client.from('offers').insert(payload);
                          } else {
                            await _client.from('offers').update(payload)
                                .eq('id', offer['id'].toString())
                                .eq('business_id', widget.businessId)
                                .eq('status', 'draft');
                          }
                          if (sheetContext.mounted) Navigator.pop(sheetContext, true);
                        } catch (error) {
                          if (sheetContext.mounted) {
                            ScaffoldMessenger.of(sheetContext).showSnackBar(
                              SnackBar(content: Text('Offer draft could not be saved: $error')),
                            );
                          }
                        } finally {
                          if (sheetContext.mounted) setSheetState(() => saving = false);
                        }
                      },
                      child: Text(saving ? 'Saving...' : 'Save draft'),
                    )),
                    const SizedBox(height: 8),
                    Text('Offers are saved as drafts. Publishing and approval remain controlled by the website workflow.',
                      style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    title.dispose();
    description.dispose();
    coupon.dispose();
    discount.dispose();
    if (saved == true) await _refresh();
  }

  Future<void> _delete(Map<String, dynamic> offer) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete offer draft?'),
        content: Text('Delete "${offer['title']}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw const AuthException('Sign in to manage offers.');
      await _client.from('offers').update({
        'deleted_at': DateTime.now().toUtc().toIso8601String(),
        'is_active': false,
        'updated_by': user.id,
      }).eq('id', offer['id'].toString()).eq('business_id', widget.businessId).eq('status', 'draft');
      await _refresh();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Offer draft could not be deleted: $error')),
      );
    }
  }

  String _formatDate(DateTime date) =>
      date.day.toString().padLeft(2, '0') + '/' +
      date.month.toString().padLeft(2, '0') + '/' + date.year.toString();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TwimziColors.background,
    appBar: AppBar(
      title: const Text('Offers'),
      actions: [IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded))],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _edit(),
      icon: const Icon(Icons.add),
      label: const Text('New offer draft'),
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Offers could not be loaded.'),
            TextButton.icon(onPressed: _refresh, icon: const Icon(Icons.refresh), label: const Text('Retry')),
          ]),
        ));
        final rows = snapshot.data ?? const [];
        if (rows.isEmpty) return const Center(child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No offer drafts yet. Create a draft to prepare a promotion for website review.'),
        ));
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            itemCount: rows.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final offer = rows[index];
              final status = offer['status']?.toString() ?? 'draft';
              return Card(
                child: ListTile(
                  title: Text(offer['title']?.toString() ?? 'Offer'),
                  subtitle: Text([
                    status.toUpperCase(),
                    if (offer['discount_value'] is num)
                      (offer['discount_type'] == 'percentage'
                        ? '${(offer['discount_value'] as num).toStringAsFixed(0)}% off'
                        : '₹${(offer['discount_value'] as num).toStringAsFixed(0)} off'),
                    'Ends ${_formatDate(DateTime.tryParse(offer['end_at']?.toString() ?? '') ?? DateTime.now())}',
                  ].join(' • ')),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') _edit(offer);
                      if (value == 'delete') _delete(offer);
                    },
                    itemBuilder: (_) => [
                      if (status == 'draft') const PopupMenuItem(value: 'edit', child: Text('Edit draft')),
                      if (status == 'draft') const PopupMenuItem(value: 'delete', child: Text('Delete draft')),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    ),
  );
}
