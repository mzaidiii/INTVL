import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/mapbox_config.dart';
import '../../../settings/presentation/providers/theme_provider.dart';

final mapThemeProvider = Provider<String>((ref) {
  final themeMode = ref.watch(themeProvider);

  switch (themeMode) {
    case ThemeMode.light:
      return MapboxConfig.lightStyleUri;
    case ThemeMode.dark:
      return MapboxConfig.darkStyleUri;
    case ThemeMode.system:
      final brightness =
          WidgetsBinding.instance.platformDispatcher.platformBrightness;
      return brightness == Brightness.dark
          ? MapboxConfig.darkStyleUri
          : MapboxConfig.lightStyleUri;
  }
});
