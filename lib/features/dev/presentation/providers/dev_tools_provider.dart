import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/mapbox_config.dart';
import '../../../../providers/app_providers.dart';
import '../../../history/presentation/providers/history_provider.dart';
import '../../../leaderboard/presentation/providers/leaderboard_provider.dart';
import '../../../map/presentation/providers/location_provider.dart';
import '../../../map/presentation/providers/map_provider.dart';
import '../../../profile/presentation/providers/player_stats_provider.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../data/datasources/dev_remote_datasource.dart';
import '../../data/models/dev_test_user_model.dart';
import '../../data/repositories/dev_repository_impl.dart';
import '../../domain/repositories/dev_repository.dart';

final devRemoteDataSourceProvider = Provider<DevRemoteDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return DevRemoteDataSourceImpl(apiClient);
});

final devRepositoryProvider = Provider<DevRepository>((ref) {
  final ds = ref.watch(devRemoteDataSourceProvider);
  return DevRepositoryImpl(ds);
});

class DevToolsState {
  final bool isLoading;
  final List<DevTestUserModel> testUsers;
  final String? lastActionMessage;
  final String? errorMessage;

  const DevToolsState({
    this.isLoading = false,
    this.testUsers = const [],
    this.lastActionMessage,
    this.errorMessage,
  });

  DevToolsState copyWith({
    bool? isLoading,
    List<DevTestUserModel>? testUsers,
    String? lastActionMessage,
    String? errorMessage,
    bool clearMessages = false,
  }) {
    return DevToolsState(
      isLoading: isLoading ?? this.isLoading,
      testUsers: testUsers ?? this.testUsers,
      lastActionMessage: clearMessages
          ? null
          : (lastActionMessage ?? this.lastActionMessage),
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final devToolsProvider =
    StateNotifierProvider<DevToolsNotifier, DevToolsState>((ref) {
  return DevToolsNotifier(
    ref.watch(devRepositoryProvider),
    ref,
  );
});

class DevToolsNotifier extends StateNotifier<DevToolsState> {
  final DevRepository _repository;
  final Ref _ref;

  DevToolsNotifier(this._repository, this._ref) : super(const DevToolsState());

  (double, double) _resolveCenter() {
    final pos = _ref.read(locationProvider).currentPosition;
    if (pos != null) {
      return (pos.latitude, pos.longitude);
    }
    final bounds = _ref.read(mapProvider).currentBounds;
    if (bounds != null) {
      return (
        (bounds.minLat + bounds.maxLat) / 2,
        (bounds.minLng + bounds.maxLng) / 2,
      );
    }
    return (MapboxConfig.defaultLatitude, MapboxConfig.defaultLongitude);
  }

  Future<void> _refreshWorldState() async {
    final bounds = _ref.read(mapProvider).currentBounds;
    if (bounds != null) {
      await _ref.read(mapProvider.notifier).fetchViewportTerritories(
            bounds,
            _ref.read(mapProvider).currentZoom,
            force: true,
          );
    }
    _ref.read(profileProvider.notifier).fetchProfile();
    _ref.read(playerStatsProvider.notifier).fetchStats();
    _ref.read(historyProvider.notifier).refresh();
    _ref.read(leaderboardNotifierProvider.notifier).invalidateAndRefreshAll();
  }

  Future<void> loadTestUsers() async {
    state = state.copyWith(isLoading: true, clearMessages: true);
    try {
      final users = await _repository.getTestUsers();
      state = state.copyWith(isLoading: false, testUsers: users);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('AppException: ', ''),
      );
    }
  }

  Future<void> claimShape({
    required String player,
    required String shape,
    double sizeM = 100,
  }) async {
    state = state.copyWith(isLoading: true, clearMessages: true);
    try {
      final (lat, lng) = _resolveCenter();
      await _repository.claimShape(
        player: player,
        shape: shape,
        lat: lat,
        lng: lng,
        sizeM: sizeM,
      );
      await _refreshWorldState();
      state = state.copyWith(
        isLoading: false,
        lastActionMessage: 'Claimed $shape (${sizeM.toInt()}m) for $player!',
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('AppException: ', ''),
      );
    }
  }

  Future<void> runScenario(String scenarioName, {double sizeM = 80}) async {
    state = state.copyWith(isLoading: true, clearMessages: true);
    try {
      final (lat, lng) = _resolveCenter();
      await _repository.runScenario(
        scenarioName: scenarioName,
        lat: lat,
        lng: lng,
        sizeM: sizeM,
      );
      await _refreshWorldState();
      state = state.copyWith(
        isLoading: false,
        lastActionMessage: 'Executed scenario "$scenarioName"!',
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('AppException: ', ''),
      );
    }
  }

  Future<void> resetMap() async {
    state = state.copyWith(isLoading: true, clearMessages: true);
    try {
      await _repository.resetMap(scope: 'all');
      await _refreshWorldState();
      state = state.copyWith(
        isLoading: false,
        lastActionMessage: 'All map territories and test data reset.',
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('AppException: ', ''),
      );
    }
  }
}
