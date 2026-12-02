import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../providers/app_providers.dart';
import '../../data/models/player_model.dart';
import '../../data/models/player_stats_model.dart';

class PublicProfileData {
  final PlayerModel profile;
  final PlayerStatsModel stats;

  const PublicProfileData({
    required this.profile,
    required this.stats,
  });
}

final publicProfileProvider = FutureProvider.family
    .autoDispose<PublicProfileData, String>((ref, playerId) async {
  final repo = ref.watch(profileRepositoryProvider);
  final results = await Future.wait([
    repo.getPlayerProfile(playerId),
    repo.getPlayerStats(playerId),
  ]);

  return PublicProfileData(
    profile: results[0] as PlayerModel,
    stats: results[1] as PlayerStatsModel,
  );
});
