import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../models/dev_test_user_model.dart';

abstract class DevRemoteDataSource {
  Future<List<DevTestUserModel>> getTestUsers();

  Future<Map<String, dynamic>> claimShape({
    required String player,
    required String shape,
    required double lat,
    required double lng,
    required double sizeM,
    String activityType = 'walk',
  });

  Future<Map<String, dynamic>> runScenario({
    required String scenarioName,
    required double lat,
    required double lng,
    required double sizeM,
  });

  Future<void> resetMap({String scope = 'all'});
}

class DevRemoteDataSourceImpl implements DevRemoteDataSource {
  final ApiClient _apiClient;

  DevRemoteDataSourceImpl(this._apiClient);

  @override
  Future<List<DevTestUserModel>> getTestUsers() async {
    try {
      final response = await _apiClient.get(ApiConstants.devTestUsers);
      final data = response.data;
      if (data is List) {
        return data
            .map((e) => DevTestUserModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (data is Map<String, dynamic> && data['users'] is List) {
        return (data['users'] as List)
            .map((e) => DevTestUserModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(message: 'Failed to load dev test users: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> claimShape({
    required String player,
    required String shape,
    required double lat,
    required double lng,
    required double sizeM,
    String activityType = 'walk',
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.devClaimShape,
        data: {
          'player': player,
          'activity_type': activityType,
          'shape': shape,
          'center': {'lat': lat, 'lng': lng},
          'size_m': sizeM,
        },
      );
      return (response.data as Map<String, dynamic>?) ?? {};
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(message: 'Failed to claim synthetic shape: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> runScenario({
    required String scenarioName,
    required double lat,
    required double lng,
    required double sizeM,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.devScenario(scenarioName),
        data: {
          'center': {'lat': lat, 'lng': lng},
          'size_m': sizeM,
        },
      );
      return (response.data as Map<String, dynamic>?) ?? {};
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(message: 'Failed to run scenario "$scenarioName": $e');
    }
  }

  @override
  Future<void> resetMap({String scope = 'all'}) async {
    try {
      await _apiClient.post(
        ApiConstants.devReset,
        data: {'scope': scope},
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(message: 'Failed to reset map data: $e');
    }
  }
}
