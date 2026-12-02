import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../models/leaderboard_response.dart';

abstract class LeaderboardRemoteDataSource {
  Future<LeaderboardResponseModel> getLeaderboard(String metric, {int limit = 50});
}

class LeaderboardRemoteDataSourceImpl implements LeaderboardRemoteDataSource {
  final ApiClient _apiClient;

  LeaderboardRemoteDataSourceImpl(this._apiClient);

  @override
  Future<LeaderboardResponseModel> getLeaderboard(String metric, {int limit = 50}) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.leaderboard(metric),
        queryParameters: {'limit': limit},
      );

      return LeaderboardResponseModel.fromJson(
        response.data as Map<String, dynamic>,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(message: 'Failed to fetch leaderboard: $e');
    }
  }
}
