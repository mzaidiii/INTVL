import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intvl/features/health/data/models/health_model.dart';
import 'package:intvl/features/health/domain/repositories/health_repository.dart';
import 'package:intvl/providers/app_providers.dart';

class HealthNotifier extends StateNotifier<AsyncValue<HealthModel>> {
  final HealthRepository _repository;

  HealthNotifier(this._repository) : super(const AsyncValue.loading()) {
    checkHealth();
  }

  Future<void> checkHealth() async {
    state = const AsyncValue.loading();
    try {
      final health = await _repository.checkHealth();
      state = AsyncValue.data(health);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
}

final healthProvider =
    StateNotifierProvider<HealthNotifier, AsyncValue<HealthModel>>((ref) {
  final repository = ref.watch(healthRepositoryProvider);
  return HealthNotifier(repository);
});
