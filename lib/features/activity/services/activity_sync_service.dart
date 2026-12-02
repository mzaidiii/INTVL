import 'dart:async';
import '../../../core/utils/logger.dart';
import '../data/models/activity_point_model.dart';
import '../data/models/activity_points_response.dart';
import '../domain/repositories/activity_repository.dart';
import 'activity_persistence_service.dart';

enum SyncStatus {
  idle,
  syncing,
  synced,
  error,
  offline;

  String get displayName {
    switch (this) {
      case SyncStatus.idle:
        return 'Ready';
      case SyncStatus.syncing:
        return 'Syncing GPS...';
      case SyncStatus.synced:
        return 'Synced with Cloud';
      case SyncStatus.error:
        return 'Sync Retry Pending';
      case SyncStatus.offline:
        return 'Offline (Queued)';
    }
  }
}

class ActivitySyncService {
  final ActivityRepository _activityRepository;
  final ActivityPersistenceService _persistenceService;

  final StreamController<SyncStatus> _statusController =
      StreamController<SyncStatus>.broadcast();
  final StreamController<int> _watermarkController =
      StreamController<int>.broadcast();
  final StreamController<ActivityPointsResponse> _pointsResponseController =
      StreamController<ActivityPointsResponse>.broadcast();

  String? _activityId;
  Timer? _periodicTimer;
  bool _isSyncing = false;
  int _lastAckSeq = 0;
  int _consecutiveFailures = 0;
  SyncStatus _currentStatus = SyncStatus.idle;

  ActivitySyncService(
    this._activityRepository,
    this._persistenceService,
  );

  Stream<SyncStatus> get onStatusChanged => _statusController.stream;
  Stream<int> get onWatermarkUpdated => _watermarkController.stream;
  Stream<ActivityPointsResponse> get onPointsResponse =>
      _pointsResponseController.stream;

  SyncStatus get status => _currentStatus;
  int get lastAckSeq => _lastAckSeq;

  void start({
    required String activityId,
    int initialAckSeq = 0,
    Duration syncInterval = const Duration(seconds: 5),
  }) {
    _activityId = activityId;
    _lastAckSeq = initialAckSeq;
    _consecutiveFailures = 0;
    _updateStatus(SyncStatus.idle);

    _periodicTimer?.cancel();
    _periodicTimer = Timer.periodic(syncInterval, (_) => syncPendingPoints());
  }

  void stop() {
    _periodicTimer?.cancel();
    _periodicTimer = null;
    _activityId = null;
    _isSyncing = false;
    _updateStatus(SyncStatus.idle);
  }

  Future<void> onPointQueued(ActivityPointModel point) async {
    if (_activityId == null) return;

    // Check count of pending points: if >= 20, trigger immediate sync
    final pending = await _persistenceService.getPendingPoints(_activityId!, limit: 21);
    if (pending.length >= 20 && !_isSyncing) {
      syncPendingPoints();
    }
  }

  Future<bool> syncPendingPoints() async {
    if (_activityId == null || _isSyncing) return false;

    _isSyncing = true;
    _updateStatus(SyncStatus.syncing);

    try {
      final pendingPoints = await _persistenceService.getPendingPoints(
        _activityId!,
        limit: 500, // Maximum batch allowed by backend
      );

      if (pendingPoints.isEmpty) {
        _isSyncing = false;
        _updateStatus(SyncStatus.synced);
        return true;
      }

      final response = await _activityRepository.uploadPoints(
        _activityId!,
        pendingPoints,
      );

      _lastAckSeq = response.lastSeq;
      await _persistenceService.markPointsAcknowledged(_activityId!, _lastAckSeq);
      await _persistenceService.updateProgress(
        activityId: _activityId!,
        lastAckSeq: _lastAckSeq,
      );

      _consecutiveFailures = 0;
      _watermarkController.add(_lastAckSeq);
      _pointsResponseController.add(response);
      _updateStatus(SyncStatus.synced);
      _isSyncing = false;
      return true;
    } catch (e) {
      _consecutiveFailures++;
      appLogger.w('Failed to sync GPS points batch (failure $_consecutiveFailures): $e');
      _updateStatus(SyncStatus.error);
      _isSyncing = false;
      return false;
    }
  }

  /// Flushes all pending points before concluding or abandoning activity.
  /// Retries up to 3 times if necessary.
  Future<bool> flush() async {
    if (_activityId == null) return true;

    int attempts = 0;
    while (attempts < 3) {
      attempts++;
      final pending = await _persistenceService.getPendingPoints(_activityId!, limit: 500);
      if (pending.isEmpty) return true;

      // Wait if a sync batch is currently in-flight
      int waitMs = 0;
      while (_isSyncing && waitMs < 2000) {
        await Future.delayed(const Duration(milliseconds: 100));
        waitMs += 100;
      }

      final success = await syncPendingPoints();
      if (success) {
        final remaining = await _persistenceService.getPendingPoints(_activityId!, limit: 1);
        if (remaining.isEmpty) return true;
      } else {
        await Future.delayed(Duration(milliseconds: 300 * attempts));
      }
    }

    final remaining = await _persistenceService.getPendingPoints(_activityId!, limit: 1);
    return remaining.isEmpty;
  }

  void updateWatermark(int ackSeq) {
    if (ackSeq > _lastAckSeq) {
      _lastAckSeq = ackSeq;
      _watermarkController.add(ackSeq);
    }
  }

  void _updateStatus(SyncStatus status) {
    if (_currentStatus != status) {
      _currentStatus = status;
      _statusController.add(status);
    }
  }

  void dispose() {
    stop();
    _statusController.close();
    _watermarkController.close();
    _pointsResponseController.close();
  }
}
