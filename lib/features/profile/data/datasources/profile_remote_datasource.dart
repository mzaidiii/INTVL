import 'package:intvl/core/constants/api_constants.dart';
import 'package:intvl/core/network/api_client.dart';
import 'package:intvl/features/profile/data/models/player_model.dart';
import 'package:intvl/features/profile/data/models/player_stats_model.dart';
import 'package:intvl/features/profile/data/models/update_profile_request.dart';

abstract class ProfileRemoteDataSource {
  Future<PlayerModel> getMyProfile();
  Future<PlayerModel> updateProfile(UpdateProfileRequest request);
  Future<PlayerModel> getPlayerProfile(String playerId);
  Future<PlayerStatsModel> getPlayerStats(String playerId);
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  final ApiClient _apiClient;

  ProfileRemoteDataSourceImpl(this._apiClient);

  @override
  Future<PlayerModel> getMyProfile() async {
    final response = await _apiClient.get(ApiConstants.playerMe);
    return PlayerModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<PlayerModel> updateProfile(UpdateProfileRequest request) async {
    final response = await _apiClient.patch(
      ApiConstants.playerMe,
      data: request.toJson(),
    );
    return PlayerModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<PlayerModel> getPlayerProfile(String playerId) async {
    final response = await _apiClient.get(ApiConstants.playerProfile(playerId));
    return PlayerModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<PlayerStatsModel> getPlayerStats(String playerId) async {
    final response = await _apiClient.get(ApiConstants.playerStats(playerId));
    return PlayerStatsModel.fromJson(response.data as Map<String, dynamic>);
  }
}
