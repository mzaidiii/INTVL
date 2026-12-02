import 'package:intvl/core/constants/api_constants.dart';
import 'package:intvl/core/network/api_client.dart';
import 'package:intvl/features/health/data/models/health_model.dart';

abstract class HealthRemoteDataSource {
  Future<HealthModel> getHealth();
}

class HealthRemoteDataSourceImpl implements HealthRemoteDataSource {
  final ApiClient _apiClient;

  HealthRemoteDataSourceImpl(this._apiClient);

  @override
  Future<HealthModel> getHealth() async {
    final response = await _apiClient.get(ApiConstants.health);
    return HealthModel.fromJson(response.data as Map<String, dynamic>);
  }
}
