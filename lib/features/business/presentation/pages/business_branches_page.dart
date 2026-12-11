import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';

class BusinessBranchesPage extends StatefulWidget {
  const BusinessBranchesPage({super.key, required this.businessId});
  final String businessId;

  @override
  State<BusinessBranchesPage> createState() => _BusinessBranchesPageState();
}

class _BusinessBranchesPageState extends State<BusinessBranchesPage> {
  final _client = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> _future = _load();

  Future<List<Map<String, dynamic>>> _load() async {
    final rows = await _client.from('business_branches')
        .select('id,branch_code,branch_name,branch_type,address_line_1,city,state,country,postal_code,phone,whatsapp_number,latitude,longitude,is_head_office,is_active')
        .eq('business_id', widget.businessId)
        .isFilter('deleted_at', null)
        .order('is_head_office', ascending: false)
        .order('branch_name');
    return (rows as List).cast<Map<String, dynamic>>();
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  Future<void> _edit([Map<String, dynamic>? branch]) async {
    final name = TextEditingController(text: branch?['branch_name']?.toString() ?? '');
    final address = TextEditingController(text: branch?['address_line_1']?.toString() ?? '');
    final city = TextEditingController(text: branch?['city']?.toString() ?? '');
    final state = TextEditingController(text: branch?['state']?.toString() ?? '');
    final country = TextEditingController(text: branch?['country']?.toString() ?? 'India');
    final postal = TextEditingController(text: branch?['postal_code']?.toString() ?? '');
    final phone = TextEditingController(text: branch?['phone']?.toString() ?? '');
    final whatsapp = TextEditingController(text: branch?['whatsapp_number']?.toString() ?? '');
    double? latitude = (branch?['latitude'] as num?)?.toDouble();
    double? longitude = (branch?['longitude'] as num?)?.toDouble();
    var locating = false;
    var saving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(18, 8, 18, MediaQuery.of(context).viewInsets.bottom + 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(branch == null ? 'Add branch' : 'Edit branch',
                    style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  TextField(controller: name, decoration: const InputDecoration(labelText: 'Branch name')),
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: locating ? null : () async {
                      setSheetState(() => locating = true);
                      try {
                        if (!await Geolocator.isLocationServiceEnabled()) {
                          throw Exception('Turn on device location services.');
                        }
                        var permission = await Geolocator.checkPermission();
                        if (permission == LocationPermission.denied) {
                          permission = await Geolocator.requestPermission();
                        }
                        if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
                          throw Exception('Location permission is required to pin this branch.');
                        }
                        final position = await Geolocator.getCurrentPosition(
                          locationSettings: const LocationSettings(
                            accuracy: LocationAccuracy.high,
                            timeLimit: Duration(seconds: 20),
                          ),
                        );
                        final places = await placemarkFromCoordinates(position.latitude, position.longitude);
                        if (places.isEmpty) throw Exception('Could not resolve the branch address.');
                        final place = places.first;
                        address.text = [place.name, place.street, place.subLocality]
                            .whereType<String>().map((v) => v.trim())
                            .where((v) => v.isNotEmpty).toSet().join(', ');
                        city.text = (place.locality?.trim().isNotEmpty ?? false)
                            ? place.locality!.trim()
                            : (place.subAdministrativeArea ?? '').trim();
                        state.text = (place.administrativeArea ?? '').trim();
                        country.text = (place.country ?? 'India').trim();
                        postal.text = (place.postalCode ?? '').trim();
                        latitude = position.latitude;
                        longitude = position.longitude;
                      } catch (error) {
                        if (sheetContext.mounted) ScaffoldMessenger.of(sheetContext).showSnackBar(
                          SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
                        );
                      } finally {
                        setSheetState(() => locating = false);
                      }
                    },
                    icon: locating
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.my_location),
                    label: const Text('Capture branch GPS'),
                  ),
                  if (latitude != null && longitude != null)
                    Text('GPS: ' + latitude!.toStringAsFixed(6) + ', ' + longitude!.toStringAsFixed(6),
                      style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 8),
                  TextField(controller: address, maxLines: 2, decoration: const InputDecoration(labelText: 'Address')),
                  const SizedBox(height: 8),
                  TextField(controller: city, decoration: const InputDecoration(labelText: 'City')),
                  const SizedBox(height: 8),
                  TextField(controller: state, decoration: const InputDecoration(labelText: 'State')),
                  const SizedBox(height: 8),
                  TextField(controller: country, decoration: const InputDecoration(labelText: 'Country')),
                  const SizedBox(height: 8),
                  TextField(controller: postal, decoration: const InputDecoration(labelText: 'Postal code')),
                  const SizedBox(height: 8),
                  TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Branch phone')),
                  const SizedBox(height: 8),
                  TextField(controller: whatsapp, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'WhatsApp')),
                  const SizedBox(height: 16),
                  SizedBox(width: double.infinity, child: FilledButton(
                    onPressed: saving ? null : () async {
                      final user = _client.auth.currentUser;
                      if (user == null) return;
                      if (name.text.trim().isEmpty || address.text.trim().isEmpty ||
                          city.text.trim().isEmpty || state.text.trim().isEmpty ||
                          country.text.trim().isEmpty || latitude == null || longitude == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Complete branch details and capture GPS before saving.')),
                        );
                        return;
                      }
                      setSheetState(() => saving = true);
                      try {
                        final payload = {
                          'branch_name': name.text.trim(),
                          'address_line_1': address.text.trim(),
                          'city': city.text.trim(),
                          'state': state.text.trim(),
                          'country': country.text.trim(),
                          'postal_code': postal.text.trim().isEmpty ? null : postal.text.trim(),
                          'phone': phone.text.trim().isEmpty ? null : phone.text.trim(),
                          'whatsapp_number': whatsapp.text.trim().isEmpty ? null : whatsapp.text.trim(),
                          'latitude': latitude,
                          'longitude': longitude,
                          'updated_by': user.id,
                          'updated_at': DateTime.now().toUtc().toIso8601String(),
                        };
                        if (branch == null) {
                          await _client.from('business_branches').insert({
                            ...payload,
                            'business_id': widget.businessId,
                            'branch_code': 'BR-' + DateTime.now().millisecondsSinceEpoch.toString(),
                            'branch_type': 'Branch',
                            'is_head_office': false,
                            'is_active': true,
                            'created_by': user.id,
                          });
                        } else {
                          await _client.from('business_branches').update(payload)
                              .eq('id', branch['id'].toString())
                              .eq('business_id', widget.businessId)
                              .eq('is_head_office', false);
                        }
                        if (sheetContext.mounted) Navigator.pop(sheetContext, true);
                      } catch (error) {
                        if (sheetContext.mounted) {
                          ScaffoldMessenger.of(sheetContext).showSnackBar(
                            SnackBar(content: Text('Branch could not be saved: $error')),
                          );
                          setSheetState(() => saving = false);
                        }
                      }
                    },
                    child: Text(saving ? 'Saving...' : 'Save branch'),
                  )),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    name.dispose();
    address.dispose();
    city.dispose();
    state.dispose();
    country.dispose();
    postal.dispose();
    phone.dispose();
    whatsapp.dispose();
    if (saved == true) await _refresh();
  }

  Future<void> _deactivate(Map<String, dynamic> branch) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return;
      await _client.from('business_branches').update({
        'is_active': false,
        'deleted_at': DateTime.now().toUtc().toIso8601String(),
        'updated_by': user.id,
      }).eq('id', branch['id'].toString())
        .eq('business_id', widget.businessId)
        .eq('is_head_office', false);
      await _refresh();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Branch could not be removed: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TwimziColors.background,
    appBar: AppBar(title: const Text('Branches'), actions: [
      IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded)),
    ]),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _edit(),
      icon: const Icon(Icons.add_business_outlined),
      label: const Text('Add branch'),
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Branches could not be loaded.'),
            TextButton.icon(onPressed: _refresh, icon: const Icon(Icons.refresh), label: const Text('Retry')),
          ]),
        ));
        final rows = snapshot.data ?? const [];
        if (rows.isEmpty) return const Center(child: Text('No branches have been added.'));
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            itemCount: rows.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final branch = rows[index];
              final isHeadOffice = branch['is_head_office'] == true;
              return Card(
                child: ListTile(
                  leading: Icon(isHeadOffice ? Icons.home_work_outlined : Icons.storefront_outlined,
                    color: TwimziColors.primary),
                  title: Text(branch['branch_name']?.toString() ?? 'Branch'),
                  subtitle: Text([
                    if (isHeadOffice) 'Head office',
                    branch['city']?.toString() ?? '',
                    branch['state']?.toString() ?? '',
                    if (branch['is_active'] == false) 'Inactive',
                  ].where((v) => v.isNotEmpty).join(' • ')),
                  trailing: isHeadOffice ? const Icon(Icons.lock_outline) : PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') _edit(branch);
                      if (value == 'remove') _deactivate(branch);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit branch')),
                      PopupMenuItem(value: 'remove', child: Text('Deactivate branch')),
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
