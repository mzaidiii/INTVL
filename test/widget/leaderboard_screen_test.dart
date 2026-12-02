import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/leaderboard/domain/entities/leaderboard_entry.dart';
import 'package:intvl/features/leaderboard/domain/repositories/leaderboard_repository.dart';
import 'package:intvl/features/leaderboard/presentation/providers/leaderboard_provider.dart';
import 'package:intvl/features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'package:intvl/features/profile/data/models/player_model.dart';
import 'package:intvl/features/profile/data/models/player_stats_model.dart';
import 'package:intvl/features/profile/domain/repositories/profile_repository.dart';
import 'package:intvl/providers/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockProfileRepo implements ProfileRepository {
  @override
  Future<PlayerModel> getMyProfile() async => PlayerModel(
        playerId: 'p-me',
        displayName: 'TestAthlete',
        createdAt: DateTime(2026, 11, 1),
      );

  @override
  Future<PlayerModel> updateProfile({required String displayName, String? avatarUrl}) async =>
      throw UnimplementedError();

  @override
  Future<PlayerModel> getPlayerProfile(String playerId) async => getMyProfile();

  @override
  Future<PlayerStatsModel> getPlayerStats(String playerId) async =>
      const PlayerStatsModel(
        playerId: 'p-me',
        ownedAreaM2: 120000.0,
        coveredAreaM2: 250000.0,
        distanceM: 45000.0,
        territoryCount: 5,
      );
}

class TestLeaderboardRepo implements LeaderboardRepository {
  @override
  Future<LeaderboardData> getLeaderboard(LeaderboardMetric metric, {int limit = 50}) async {
    return LeaderboardData(
      metric: metric.slug,
      unit: metric == LeaderboardMetric.distance ? 'm' : 'm2',
      entries: const [
        LeaderboardEntry(
          rank: 1,
          playerId: 'p-gold',
          playerName: 'EliteRunner',
          value: 450000.0,
        ),
        LeaderboardEntry(
          rank: 2,
          playerId: 'p-me',
          playerName: 'TestAthlete',
          value: 120000.0,
        ),
      ],
      me: const LeaderboardPersonalRank(
        rank: 2,
        value: 120000.0,
      ),
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('LeaderboardScreen renders metric tabs, personal card, and rankings', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileRepositoryProvider.overrideWithValue(MockProfileRepo()),
          leaderboardRepositoryProvider.overrideWithValue(TestLeaderboardRepo()),
        ],
        child: const MaterialApp(
          home: LeaderboardScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Territory Leaderboards'), findsOneWidget);
    expect(find.text('Area Owned'), findsOneWidget);
    expect(find.text('Covered'), findsOneWidget);
    expect(find.text('Distance'), findsOneWidget);

    // Personal Standing Card
    expect(find.text('YOUR STANDING'), findsOneWidget);
    expect(find.text('#2'), findsOneWidget);

    // Global Rankings list
    expect(find.text('GLOBAL RANKINGS'), findsOneWidget);
    expect(find.text('EliteRunner'), findsOneWidget);
    expect(find.text('TestAthlete'), findsNWidgets(2)); // Personal card + Ranked entry
    expect(find.text('YOU'), findsOneWidget);
  });
}
