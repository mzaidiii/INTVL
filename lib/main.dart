import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app/app.dart';
import 'core/config/mapbox_config.dart';
import 'providers/app_providers.dart';

Future<void> main() async {
  // 1. Initialize Flutter bindings
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Initialize Mapbox SDK from --dart-define or bundled .env.json
  await MapboxConfig.initialize();

  // 3. Initialize required persistent storage services
  final sharedPreferences = await SharedPreferences.getInstance();

  // 4. Initialize Riverpod with storage overrides and launch app
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
      ],
      child: const IntvlApp(),
    ),
  );
}
