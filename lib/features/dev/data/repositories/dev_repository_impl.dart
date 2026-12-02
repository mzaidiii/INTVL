import '../../domain/repositories/dev_repository.dart';
import '../datasources/dev_remote_datasource.dart';
import '../models/dev_test_user_model.dart';

class DevRepositoryImpl implements DevRepository {
  final DevRemoteDataSource _remoteDataSource;

  DevRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<DevTestUserModel>> getTestUsers() {
    return _remoteDataSource.getTestUsers();
  }

  @override
  Future<Map<String, dynamic>> claimShape({
    required String player,
    required String shape,
    required double lat,
    required double lng,
    required double sizeM,
    String activityType = 'walk',
  }) {
    return _remoteDataSource.claimShape(
      player: player,
      shape: shape,
      lat: lat,
      lng: lng,
      sizeM: sizeM,
      activityType: activityType,
    );
  }

  @override
  Future<Map<String, dynamic>> runScenario({
    required String scenarioName,
    required double lat,
    required double lng,
    required double sizeM,
  }) {
    return _remoteDataSource.runScenario(
      scenarioName: scenarioName,
      lat: lat,
      lng: lng,
      sizeM: sizeM,
    );
  }

  @override
  Future<void> resetMap({String scope = 'all'}) {
    return _remoteDataSource.resetMap(scope: scope);
  }
}
