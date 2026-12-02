import 'package:intvl/core/constants/app_constants.dart';
import 'package:intvl/core/errors/app_exception.dart';
import 'package:intvl/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:intvl/features/profile/data/models/player_model.dart';
import 'package:intvl/features/profile/data/models/player_stats_model.dart';
import 'package:intvl/features/profile/data/models/update_profile_request.dart';
import 'package:intvl/features/profile/domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileRemoteDataSource _remoteDataSource;

  ProfileRepositoryImpl(this._remoteDataSource);

  @override
  Future<PlayerModel> getMyProfile() async {
    return await _remoteDataSource.getMyProfile();
  }

  @override
  Future<PlayerModel> updateProfile({
    required String displayName,
    String? avatarUrl,
  }) async {
    final trimmedName = displayName.trim();
    if (trimmedName.length < AppConstants.minDisplayNameLength ||
        trimmedName.length > AppConstants.maxDisplayNameLength) {
      throw const ValidationException(
        message: 'Display name must be between 1 and 40 characters.',
        code: 'validation_error',
      );
    }

    final trimmedAvatar = avatarUrl?.trim();
    final request = UpdateProfileRequest(
      displayName: trimmedName,
      avatarUrl: (trimmedAvatar != null && trimmedAvatar.isNotEmpty)
          ? trimmedAvatar
          : null,
    );

    return await _remoteDataSource.updateProfile(request);
  }

  @override
  Future<PlayerModel> getPlayerProfile(String playerId) async {
    return await _remoteDataSource.getPlayerProfile(playerId);
  }

  @override
  Future<PlayerStatsModel> getPlayerStats(String playerId) async {
    return await _remoteDataSource.getPlayerStats(playerId);
  }
}
