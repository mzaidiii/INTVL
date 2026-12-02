import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/profile/data/models/player_model.dart';
import 'package:intvl/features/profile/data/models/player_stats_model.dart';
import 'package:intvl/features/profile/domain/repositories/profile_repository.dart';
import 'package:intvl/features/profile/presentation/providers/player_stats_provider.dart';
import 'package:intvl/features/profile/presentation/providers/profile_provider.dart';
import 'package:intvl/providers/app_providers.dart';

class MockProfileRepoForStats implements ProfileRepository {
  PlayerStatsModel statsToReturn;
  bool shouldThrow = false;

  MockProfileRepoForStats(this.statsToReturn);

  @override
  Future<PlayerModel> getMyProfile() async => PlayerModel(
        playerId: 'p-auth-123',
        displayName: 'ChampionRunner',
        createdAt: DateTime(2026, 1, 1),
      );

  @override
  Future<PlayerModel> updateProfile({required String displayName, String? avatarUrl}) async =>
      throw UnimplementedError();

  @override
  Future<PlayerModel> getPlayerProfile(String playerId) async => getMyProfile();

  @override
  Future<PlayerStatsModel> getPlayerStats(String playerId) async {
    if (shouldThrow) throw Exception('Network timeout');
    return statsToReturn;
  }
}

void main() {
  group('PlayerStatsModel Tests', () {
    test('Correctly parses JSON and formats square meters, hectares, and kilometers', () {
      final json = {
        'player_id': 'p-auth-123',
        'owned_area_m2': 15420.5,
        'covered_area_m2': 28940.0,
        'distance_m': 8450.2,
        'territory_count': 3,
      };

      final model = PlayerStatsModel.fromJson(json);

      expect(model.playerId, 'p-auth-123');
      expect(model.ownedAreaM2, 15420.5);
      expect(model.formattedOwnedArea, '1.54 ha');
      expect(model.formattedCoveredArea, '2.89 ha');
      expect(model.formattedDistance, '8.45 km');
      expect(model.territoryCount, 3);
      expect(model.hasTerritories, isTrue);
      expect(model.distanceKm, closeTo(8.45, 0.01));
    });

    test('Formats large areas in square kilometers and small areas in square meters', () {
      const small = PlayerStatsModel(
        playerId: 'p-1',
        ownedAreaM2: 850.0,
        distanceM: 450.0,
      );
      expect(small.formattedOwnedArea, '850 m²');
      expect(small.formattedDistance, '450 m');
      expect(small.hasTerritories, isFalse);

      const massive = PlayerStatsModel(
        playerId: 'p-2',
        ownedAreaM2: 2500000.0,
        distanceM: 12000.0,
        territoryCount: 15,
      );
      expect(massive.formattedOwnedArea, '2.50 km²');
      expect(massive.formattedDistance, '12.00 km');
      expect(massive.hasTerritories, isTrue);
    });
  });

  group('PlayerStatsNotifier Provider Tests', () {
    test('Fetches stats on initialization and updates state with claim', () async {
      final initialStats = const PlayerStatsModel(
        playerId: 'p-auth-123',
        ownedAreaM2: 10000.0,
        coveredAreaM2: 20000.0,
        distanceM: 5000.0,
        territoryCount: 2,
      );

      final mockRepo = MockProfileRepoForStats(initialStats);

      final container = ProviderContainer(
        overrides: [
          profileRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      // Wait for profile to load
      await container.read(profileProvider.notifier).fetchProfile();
      // Wait for player stats to load
      await container.read(playerStatsProvider.notifier).fetchStats();

      final state = container.read(playerStatsProvider);
      expect(state.hasValue, isTrue);
      expect(state.value?.ownedAreaM2, 10000.0);
      expect(state.value?.territoryCount, 2);

      // Optimistically update with a new captured loop
      mockRepo.statsToReturn = const PlayerStatsModel(
        playerId: 'p-auth-123',
        ownedAreaM2: 15000.0,
        coveredAreaM2: 28000.0,
        distanceM: 7500.0,
        territoryCount: 3,
      );

      container.read(playerStatsProvider.notifier).updateWithClaim(
            additionalAreaM2: 5000.0,
            additionalCoveredM2: 8000.0,
            additionalDistanceM: 2500.0,
          );

      final updatedState = container.read(playerStatsProvider);
      expect(updatedState.value?.ownedAreaM2, 15000.0);
      expect(updatedState.value?.territoryCount, 3);
      expect(updatedState.value?.formattedDistance, '7.50 km');
    });

    test('Preserves existing data on background sync error', () async {
      final initialStats = const PlayerStatsModel(
        playerId: 'p-auth-123',
        ownedAreaM2: 8000.0,
        distanceM: 4000.0,
      );

      final mockRepo = MockProfileRepoForStats(initialStats);
      final container = ProviderContainer(
        overrides: [
          profileRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      await container.read(profileProvider.notifier).fetchProfile();
      await container.read(playerStatsProvider.notifier).fetchStats();

      expect(container.read(playerStatsProvider).value?.ownedAreaM2, 8000.0);

      // Simulate network error on subsequent background fetch
      mockRepo.shouldThrow = true;
      await container.read(playerStatsProvider.notifier).fetchStats(forceRefresh: true);

      // Data is preserved despite error
      expect(container.read(playerStatsProvider).value?.ownedAreaM2, 8000.0);
    });
  });
}
