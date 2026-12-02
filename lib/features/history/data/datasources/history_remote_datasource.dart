import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../models/activity_history_response.dart';

abstract class HistoryRemoteDataSource {
  Future<ActivityHistoryResponse> getActivities({int limit = 20, String? cursor});
}

class HistoryRemoteDataSourceImpl implements HistoryRemoteDataSource {
  final ApiClient _apiClient;

  HistoryRemoteDataSourceImpl(this._apiClient);

  @override
  Future<ActivityHistoryResponse> getActivities({int limit = 20, String? cursor}) async {
    try {
      final queryParams = <String, dynamic>{
        'limit': limit,
        // ignore: use_null_aware_elements
        if (cursor != null) 'cursor': cursor,
      };

      final response = await _apiClient.get(
        ApiConstants.playerActivities,
        queryParameters: queryParams,
      );

      return ActivityHistoryResponse.fromJson(
        response.data as Map<String, dynamic>,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(message: 'Failed to fetch activity history: $e');
    }
  }
}
