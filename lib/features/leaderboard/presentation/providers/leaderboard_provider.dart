import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../providers/app_providers.dart';
import '../../data/datasources/leaderboard_remote_datasource.dart';
import '../../data/repositories/leaderboard_repository_impl.dart';
import '../../domain/entities/leaderboard_entry.dart';
import '../../domain/repositories/leaderboard_repository.dart';

final leaderboardRemoteDataSourceProvider = Provider<LeaderboardRemoteDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return LeaderboardRemoteDataSourceImpl(apiClient);
});

final leaderboardRepositoryProvider = Provider<LeaderboardRepository>((ref) {
  final remote = ref.watch(leaderboardRemoteDataSourceProvider);
  return LeaderboardRepositoryImpl(remote);
});

final selectedLeaderboardMetricProvider =
    StateProvider<LeaderboardMetric>((ref) => LeaderboardMetric.areaOwned);

class LeaderboardState {
  final LeaderboardMetric selectedMetric;
  final Map<LeaderboardMetric, LeaderboardData> cache;
  final Set<LeaderboardMetric> loadingMetrics;
  final bool isRefreshing;
  final String? errorMessage;

  const LeaderboardState({
    this.selectedMetric = LeaderboardMetric.areaOwned,
    this.cache = const {},
    this.loadingMetrics = const {},
    this.isRefreshing = false,
    this.errorMessage,
  });

  LeaderboardData? get currentData => cache[selectedMetric];
  bool get isCurrentLoading => loadingMetrics.contains(selectedMetric);
  bool get hasCurrentData => cache.containsKey(selectedMetric);

  LeaderboardState copyWith({
    LeaderboardMetric? selectedMetric,
    Map<LeaderboardMetric, LeaderboardData>? cache,
    Set<LeaderboardMetric>? loadingMetrics,
    bool? isRefreshing,
    String? errorMessage,
    bool clearError = false,
  }) {
    return LeaderboardState(
      selectedMetric: selectedMetric ?? this.selectedMetric,
      cache: cache ?? this.cache,
      loadingMetrics: loadingMetrics ?? this.loadingMetrics,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class LeaderboardNotifier extends StateNotifier<LeaderboardState> {
  final LeaderboardRepository _repository;

  LeaderboardNotifier(this._repository) : super(const LeaderboardState()) {
    fetchMetric(LeaderboardMetric.areaOwned);
  }

  Future<void> setMetric(LeaderboardMetric metric) async {
    if (state.selectedMetric == metric) return;

    state = state.copyWith(selectedMetric: metric, clearError: true);

    // If not cached yet, fetch it
    if (!state.cache.containsKey(metric)) {
      await fetchMetric(metric);
    }
  }

  Future<void> fetchMetric(LeaderboardMetric metric) async {
    if (state.loadingMetrics.contains(metric)) return;

    final updatedLoading = Set<LeaderboardMetric>.from(state.loadingMetrics)..add(metric);
    state = state.copyWith(loadingMetrics: updatedLoading, clearError: true);

    try {
      final data = await _repository.getLeaderboard(metric);
      final newCache = Map<LeaderboardMetric, LeaderboardData>.from(state.cache)..[metric] = data;
      final newLoading = Set<LeaderboardMetric>.from(state.loadingMetrics)..remove(metric);

      state = state.copyWith(
        cache: newCache,
        loadingMetrics: newLoading,
        clearError: true,
      );
    } catch (e) {
      final newLoading = Set<LeaderboardMetric>.from(state.loadingMetrics)..remove(metric);
      state = state.copyWith(
        loadingMetrics: newLoading,
        errorMessage: e.toString().replaceFirst('AppException: ', ''),
      );
    }
  }

  Future<void> refreshCurrent() async {
    state = state.copyWith(isRefreshing: true, clearError: true);
    try {
      final data = await _repository.getLeaderboard(state.selectedMetric);
      final newCache = Map<LeaderboardMetric, LeaderboardData>.from(state.cache)
        ..[state.selectedMetric] = data;
      state = state.copyWith(
        cache: newCache,
        isRefreshing: false,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        isRefreshing: false,
        errorMessage: e.toString().replaceFirst('AppException: ', ''),
      );
    }
  }

  Future<void> invalidateAndRefreshAll() async {
    state = state.copyWith(isRefreshing: true, clearError: true);
    try {
      final data = await _repository.getLeaderboard(state.selectedMetric);
      final newCache = <LeaderboardMetric, LeaderboardData>{state.selectedMetric: data};
      state = state.copyWith(
        cache: newCache,
        isRefreshing: false,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        isRefreshing: false,
        errorMessage: e.toString().replaceFirst('AppException: ', ''),
      );
    }
  }
}

final leaderboardNotifierProvider =
    StateNotifierProvider<LeaderboardNotifier, LeaderboardState>((ref) {
  final repository = ref.watch(leaderboardRepositoryProvider);
  return LeaderboardNotifier(repository);
});

// Legacy and convenience family provider for compatibility
final leaderboardDataProvider =
    FutureProvider.family<LeaderboardData, LeaderboardMetric>((ref, metric) async {
  final repository = ref.watch(leaderboardRepositoryProvider);
  return repository.getLeaderboard(metric);
});
