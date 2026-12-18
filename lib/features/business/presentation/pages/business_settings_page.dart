import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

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
  final _legalName = TextEditingController();
  final _publicHandle = TextEditingController();
  final _keywords = TextEditingController();
  final _hashtags = TextEditingController();
  final _description = TextEditingController();
  final _type = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _website = TextEditingController();
  final _gst = TextEditingController();
  final _pan = TextEditingController();
  final _year = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _state = TextEditingController();
  final _country = TextEditingController();
  final _postalCode = TextEditingController();
  String? _headOfficeBranchId;
  double? _latitude;
  double? _longitude;
  bool _locating = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String? _success;
  List<Map<String, dynamic>> _availableCategories = [];
  Set<String> _selectedCategoryIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _legalName.dispose();
    _publicHandle.dispose();
    _keywords.dispose();
    _hashtags.dispose();
    _description.dispose();
    _type.dispose();
    _email.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    _website.dispose();
    _gst.dispose();
    _pan.dispose();
    _year.dispose();
    _address.dispose();
    _city.dispose();
    _state.dispose();
    _country.dispose();
    _postalCode.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw Exception('Please sign in again.');
      final row = await _client.from('businesses')
          .select('business_name,legal_name,public_handle,keywords,hashtags,description,business_type,email,phone,whatsapp_number,website,gst_number,pan_number,established_year')
          .eq('id', widget.businessId)
          .eq('owner_profile_id', user.id)
          .isFilter('deleted_at', null)
          .maybeSingle();
      if (row == null) throw Exception('Business not found or access denied.');
      _name.text = row['business_name']?.toString() ?? '';
      _legalName.text = row['legal_name']?.toString() ?? '';
      _publicHandle.text = row['public_handle']?.toString() ?? '';
      _keywords.text = (row['keywords'] as List? ?? []).join(', ');
      _hashtags.text = (row['hashtags'] as List? ?? []).join(', ');
      _description.text = row['description']?.toString() ?? '';
      _type.text = row['business_type']?.toString() ?? '';
      _email.text = row['email']?.toString() ?? '';
      _phone.text = row['phone']?.toString() ?? '';
      _whatsapp.text = row['whatsapp_number']?.toString() ?? '';
      _website.text = row['website']?.toString() ?? '';
      _gst.text = row['gst_number']?.toString() ?? '';
      _pan.text = row['pan_number']?.toString() ?? '';
      _year.text = row['established_year']?.toString() ?? '';
      final branch = await _client.from('business_branches')
          .select('id,address_line_1,city,state,country,postal_code,latitude,longitude')
          .eq('business_id', widget.businessId)
          .eq('is_head_office', true)
          .isFilter('deleted_at', null)
          .maybeSingle();
      _headOfficeBranchId = branch?['id']?.toString();
      _address.text = branch?['address_line_1']?.toString() ?? '';
      _city.text = branch?['city']?.toString() ?? '';
      _state.text = branch?['state']?.toString() ?? '';
      _country.text = branch?['country']?.toString() ?? 'India';
      _postalCode.text = branch?['postal_code']?.toString() ?? '';
      _latitude = (branch?['latitude'] as num?)?.toDouble();
      _longitude = (branch?['longitude'] as num?)?.toDouble();

      final categories = await _client
          .from('categories')
          .select('id,category_name')
          .eq('is_active', true)
          .isFilter('deleted_at', null)
          .order('sort_order');
      final selectedCategories = await _client
          .from('business_categories')
          .select('category_id')
          .eq('business_id', widget.businessId)
          .eq('is_active', true)
          .isFilter('deleted_at', null);
      _availableCategories = (categories as List)
          .cast<Map<String, dynamic>>();
      _selectedCategoryIds = (selectedCategories as List)
          .map((row) => row['category_id'].toString())
          .toSet();
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _captureBusinessLocation() async {
    if (_locating) return;
    setState(() { _locating = true; _error = null; });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('Turn on device location services and try again.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw Exception('Location permission was denied.');
      }
      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permission is blocked. Enable it in Android app settings.');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      final places = await placemarkFromCoordinates(position.latitude, position.longitude);
      if (places.isEmpty) throw Exception('Could not identify this location.');
      final place = places.first;
      final addressParts = [place.name, place.street, place.subLocality]
          .whereType<String>()
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toSet()
          .toList();
      _address.text = addressParts.join(', ');
      _city.text = (place.locality?.trim().isNotEmpty ?? false)
          ? place.locality!.trim()
          : (place.subAdministrativeArea ?? '').trim();
      _state.text = (place.administrativeArea ?? '').trim();
      _country.text = (place.country ?? '').trim();
      _postalCode.text = (place.postalCode ?? '').trim();
      if (_city.text.isEmpty || _state.text.isEmpty || _country.text.isEmpty) {
        throw Exception('Location details are incomplete. Please verify the address.');
      }
      _latitude = position.latitude;
      _longitude = position.longitude;
      if (mounted) setState(() => _success = 'Business GPS location captured. Save to update the head office.');
    } catch (error) {
      if (mounted) setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _locating = false);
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
      final keywords = _keywords.text
          .split(RegExp(r'[,;\n]+'))
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toSet()
          .toList();
      final hashtags = _hashtags.text
          .split(RegExp(r'[,;\\n]+'))
          .map((value) => value.trim().replaceAll(RegExp(r'^#+'), '').replaceAll(RegExp(r'\s+'), ''))
          .where((value) => value.isNotEmpty)
          .map((value) => '#$value')
          .toSet()
          .toList();
      await _client.from('businesses').update({
        'business_name': _name.text.trim(),
        'legal_name': _legalName.text.trim().isEmpty ? null : _legalName.text.trim(),
        'public_handle': _publicHandle.text.trim().isEmpty ? null : _publicHandle.text.trim().replaceFirst(RegExp(r'^@'), ''),
        'keywords': keywords,
        'hashtags': hashtags,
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

      await _client.from('business_categories')
          .delete()
          .eq('business_id', widget.businessId);
      if (_selectedCategoryIds.isNotEmpty) {
        await _client.from('business_categories').insert(
          _selectedCategoryIds.toList().asMap().entries.map((entry) => {
            'business_id': widget.businessId,
            'category_id': entry.value,
            'is_primary': entry.key == 0,
            'created_by': user.id,
            'updated_by': user.id,
          }).toList(),
        );
      }

      final branchPayload = {
        'address_line_1': _address.text.trim(),
        'city': _city.text.trim(),
        'state': _state.text.trim(),
        'country': _country.text.trim().isEmpty ? 'India' : _country.text.trim(),
        'postal_code': _postalCode.text.trim().isEmpty ? null : _postalCode.text.trim(),
        'latitude': _latitude,
        'longitude': _longitude,
        'updated_by': user.id,
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (_headOfficeBranchId == null) {
        final insertedBranch = await _client.from('business_branches').insert({
          ...branchPayload,
          'business_id': widget.businessId,
          'branch_code': 'MAIN-' + DateTime.now().millisecondsSinceEpoch.toString(),
          'branch_name': 'Head Office',
          'branch_type': 'Main Branch',
          'is_head_office': true,
          'created_by': user.id,
        }).select('id').single();
        _headOfficeBranchId = insertedBranch['id']?.toString();
      } else {
        await _client.from('business_branches').update(branchPayload)
            .eq('id', _headOfficeBranchId!)
            .eq('business_id', widget.businessId);
      }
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
                TextFormField(controller: _legalName, decoration: const InputDecoration(labelText: 'Legal / registered name')),
                const SizedBox(height: 12),
                TextFormField(controller: _publicHandle, decoration: const InputDecoration(labelText: 'Public handle', prefixText: '@')),
                const SizedBox(height: 12),
                TextFormField(controller: _type, decoration: const InputDecoration(labelText: 'Business type')),
                const SizedBox(height: 12),
                TextFormField(controller: _description, minLines: 3, maxLines: 6, decoration: const InputDecoration(labelText: 'Business description')),
                const SizedBox(height: 22),
                Text('Search visibility', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                TextFormField(controller: _keywords, minLines: 2, maxLines: 3, decoration: const InputDecoration(labelText: 'Search keywords', hintText: 'Separate keywords with commas')),
                const SizedBox(height: 12),
                TextFormField(controller: _hashtags, minLines: 2, maxLines: 3, decoration: const InputDecoration(labelText: 'Hashtags', hintText: '#manufacturer, #supplier')),
                const SizedBox(height: 22),
                Text('Business categories', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text('Select the categories that best describe your business. These are used in Discover and category pages.',
                  style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 12),
                if (_availableCategories.isEmpty)
                  const Text('No active categories are available right now.')
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _availableCategories.map((category) {
                      final id = category['id'].toString();
                      final name = category['category_name']?.toString() ?? 'Category';
                      final selected = _selectedCategoryIds.contains(id);
                      return FilterChip(
                        label: Text(name),
                        selected: selected,
                        onSelected: (value) => setState(() {
                          if (value) {
                            _selectedCategoryIds.add(id);
                          } else {
                            _selectedCategoryIds.remove(id);
                          }
                        }),
                      );
                    }).toList(),
                  ),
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
                Text('Head office location', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: _locating ? null : _captureBusinessLocation,
                  icon: _locating
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.my_location),
                  label: Text(_locating ? 'Finding location...' : 'Update GPS location'),
                ),
                if (_latitude != null && _longitude != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'GPS: ' + _latitude!.toStringAsFixed(6) + ', ' + _longitude!.toStringAsFixed(6),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                const SizedBox(height: 12),
                TextFormField(controller: _address, maxLines: 2, decoration: const InputDecoration(labelText: 'Address')),
                const SizedBox(height: 10),
                TextFormField(controller: _city, decoration: const InputDecoration(labelText: 'City')),
                const SizedBox(height: 10),
                TextFormField(controller: _state, decoration: const InputDecoration(labelText: 'State')),
                const SizedBox(height: 10),
                TextFormField(controller: _country, decoration: const InputDecoration(labelText: 'Country')),
                const SizedBox(height: 10),
                TextFormField(controller: _postalCode, decoration: const InputDecoration(labelText: 'Postal code')),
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
