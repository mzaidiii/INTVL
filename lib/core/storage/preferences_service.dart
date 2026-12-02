import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_constants.dart';
import '../constants/app_constants.dart';

class PreferencesService {
  final SharedPreferences _prefs;

  PreferencesService(this._prefs);

  /// Get current ThemeMode preference
  ThemeMode getThemeMode() {
    final String? themeStr = _prefs.getString(AppConstants.keyThemeMode);
    switch (themeStr) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  /// Persist ThemeMode preference
  Future<bool> setThemeMode(ThemeMode mode) async {
    switch (mode) {
      case ThemeMode.light:
        return _prefs.setString(AppConstants.keyThemeMode, 'light');
      case ThemeMode.dark:
        return _prefs.setString(AppConstants.keyThemeMode, 'dark');
      case ThemeMode.system:
        return _prefs.setString(AppConstants.keyThemeMode, 'system');
    }
  }

  /// Get active development player nickname
  String getDevPlayerName() {
    return _prefs.getString(AppConstants.keyDevPlayerName) ??
        ApiConstants.defaultDevPlayer;
  }

  /// Update active development player nickname
  Future<bool> setDevPlayerName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return _prefs.setString(
        AppConstants.keyDevPlayerName,
        ApiConstants.defaultDevPlayer,
      );
    }
    return _prefs.setString(AppConstants.keyDevPlayerName, trimmed);
  }

  /// Get active development secret for X-Dev-Secret header
  String getDevSecret() {
    return _prefs.getString(AppConstants.keyDevSecret) ??
        ApiConstants.defaultDevSecret;
  }

  /// Update active development secret
  Future<bool> setDevSecret(String secret) async {
    final trimmed = secret.trim();
    if (trimmed.isEmpty) {
      return _prefs.setString(
        AppConstants.keyDevSecret,
        ApiConstants.defaultDevSecret,
      );
    }
    return _prefs.setString(AppConstants.keyDevSecret, trimmed);
  }

  /// Clear all saved preferences
  Future<bool> clear() async {
    return _prefs.clear();
  }
}
