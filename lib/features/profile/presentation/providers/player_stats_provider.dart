import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../providers/app_providers.dart';
import '../../data/models/player_stats_model.dart';
import '../../domain/repositories/profile_repository.dart';
import 'profile_provider.dart';

class PlayerStatsNotifier extends StateNotifier<AsyncValue<PlayerStatsModel>> {
  final ProfileRepository _repository;
  final Ref _ref;

  PlayerStatsNotifier(this._repository, this._ref)
      : super(const AsyncValue.loading()) {
    fetchStats();
  }

  Future<void> fetchStats({bool forceRefresh = false}) async {
    final profile = _ref.read(profileProvider).valueOrNull;
    if (profile == null || profile.playerId.isEmpty) {
      // Profile not yet loaded; wait for it
      return;
    }

    if (!forceRefresh && state.valueOrNull == null) {
      state = const AsyncValue.loading();
    }

    try {
      final stats = await _repository.getPlayerStats(profile.playerId);
      state = AsyncValue.data(stats);
    } catch (e, stack) {
      // Do not overwrite previous data on background sync error
      if (state.valueOrNull == null) {
        state = AsyncValue.error(e, stack);
      }
    }
  }

  Future<void> forceRefresh() async {
    await fetchStats(forceRefresh: true);
  }

  void reset() {
    state = const AsyncValue.loading();
  }

  void updateWithClaim({
    required double additionalAreaM2,
    required double additionalCoveredM2,
    required double additionalDistanceM,
  }) {
    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncValue.data(
        current.copyWith(
          ownedAreaM2: current.ownedAreaM2 + additionalAreaM2,
          coveredAreaM2: current.coveredAreaM2 + additionalCoveredM2,
          distanceM: current.distanceM + additionalDistanceM,
          territoryCount: additionalAreaM2 > 0
              ? current.territoryCount + 1
              : current.territoryCount,
        ),
      );
    }
    // And also trigger full remote fetch to guarantee server consistency
    fetchStats();
  }
}

final playerStatsProvider =
    StateNotifierProvider<PlayerStatsNotifier, AsyncValue<PlayerStatsModel>>((ref) {
  final repository = ref.watch(profileRepositoryProvider);
  final notifier = PlayerStatsNotifier(repository, ref);

  // Re-fetch when profile changes (e.g. after switching dev player)
  ref.listen(profileProvider, (previous, next) {
    final prevId = previous?.valueOrNull?.playerId;
    final nextId = next.valueOrNull?.playerId;
    if (nextId != null) {
      if (prevId != null && prevId != nextId) {
        notifier.reset();
      }
      notifier.fetchStats(forceRefresh: true);
    } else if (next.isLoading) {
      notifier.reset();
    }
  });

  return notifier;
});
