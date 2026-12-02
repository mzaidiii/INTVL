import '../../data/models/dev_test_user_model.dart';

abstract class DevRepository {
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
