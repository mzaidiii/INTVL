import '../entities/leaderboard_entry.dart';

abstract class LeaderboardRepository {
  Future<LeaderboardData> getLeaderboard(LeaderboardMetric metric, {int limit = 50});
}
