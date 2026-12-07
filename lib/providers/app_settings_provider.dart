import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettingsProvider extends ChangeNotifier {
  static const _darkModeKey = 'dark_mode_enabled';
  static const _pickupNotificationsKey = 'pickup_notifications_enabled';

  final SharedPreferences _preferences;

  ThemeMode _themeMode = ThemeMode.light;
  bool _pickupNotificationsEnabled = true;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get pickupNotificationsEnabled => _pickupNotificationsEnabled;

  // Constructor accepts injected SharedPreferences and initializes fields.
  AppSettingsProvider(this._preferences) {
    _themeMode = (_preferences.getBool(_darkModeKey) ?? false)
        ? ThemeMode.dark
        : ThemeMode.light;
    _pickupNotificationsEnabled =
        _preferences.getBool(_pickupNotificationsKey) ?? true;
  }

  Future<void> setDarkMode(bool enabled) async {
    await _preferences.setBool(_darkModeKey, enabled);
    _themeMode = enabled ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  Future<void> setPickupNotificationsEnabled(bool enabled) async {
    await _preferences.setBool(_pickupNotificationsKey, enabled);
    _pickupNotificationsEnabled = enabled;
    notifyListeners();
  }
}
