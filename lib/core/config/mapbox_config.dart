import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

/// Configuration and environment variables for Mapbox.
class MapboxConfig {
  MapboxConfig._();

  static const String _envAccessToken = String.fromEnvironment(
    'MAPBOX_ACCESS_TOKEN',
    defaultValue: '',
  );

  static String _runtimeAccessToken = '';

  /// Mapbox public access token from `--dart-define=MAPBOX_ACCESS_TOKEN=...`
  /// or bundled `.env.json`.
  static String get accessToken {
    final defined = _envAccessToken.trim();
    if (defined.isNotEmpty) return defined;
    return _runtimeAccessToken;
  }

  /// Whether a non-empty Mapbox access token is configured.
  static bool get isConfigured => accessToken.isNotEmpty;

  /// Setup instructions displayed if the token is missing.
  static const String setupInstructions =
      'Mapbox access token is required to load interactive vector maps.\n'
      'Add MAPBOX_ACCESS_TOKEN to .env.json or pass:\n'
      '--dart-define=MAPBOX_ACCESS_TOKEN=YOUR_MAPBOX_ACCESS_TOKEN\n\n'
      'Example:\n'
      'flutter run --dart-define-from-file=.env.json';

  /// Default starting coordinates (Bangalore center matching API test territories)
  static const double defaultLatitude = 12.9716;
  static const double defaultLongitude = 77.5946;
  static const double defaultZoom = 15.0;

  /// Mapbox vector style URIs matching the INTVL theme
  static const String lightStyleUri = MapboxStyles.LIGHT;
  static const String darkStyleUri = MapboxStyles.DARK;

  /// Initializes Mapbox SDK from compile-time `--dart-define` or `.env.json`.
  /// Does not crash if token or `.env.json` is missing.
  static Future<void> initialize() async {
    if (_envAccessToken.trim().isEmpty) {
      try {
        final raw = await rootBundle.loadString('.env.json');
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final token = decoded['MAPBOX_ACCESS_TOKEN'];
          if (token is String && token.trim().isNotEmpty) {
            _runtimeAccessToken = token.trim();
          }
        }
      } catch (_) {
        // Ignore if .env.json is not bundled or malformed; MapboxTokenMissingView will guide setup.
      }
    }

    if (isConfigured) {
      MapboxOptions.setAccessToken(accessToken);
    }
  }
}
