import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/activity/domain/entities/activity.dart';
import 'package:intvl/features/history/data/models/activity_history_response.dart';
import 'package:intvl/features/history/domain/entities/activity_history_item.dart';
import 'package:intvl/features/history/domain/repositories/history_repository.dart';
import 'package:intvl/features/history/presentation/providers/history_provider.dart';
import 'package:intvl/features/profile/data/models/player_model.dart';
import 'package:intvl/features/profile/data/models/player_stats_model.dart';
import 'package:intvl/features/profile/domain/repositories/profile_repository.dart';
import 'package:intvl/features/profile/presentation/screens/profile_screen.dart';
import 'package:intvl/providers/app_providers.dart';

class MockProfileRepoWithStats implements ProfileRepository {
  @override
  Future<PlayerModel> getMyProfile() async => PlayerModel(
        playerId: 'p-1234567890abcdef',
        displayName: 'AeroAthlete',
        avatarUrl: null,
        createdAt: DateTime(2026, 1, 15),
      );

  @override
  Future<PlayerModel> updateProfile({required String displayName, String? avatarUrl}) async =>
      throw UnimplementedError();

  @override
  Future<PlayerModel> getPlayerProfile(String playerId) async => getMyProfile();

  @override
  Future<PlayerStatsModel> getPlayerStats(String playerId) async =>
      const PlayerStatsModel(
        playerId: 'p-1234567890abcdef',
        ownedAreaM2: 24500.0,
        coveredAreaM2: 45000.0,
        distanceM: 12500.0,
        territoryCount: 4,
      );
}

class MockHistoryRepoForProfile implements HistoryRepository {
  @override
  Future<ActivityHistoryResponse> getActivities({int limit = 20, String? cursor}) async {
    return ActivityHistoryResponse(
      items: [
        ActivityHistoryItem(
          activityId: 'act-1',
          activityType: ActivityType.run,
          status: 'finished',
          startedAt: DateTime(2026, 11, 15, 8, 0),
          finishedAt: DateTime(2026, 11, 15, 8, 30),
          distanceM: 5000.0,
          coveredAreaM2: 20000.0,
          areaClaimedM2: 12000.0,
        ),
        ActivityHistoryItem(
          activityId: 'act-2',
          activityType: ActivityType.walk,
          status: 'finished',
          startedAt: DateTime(2026, 11, 16, 17, 0),
          finishedAt: DateTime(2026, 11, 16, 17, 45),
          distanceM: 3500.0,
          coveredAreaM2: 15000.0,
          areaClaimedM2: 0.0,
        ),
      ],
    );
  }
}

void main() {
  testWidgets('ProfileScreen renders performance grid, trend chart, and activity overview', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileRepositoryProvider.overrideWithValue(MockProfileRepoWithStats()),
          historyRepositoryProvider.overrideWithValue(MockHistoryRepoForProfile()),
        ],
        child: const MaterialApp(
          home: ProfileScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify Identity
    expect(find.text('Athlete Profile'), findsOneWidget);
    expect(find.text('AeroAthlete'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);

    // Verify Lifetime Performance Section
    expect(find.text('LIFETIME PERFORMANCE'), findsOneWidget);
    expect(find.text('4 Zones Controlled'), findsOneWidget);
    expect(find.text('2.45 ha'), findsOneWidget); // 24,500 m2
    expect(find.text('4.50 ha'), findsOneWidget); // 45,000 m2
    expect(find.text('12.50 km'), findsOneWidget); // 12,500 m
    expect(find.text('CONQUEST RATE'), findsOneWidget);

    // Verify Progress Visualization Card
    expect(find.text('ACTIVITY TRENDS'), findsOneWidget);
    expect(find.text('Recent Performance'), findsOneWidget);
    expect(find.text('Distance'), findsOneWidget);
    expect(find.text('Land Claimed'), findsOneWidget);

    // Switch metric to Land Claimed on Chart
    await tester.tap(find.text('Land Claimed'));
    await tester.pumpAndSettle();
    expect(find.text('MAX CLAIM'), findsOneWidget);

    // Verify Activity History Overview Card
    expect(find.text('ACTIVITY HISTORY OVERVIEW'), findsOneWidget);
    expect(find.text('COMPLETED'), findsOneWidget);
    expect(find.text('CAPTURED'), findsOneWidget);
    expect(find.text('PATH ONLY'), findsOneWidget);
    expect(find.text('ABANDONED'), findsOneWidget);

    // Verify Account Details
    expect(find.text('Account Information'), findsOneWidget);
    expect(find.text('Active Athlete'), findsOneWidget);
  });
}
