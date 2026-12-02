import 'package:intvl/features/profile/data/models/player_model.dart';
import 'package:intvl/features/profile/data/models/player_stats_model.dart';

abstract class ProfileRepository {
  Future<PlayerModel> getMyProfile();
  Future<PlayerModel> updateProfile({
    required String displayName,
    String? avatarUrl,
  });
  Future<PlayerModel> getPlayerProfile(String playerId);
  Future<PlayerStatsModel> getPlayerStats(String playerId);
}
