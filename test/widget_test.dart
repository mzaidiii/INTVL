import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/app/app.dart';
import 'package:intvl/features/activity/data/datasources/activity_local_datasource.dart';
import 'package:intvl/features/activity/presentation/providers/activity_tracking_provider.dart';
import 'package:intvl/features/health/data/models/health_model.dart';
import 'package:intvl/features/health/domain/repositories/health_repository.dart';
import 'package:intvl/features/history/data/models/activity_history_response.dart';
import 'package:intvl/features/history/domain/repositories/history_repository.dart';
import 'package:intvl/features/history/presentation/providers/history_provider.dart';
import 'package:intvl/features/leaderboard/domain/entities/leaderboard_entry.dart';
import 'package:intvl/features/leaderboard/domain/repositories/leaderboard_repository.dart';
import 'package:intvl/features/leaderboard/presentation/providers/leaderboard_provider.dart';
import 'package:intvl/features/profile/data/models/player_model.dart';
import 'package:intvl/features/profile/data/models/player_stats_model.dart';
import 'package:intvl/features/profile/domain/repositories/profile_repository.dart';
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

class MockProfileRepository implements ProfileRepository {
  PlayerModel mockProfile = PlayerModel(
    playerId: 'test-player-id',
    displayName: 'TestRunner',
    avatarUrl: null,
    createdAt: DateTime(2026, 11, 16),
  );

  @override
  Future<PlayerModel> getMyProfile() async => mockProfile;

  @override
  Future<PlayerModel> getPlayerProfile(String playerId) async => mockProfile;

  @override
  Future<PlayerModel> updateProfile({
    required String displayName,
    String? avatarUrl,
  }) async {
    mockProfile = mockProfile.copyWith(
      displayName: displayName,
      avatarUrl: avatarUrl,
    );
    return mockProfile;
  }

  @override
  Future<PlayerStatsModel> getPlayerStats(String playerId) async {
    return const PlayerStatsModel(
      playerId: 'test-player-id',
      ownedAreaM2: 12500.0,
      coveredAreaM2: 24000.0,
      distanceM: 5200.0,
      territoryCount: 2,
    );
  }
}

class MockHistoryRepository implements HistoryRepository {
  @override
  Future<ActivityHistoryResponse> getActivities({int limit = 20, String? cursor}) async {
    return const ActivityHistoryResponse(items: []);
  }
}

class MockLeaderboardRepository implements LeaderboardRepository {
  @override
  Future<LeaderboardData> getLeaderboard(LeaderboardMetric metric, {int limit = 50}) async {
    return LeaderboardData(
      metric: metric.slug,
      unit: metric == LeaderboardMetric.distance ? 'm' : 'm2',
      entries: const [],
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('IntvlApp renders Home Screen with INTVL branding',
      (WidgetTester tester) async {
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          healthRepositoryProvider.overrideWithValue(MockHealthRepository()),
          profileRepositoryProvider.overrideWithValue(MockProfileRepository()),
          historyRepositoryProvider.overrideWithValue(MockHistoryRepository()),
          leaderboardRepositoryProvider.overrideWithValue(MockLeaderboardRepository()),
          activityLocalDataSourceProvider.overrideWithValue(InMemoryActivityLocalDataSource()),
        ],
        child: const IntvlApp(),
      ),
    );

    // Initial render
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Verify branding and welcome
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            (widget).text.toPlainText().contains('INTVL'),
      ),
      findsOneWidget,
    );
    expect(find.text('TestRunner'), findsOneWidget);
    expect(find.text('TERRITORY VIEWPORT'), findsOneWidget);
    expect(find.text('Start Run / Walk'), findsOneWidget);

    // Verify bottom navigation items
    expect(find.text('Map'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Leaderboard'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    // Tap on History tab
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Activity History'), findsWidgets);

    // Tap on Leaderboard tab
    await tester.tap(find.text('Leaderboard'));
    await tester.pumpAndSettle();
    expect(find.text('Territory Leaderboards'), findsWidgets);

    // Tap on Profile tab
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Athlete Profile'), findsOneWidget);
    expect(find.text('TestRunner'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);
  });
}
