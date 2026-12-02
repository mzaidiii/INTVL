import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/health/data/models/health_model.dart';
import 'package:intvl/features/health/domain/repositories/health_repository.dart';
import 'package:intvl/features/settings/presentation/screens/settings_screen.dart';
import 'package:intvl/providers/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockHealthRepository implements HealthRepository {
  @override
  Future<HealthModel> checkHealth() async {
    return const HealthModel(
      status: 'ok',
      database: 'connected',
      postgisVersion: '3.6.2',
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('SettingsScreen renders themes and toggles preference',
      (WidgetTester tester) async {
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          healthRepositoryProvider.overrideWithValue(MockHealthRepository()),
        ],
        child: const MaterialApp(
          home: SettingsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('System Default'), findsOneWidget);
    expect(find.text('Light Theme'), findsOneWidget);
    expect(find.text('Dark Theme'), findsOneWidget);
    expect(find.text('Server & PostGIS Health'), findsOneWidget);
    expect(find.text('Active Dev Player'), findsOneWidget);

    // Tap Light Theme
    await tester.tap(find.text('Light Theme'));
    await tester.pumpAndSettle();

    // Verify persisted
    expect(prefs.getString('intvl_theme_mode'), 'light');

    // Tap Dark Theme
    await tester.tap(find.text('Dark Theme'));
    await tester.pumpAndSettle();

    // Verify persisted
    expect(prefs.getString('intvl_theme_mode'), 'dark');
  });
}
