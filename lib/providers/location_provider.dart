import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class LocationProvider extends ChangeNotifier {
  SharedPreferences? _preferences;
  bool isLoading = false;
  String currentAddress = "Address Not set";
  double? currentLatitude;
  double? currentLongitude;

  LocationProvider([SharedPreferences? preferences]) : _preferences = preferences {
    if (_preferences != null) {
      final savedAddress = _preferences!.getString('user_address');
      if (savedAddress != null && savedAddress.isNotEmpty) {
        currentAddress = savedAddress;
        currentLatitude = _preferences!.getDouble('user_latitude');
        currentLongitude = _preferences!.getDouble('user_longitude');
      }
    } else {
      _loadSavedAddress(); // Load saved address when provider is initialized
    }
  }

  Future<SharedPreferences> _getPrefs() async {
    _preferences ??= await SharedPreferences.getInstance();
    return _preferences!;
  }

  // 🔹 Load saved location from SharedPreferences
  Future<void> _loadSavedAddress() async {
    final prefs = await _getPrefs();
    final savedAddress = prefs.getString('user_address');
    if (savedAddress != null && savedAddress.isNotEmpty) {
      currentAddress = savedAddress;
      currentLatitude = prefs.getDouble('user_latitude');
      currentLongitude = prefs.getDouble('user_longitude');
      notifyListeners();
    }
  }

  // 🔹 Fetch current location and save
  Future<void> getCurrentUserAddress(BuildContext context) async {
    isLoading = true;
    notifyListeners();

    try {
      // Request location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          currentAddress = "Permission Denied";
          isLoading = false;
          notifyListeners();
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        currentAddress = "Permission Denied Forever";
        isLoading = false;
        notifyListeners();
        return;
      }

      // Get user's current coordinates
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      currentLatitude = position.latitude;
      currentLongitude = position.longitude;

      // Reverse geocode to address
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      Placemark place = placemarks.first;
      currentAddress = "${place.street}, ${place.locality}, ${place.country}";

      // Save to local storage
      final prefs = await _getPrefs();
      await prefs.setString('user_address', currentAddress);
      await prefs.setDouble('user_latitude', position.latitude);
      await prefs.setDouble('user_longitude', position.longitude);
    } catch (e) {
      currentAddress = "Error fetching location: $e";
    }

    isLoading = false;
    notifyListeners();
  }

  //  Clear saved address
  Future<void> clearAddress() async {
    final prefs = await _getPrefs();
    await prefs.remove('user_address');
    await prefs.remove('user_latitude');
    await prefs.remove('user_longitude');
    currentAddress = "Address Not set";
    currentLatitude = null;
    currentLongitude = null;
    notifyListeners();
  }

  Future<void> setAddress(String address) async {
    final normalizedAddress = address.trim();
    final prefs = await _getPrefs();

    if (normalizedAddress.isEmpty) {
      await clearAddress();
      return;
    }

    await prefs.setString('user_address', normalizedAddress);
    await prefs.remove('user_latitude');
    await prefs.remove('user_longitude');
    currentAddress = normalizedAddress;
    currentLatitude = null;
    currentLongitude = null;
    notifyListeners();
  }
}
