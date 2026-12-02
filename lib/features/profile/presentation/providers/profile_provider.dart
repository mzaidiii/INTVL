import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intvl/features/profile/data/models/player_model.dart';
import 'package:intvl/features/profile/domain/repositories/profile_repository.dart';
import 'package:intvl/providers/app_providers.dart';

class ProfileNotifier extends StateNotifier<AsyncValue<PlayerModel>> {
  final ProfileRepository _repository;

  ProfileNotifier(this._repository) : super(const AsyncValue.loading()) {
    fetchProfile();
  }

  Future<void> fetchProfile() async {
    state = const AsyncValue.loading();
    try {
      final profile = await _repository.getMyProfile();
      state = AsyncValue.data(profile);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<PlayerModel> updateProfile({
    required String displayName,
    String? avatarUrl,
  }) async {
    final currentProfile = state.valueOrNull;
    try {
      final updated = await _repository.updateProfile(
        displayName: displayName,
        avatarUrl: avatarUrl,
      );
      state = AsyncValue.data(updated);
      return updated;
    } catch (e, stack) {
      if (currentProfile != null) {
        state = AsyncValue.data(currentProfile);
      } else {
        state = AsyncValue.error(e, stack);
      }
      rethrow;
    }
  }
}

final profileProvider =
    StateNotifierProvider<ProfileNotifier, AsyncValue<PlayerModel>>((ref) {
  final repository = ref.watch(profileRepositoryProvider);
  return ProfileNotifier(repository);
});
