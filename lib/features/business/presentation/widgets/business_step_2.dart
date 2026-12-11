import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../providers/business_registration_provider.dart';

class BusinessStep2 extends ConsumerStatefulWidget {
  const BusinessStep2({super.key});

  @override
  ConsumerState<BusinessStep2> createState() => _BusinessStep2State();
}

class _BusinessStep2State extends ConsumerState<BusinessStep2> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;
  late final TextEditingController _stateController;
  late final TextEditingController _countryController;
  late final TextEditingController _postalController;
  bool _isLocating = false;
  bool _applyingLocation = false;

  @override
  void initState() {
    super.initState();
    final registration = ref.read(businessRegistrationProvider);
    _addressController = TextEditingController(text: registration.address);
    _cityController = TextEditingController(text: registration.city);
    _stateController = TextEditingController(text: registration.state);
    _countryController = TextEditingController(text: registration.country);
    _postalController = TextEditingController(text: registration.postalCode);
    _addressController.addListener(_saveData);
    _cityController.addListener(_saveData);
    _stateController.addListener(_saveData);
    _countryController.addListener(_saveData);
    _postalController.addListener(_saveData);
  }

  @override
  void dispose() {
    _addressController.removeListener(_saveData);
    _cityController.removeListener(_saveData);
    _stateController.removeListener(_saveData);
    _countryController.removeListener(_saveData);
    _postalController.removeListener(_saveData);
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _countryController.dispose();
    _postalController.dispose();
    super.dispose();
  }

  void _saveData() {
    ref.read(businessRegistrationProvider.notifier).updateLocation(
      address: _addressController.text.trim(),
      city: _cityController.text.trim(),
      stateName: _stateController.text.trim(),
      country: _countryController.text.trim(),
      postalCode: _postalController.text.trim(),
      clearCoordinates: !_applyingLocation,
    );
    if (mounted) setState(() {});
  }

  Future<void> _useCurrentLocation() async {
    if (_isLocating) return;
    setState(() => _isLocating = true);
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
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isEmpty) {
        throw Exception('Could not identify this location. Please enter the address manually.');
      }

      final place = placemarks.first;
      final addressParts = [
        place.name,
        place.street,
        place.subLocality,
      ].whereType<String>().map((value) => value.trim())
        .where((value) => value.isNotEmpty).toSet().toList();
      final address = addressParts.join(', ');
      final city = (place.locality?.trim().isNotEmpty ?? false)
          ? place.locality!.trim()
          : (place.subAdministrativeArea ?? '').trim();
      final stateName = (place.administrativeArea ?? '').trim();
      final country = (place.country ?? '').trim();
      final postalCode = (place.postalCode ?? '').trim();

      if (city.isEmpty || stateName.isEmpty || country.isEmpty) {
        throw Exception('Location details are incomplete. Please enter the missing address fields.');
      }

      final addressValue = address.isEmpty
          ? position.latitude.toStringAsFixed(6) + ', ' + position.longitude.toStringAsFixed(6)
          : address;

      ref.read(businessRegistrationProvider.notifier).updateLocation(
        address: addressValue,
        city: city,
        stateName: stateName,
        country: country,
        postalCode: postalCode,
        latitude: position.latitude,
        longitude: position.longitude,
      );

      _applyingLocation = true;
      _addressController.text = addressValue;
      _cityController.text = city;
      _stateController.text = stateName;
      _countryController.text = country;
      _postalController.text = postalCode;
      _applyingLocation = false;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Business GPS location captured. Verify the address before continuing.')),
        );
        setState(() {});
      }
    } catch (error) {
      _applyingLocation = false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  InputDecoration decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: const OutlineInputBorder(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final registration = ref.watch(businessRegistrationProvider);
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Business Location', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text('Capture the exact business location so nearby customers can discover it.', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 22),
          FilledButton.tonalIcon(
            onPressed: _isLocating ? null : _useCurrentLocation,
            icon: _isLocating
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.my_location),
            label: Text(_isLocating ? 'Finding location...' : 'Use Current Location'),
          ),
          const SizedBox(height: 10),
          if (registration.latitude != null && registration.longitude != null)
            Text(
              'GPS saved: ${registration.latitude!.toStringAsFixed(6)}, ${registration.longitude!.toStringAsFixed(6)}',
              style: Theme.of(context).textTheme.bodySmall,
            )
          else
            Text(
              'GPS coordinates are required to list your business in nearby discovery.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _addressController,
            maxLines: 3,
            decoration: decoration('Business Address', Icons.location_on),
            validator: (value) => value == null || value.trim().isEmpty ? 'Business address is required' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _cityController,
            decoration: decoration('City', Icons.location_city),
            validator: (value) => value == null || value.trim().isEmpty ? 'City is required' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _stateController,
            decoration: decoration('State', Icons.map),
            validator: (value) => value == null || value.trim().isEmpty ? 'State is required' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _countryController,
            decoration: decoration('Country', Icons.public),
            validator: (value) => value == null || value.trim().isEmpty ? 'Country is required' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _postalController,
            keyboardType: TextInputType.number,
            decoration: decoration('Postal Code', Icons.pin_drop),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Location preview', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  Text(_addressController.text),
                  if (_cityController.text.isNotEmpty) Text(_cityController.text),
                  if (_stateController.text.isNotEmpty) Text(_stateController.text),
                  if (_countryController.text.isNotEmpty) Text(_countryController.text),
                  if (_postalController.text.isNotEmpty) Text(_postalController.text),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
