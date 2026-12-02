import '../../domain/entities/leaderboard_entry.dart';
import '../../domain/repositories/leaderboard_repository.dart';
import '../datasources/leaderboard_remote_datasource.dart';

class LeaderboardRepositoryImpl implements LeaderboardRepository {
  final LeaderboardRemoteDataSource _remoteDataSource;

  LeaderboardRepositoryImpl(this._remoteDataSource);

  @override
  Future<LeaderboardData> getLeaderboard(LeaderboardMetric metric, {int limit = 50}) async {
    final response = await _remoteDataSource.getLeaderboard(metric.slug, limit: limit);
    return response.toEntity();
  }
}
