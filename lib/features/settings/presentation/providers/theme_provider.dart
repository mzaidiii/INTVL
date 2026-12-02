import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intvl/core/storage/preferences_service.dart';
import 'package:intvl/providers/app_providers.dart';

class ThemeNotifier extends StateNotifier<ThemeMode> {
  final PreferencesService _preferencesService;

  ThemeNotifier(this._preferencesService)
      : super(_preferencesService.getThemeMode());

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await _preferencesService.setThemeMode(mode);
  }
}

final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeMode>((ref) {
  final preferencesService = ref.watch(preferencesServiceProvider);
  return ThemeNotifier(preferencesService);
});

class DevPlayerNotifier extends StateNotifier<String> {
  final PreferencesService _preferencesService;

  DevPlayerNotifier(this._preferencesService)
      : super(_preferencesService.getDevPlayerName());

  Future<void> setDevPlayerName(String name) async {
    await _preferencesService.setDevPlayerName(name);
    state = _preferencesService.getDevPlayerName();
  }
}

final devPlayerProvider =
    StateNotifierProvider<DevPlayerNotifier, String>((ref) {
  final preferencesService = ref.watch(preferencesServiceProvider);
  return DevPlayerNotifier(preferencesService);
});

class DevSecretNotifier extends StateNotifier<String> {
  final PreferencesService _preferencesService;

  DevSecretNotifier(this._preferencesService)
      : super(_preferencesService.getDevSecret());

  Future<void> setDevSecret(String secret) async {
    await _preferencesService.setDevSecret(secret);
    state = _preferencesService.getDevSecret();
  }
}

final devSecretProvider =
    StateNotifierProvider<DevSecretNotifier, String>((ref) {
  final preferencesService = ref.watch(preferencesServiceProvider);
  return DevSecretNotifier(preferencesService);
});
