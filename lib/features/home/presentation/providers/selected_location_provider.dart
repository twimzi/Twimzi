import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SelectedLocation {
  const SelectedLocation({
    required this.city,
    required this.state,
    required this.latitude,
    required this.longitude,
    required this.isCurrentLocation,
  });

  final String city;
  final String state;
  final double latitude;
  final double longitude;
  final bool isCurrentLocation;

  String get label => city.isEmpty ? state : '$city, $state';
}

class SelectedLocationController extends StateNotifier<SelectedLocation?> {
  SelectedLocationController() : super(null) {
    loadSavedLocation();
  }

  static const _cityKey = 'twimzi_location_city';
  static const _stateKey = 'twimzi_location_state';
  static const _latitudeKey = 'twimzi_location_latitude';
  static const _longitudeKey = 'twimzi_location_longitude';

  Future<bool> _locationAccessEnabled() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return true;
    try {
      final row = await Supabase.instance.client
          .from('user_preferences')
          .select('location_enabled')
          .eq('profile_id', userId)
          .isFilter('deleted_at', null)
          .maybeSingle();
      return row?['location_enabled'] != false;
    } catch (_) {
      return true;
    }
  }

  Future<void> loadSavedLocation() async {
    if (!await _locationAccessEnabled()) return;
    final prefs = await SharedPreferences.getInstance();
    final city = prefs.getString(_cityKey);
    final stateName = prefs.getString(_stateKey);
    final latitude = prefs.getDouble(_latitudeKey);
    final longitude = prefs.getDouble(_longitudeKey);
    if (city == null ||
        stateName == null ||
        latitude == null ||
        longitude == null) {
      // Do not trigger a location permission prompt on app launch.
      // The user can explicitly choose current or manual location from the UI.
      return;
    }
    state = SelectedLocation(
      city: city,
      state: stateName,
      latitude: latitude,
      longitude: longitude,
      isCurrentLocation: false,
    );
  }

  Future<SelectedLocation> useCurrentLocation() async {
    if (!await _locationAccessEnabled()) {
      throw Exception('Location access is disabled in your Twimzi privacy settings.');
    }
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw Exception('Please enable location services on your device.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('Location permission is required. You can select a location manually.');
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    final placemarks = await placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );
    if (placemarks.isEmpty) {
      throw Exception('Could not identify your current city and state.');
    }
    final place = placemarks.first;
    final country = (place.country ?? '').toLowerCase();
    final stateName = (place.administrativeArea ?? '').trim();
    final city = (place.locality ?? place.subAdministrativeArea ?? '').trim();
    if (country != 'india' || stateName.isEmpty) {
      throw Exception('Twimzi Nearby currently supports locations in India.');
    }
    return saveLocation(
      city: city.isEmpty ? stateName : city,
      stateName: stateName,
      latitude: position.latitude,
      longitude: position.longitude,
      isCurrentLocation: true,
    );
  }

  Future<SelectedLocation> setManualLocation({
    required String city,
    required String stateName,
  }) async {
    final query = '$city, $stateName, India';
    final matches = await locationFromAddress(query);
    if (matches.isEmpty) {
      throw Exception('We could not find that location. Check the city and state.');
    }
    final match = matches.first;
    final placemarks = await placemarkFromCoordinates(
      match.latitude,
      match.longitude,
    );
    if (placemarks.isNotEmpty) {
      final resolvedState = (placemarks.first.administrativeArea ?? '').trim();
      final resolvedCountry = (placemarks.first.country ?? '').trim().toLowerCase();
      if (resolvedCountry != 'india' ||
          (resolvedState.isNotEmpty &&
              resolvedState.toLowerCase() != stateName.trim().toLowerCase())) {
        throw Exception('The selected city does not match the selected state.');
      }
    }
    return saveLocation(
      city: city.trim(),
      stateName: stateName.trim(),
      latitude: match.latitude,
      longitude: match.longitude,
      isCurrentLocation: false,
    );
  }

  Future<SelectedLocation> saveLocation({
    required String city,
    required String stateName,
    required double latitude,
    required double longitude,
    required bool isCurrentLocation,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, city);
    await prefs.setString(_stateKey, stateName);
    await prefs.setDouble(_latitudeKey, latitude);
    await prefs.setDouble(_longitudeKey, longitude);
    final selected = SelectedLocation(
      city: city,
      state: stateName,
      latitude: latitude,
      longitude: longitude,
      isCurrentLocation: isCurrentLocation,
    );
    state = selected;
    return selected;
  }
}

final selectedLocationProvider =
    StateNotifierProvider<SelectedLocationController, SelectedLocation?>(
  (ref) => SelectedLocationController(),
);

final indianStates = <String>[
  'Andhra Pradesh', 'Arunachal Pradesh', 'Assam', 'Bihar', 'Chhattisgarh',
  'Goa', 'Gujarat', 'Haryana', 'Himachal Pradesh', 'Jharkhand', 'Karnataka',
  'Kerala', 'Madhya Pradesh', 'Maharashtra', 'Manipur', 'Meghalaya', 'Mizoram',
  'Nagaland', 'Odisha', 'Punjab', 'Rajasthan', 'Sikkim', 'Tamil Nadu',
  'Telangana', 'Tripura', 'Uttar Pradesh', 'Uttarakhand', 'West Bengal',
  'Andaman and Nicobar Islands', 'Chandigarh', 'Dadra and Nagar Haveli and Daman and Diu',
  'Delhi', 'Jammu and Kashmir', 'Ladakh', 'Lakshadweep', 'Puducherry',
];
