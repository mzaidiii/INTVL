import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/leaderboard/domain/entities/leaderboard_entry.dart';
import 'package:intvl/features/leaderboard/domain/repositories/leaderboard_repository.dart';
import 'package:intvl/features/leaderboard/presentation/providers/leaderboard_provider.dart';

class CountingLeaderboardRepo implements LeaderboardRepository {
  final Map<LeaderboardMetric, int> callCounts = {
    LeaderboardMetric.areaOwned: 0,
    LeaderboardMetric.areaCovered: 0,
    LeaderboardMetric.distance: 0,
  };

  bool shouldThrow = false;

  @override
  Future<LeaderboardData> getLeaderboard(LeaderboardMetric metric, {int limit = 50}) async {
    callCounts[metric] = (callCounts[metric] ?? 0) + 1;

    if (shouldThrow) {
      throw Exception('Leaderboard server busy');
    }

    return LeaderboardData(
      metric: metric.slug,
      unit: metric == LeaderboardMetric.distance ? 'm' : 'm2',
      entries: [
        LeaderboardEntry(
          rank: 1,
          playerId: 'top-1',
          playerName: 'TopRunner',
          value: 100000.0,
        ),
      ],
      me: const LeaderboardPersonalRank(
        rank: 42,
        value: 15400.0,
      ),
    );
  }
}

void main() {
  group('LeaderboardNotifier Caching & Switching Tests', () {
    test('Caches metrics and prevents duplicate network requests on switching', () async {
      final repo = CountingLeaderboardRepo();
      final notifier = LeaderboardNotifier(repo);

      // Initial construction triggers fetch for areaOwned
      await Future.delayed(const Duration(milliseconds: 20));

      expect(notifier.state.selectedMetric, LeaderboardMetric.areaOwned);
      expect(notifier.state.hasCurrentData, isTrue);
      expect(repo.callCounts[LeaderboardMetric.areaOwned], 1);

      // Switch to distance
      await notifier.setMetric(LeaderboardMetric.distance);
      expect(notifier.state.selectedMetric, LeaderboardMetric.distance);
      expect(notifier.state.hasCurrentData, isTrue);
      expect(repo.callCounts[LeaderboardMetric.distance], 1);

      // Switch back to areaOwned: should read directly from cache without incrementing calls!
      await notifier.setMetric(LeaderboardMetric.areaOwned);
      expect(notifier.state.selectedMetric, LeaderboardMetric.areaOwned);
      expect(repo.callCounts[LeaderboardMetric.areaOwned], 1); // Still 1! No duplicate request!

      // Personal standing outside top 50 is preserved
      expect(notifier.state.currentData?.me?.rank, 42);
      expect(notifier.state.currentData?.me?.value, 15400.0);
    });

    test('Preserves cached data on refresh failure', () async {
      final repo = CountingLeaderboardRepo();
      final notifier = LeaderboardNotifier(repo);
      await Future.delayed(const Duration(milliseconds: 20));

      expect(notifier.state.hasCurrentData, isTrue);
      final initialEntries = notifier.state.currentData?.entries;

      // Fail next refresh
      repo.shouldThrow = true;
      await notifier.refreshCurrent();

      // State reports error but keeps previously loaded entries
      expect(notifier.state.errorMessage, isNotNull);
      expect(notifier.state.currentData?.entries, equals(initialEntries));
      expect(notifier.state.hasCurrentData, isTrue);
    });
  });
}
