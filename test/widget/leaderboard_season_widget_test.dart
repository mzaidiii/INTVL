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

class MockProfileForLeaderboard implements ProfileRepository {
  @override
  Future<PlayerModel> getMyProfile() async => PlayerModel(
        playerId: 'p-me',
        displayName: 'MyUser',
        createdAt: DateTime(2026, 1, 1),
      );

  @override
  Future<PlayerModel> updateProfile({required String displayName, String? avatarUrl}) async =>
      throw UnimplementedError();

  @override
  Future<PlayerModel> getPlayerProfile(String playerId) async => getMyProfile();

  @override
  Future<PlayerStatsModel> getPlayerStats(String playerId) async =>
      const PlayerStatsModel(playerId: 'p-me');
}

class MockLeaderboardRepoWithSeasons implements LeaderboardRepository {
  @override
  Future<LeaderboardData> getLeaderboard(LeaderboardMetric metric, {int limit = 50}) async {
    return LeaderboardData(
      metric: metric.slug,
      unit: metric == LeaderboardMetric.distance ? 'm' : 'm2',
      entries: [
        const LeaderboardEntry(
          rank: 1,
          playerId: 'p-top',
          playerName: 'TopScorer',
          value: 500000.0,
        ),
        const LeaderboardEntry(
          rank: 2,
          playerId: 'p-me',
          playerName: 'MyUser',
          value: 200000.0,
        ),
      ],
      me: const LeaderboardPersonalRank(
        rank: 2,
        value: 200000.0,
      ),
    );
  }
}

void main() {
  testWidgets('LeaderboardScreen renders Season Banner and opens season info dialog', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileRepositoryProvider.overrideWithValue(MockProfileForLeaderboard()),
          leaderboardRepositoryProvider.overrideWithValue(MockLeaderboardRepoWithSeasons()),
        ],
        child: const MaterialApp(
          home: LeaderboardScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify Season / Lifetime Banner
    expect(find.text('LIFETIME COMPETITION'), findsOneWidget);
    expect(find.text('CONTINUOUS'), findsOneWidget);
    expect(find.text('All-Time Rankings Active'), findsOneWidget);

    // Tap Season Info Icon
    final infoButton = find.byTooltip('Season Info');
    expect(infoButton, findsOneWidget);
    await tester.tap(infoButton);
    await tester.pumpAndSettle();

    // Verify Season Info Dialog
    expect(find.text('Got it'), findsOneWidget);
    expect(find.textContaining('not currently supported by the backend API'), findsOneWidget);

    // Dismiss dialog
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    // Verify Personal Standing
    expect(find.text('YOUR STANDING'), findsOneWidget);
    expect(find.text('#2'), findsOneWidget);
    expect(find.text('YOU'), findsOneWidget);
  });
}
