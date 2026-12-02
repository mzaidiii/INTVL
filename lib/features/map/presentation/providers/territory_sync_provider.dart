import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/logger.dart';
import 'map_provider.dart';

enum TerritorySyncStatus {
  idle,
  syncing,
  success,
  error;

  bool get isSyncing => this == TerritorySyncStatus.syncing;
}

class TerritorySyncState {
  final TerritorySyncStatus status;
  final DateTime? lastSyncTime;
  final String? errorMessage;
  final int syncedCount;

  const TerritorySyncState({
    this.status = TerritorySyncStatus.idle,
    this.lastSyncTime,
    this.errorMessage,
    this.syncedCount = 0,
  });

  TerritorySyncState copyWith({
    TerritorySyncStatus? status,
    DateTime? lastSyncTime,
    String? errorMessage,
    int? syncedCount,
    bool clearError = false,
  }) {
    return TerritorySyncState(
      status: status ?? this.status,
      lastSyncTime: lastSyncTime ?? this.lastSyncTime,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      syncedCount: syncedCount ?? this.syncedCount,
    );
  }
}

class TerritorySyncNotifier extends StateNotifier<TerritorySyncState> {
  final Ref _ref;

  TerritorySyncNotifier(this._ref) : super(const TerritorySyncState());

  /// Triggers a forced viewport synchronization for the current map bounds.
  Future<void> syncCurrentViewport({bool force = true}) async {
    final mapState = _ref.read(mapProvider);
    final bounds = mapState.currentBounds;
    if (bounds == null) return;

    state = state.copyWith(
      status: TerritorySyncStatus.syncing,
      clearError: true,
    );

    try {
      await _ref.read(mapProvider.notifier).fetchViewportTerritories(
            bounds,
            mapState.currentZoom,
            force: force,
          );

      final updatedCount = _ref.read(mapProvider).territories.length;
      state = state.copyWith(
        status: TerritorySyncStatus.success,
        lastSyncTime: DateTime.now().toUtc(),
        syncedCount: updatedCount,
        clearError: true,
      );
    } catch (e) {
      appLogger.w('Territory viewport sync failed: $e');
      state = state.copyWith(
        status: TerritorySyncStatus.error,
        errorMessage: e.toString().replaceFirst('AppException: ', ''),
      );
    }
  }

  /// Refreshes territories when returning to the foreground.
  void onAppResume() {
    syncCurrentViewport(force: true);
  }
}

final territorySyncProvider =
    StateNotifierProvider<TerritorySyncNotifier, TerritorySyncState>((ref) {
  return TerritorySyncNotifier(ref);
});
