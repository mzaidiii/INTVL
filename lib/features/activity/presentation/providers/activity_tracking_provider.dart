import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/logger.dart';
import '../../../../providers/app_providers.dart';
import '../../../history/presentation/providers/history_provider.dart';
import '../../../leaderboard/presentation/providers/leaderboard_provider.dart';
import '../../../map/presentation/providers/map_provider.dart';
import '../../../profile/presentation/providers/player_stats_provider.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../data/datasources/activity_local_datasource.dart';
import '../../data/datasources/activity_remote_datasource.dart';
import '../../data/models/activity_result_model.dart';
import '../../data/repositories/activity_repository_impl.dart';
import '../../domain/entities/activity.dart';
import '../../domain/repositories/activity_repository.dart';
import '../../services/activity_persistence_service.dart';
import '../../services/activity_recovery_service.dart';
import '../../services/activity_sync_service.dart';
import '../../services/background_location_service.dart';
import '../../services/gps_tracking_service.dart';
import 'activity_tracking_state.dart';

// ── Dependency Providers ─────────────────────────────────────────────

final activityRemoteDataSourceProvider =
    Provider<ActivityRemoteDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ActivityRemoteDataSourceImpl(apiClient);
});

final activityLocalDataSourceProvider =
    Provider<ActivityLocalDataSource>((ref) {
  return ActivityLocalDataSourceImpl();
});

final activityRepositoryProvider = Provider<ActivityRepository>((ref) {
  final remote = ref.watch(activityRemoteDataSourceProvider);
  return ActivityRepositoryImpl(remote);
});

final activityPersistenceServiceProvider =
    Provider<ActivityPersistenceService>((ref) {
  final local = ref.watch(activityLocalDataSourceProvider);
  return ActivityPersistenceService(local);
});

final backgroundLocationServiceProvider =
    Provider<BackgroundLocationService>((ref) {
  final service = BackgroundLocationServiceImpl();
  ref.onDispose(() => service.dispose());
  return service;
});

final gpsTrackingServiceProvider = Provider<GpsTrackingService>((ref) {
  final bg = ref.watch(backgroundLocationServiceProvider);
  final gps = GpsTrackingService(bg);
  ref.onDispose(() => gps.dispose());
  return gps;
});

final activitySyncServiceProvider = Provider<ActivitySyncService>((ref) {
  final repo = ref.watch(activityRepositoryProvider);
  final persistence = ref.watch(activityPersistenceServiceProvider);
  final sync = ActivitySyncService(repo, persistence);
  ref.onDispose(() => sync.dispose());
  return sync;
});

final activityRecoveryServiceProvider = Provider<ActivityRecoveryService>((ref) {
  final repo = ref.watch(activityRepositoryProvider);
  final persistence = ref.watch(activityPersistenceServiceProvider);
  return ActivityRecoveryService(repo, persistence);
});

// ── Activity Tracking Notifier ───────────────────────────────────────

final activityTrackingProvider =
    StateNotifierProvider<ActivityTrackingNotifier, ActivityTrackingState>((ref) {
  return ActivityTrackingNotifier(
    repository: ref.watch(activityRepositoryProvider),
    persistenceService: ref.watch(activityPersistenceServiceProvider),
    gpsTrackingService: ref.watch(gpsTrackingServiceProvider),
    syncService: ref.watch(activitySyncServiceProvider),
    recoveryService: ref.watch(activityRecoveryServiceProvider),
    backgroundLocationService: ref.watch(backgroundLocationServiceProvider),
    ref: ref,
  );
});

class ActivityTrackingNotifier extends StateNotifier<ActivityTrackingState> {
  final ActivityRepository _repository;
  final ActivityPersistenceService _persistenceService;
  final GpsTrackingService _gpsTrackingService;
  final ActivitySyncService _syncService;
  final ActivityRecoveryService _recoveryService;
  final BackgroundLocationService _backgroundLocationService;
  final Ref? _ref;

  final Uuid _uuid = const Uuid();

  StreamSubscription? _pointSub;
  StreamSubscription? _accuracySub;
  StreamSubscription? _syncStatusSub;
  StreamSubscription? _watermarkSub;
  StreamSubscription? _pointsResponseSub;
  Timer? _tickerTimer;

  ActivityTrackingNotifier({
    required ActivityRepository repository,
    required ActivityPersistenceService persistenceService,
    required GpsTrackingService gpsTrackingService,
    required ActivitySyncService syncService,
    required ActivityRecoveryService recoveryService,
    required BackgroundLocationService backgroundLocationService,
    Ref? ref,
  })  : _repository = repository, // ignore: prefer_initializing_formals
        _persistenceService = persistenceService, // ignore: prefer_initializing_formals
        _gpsTrackingService = gpsTrackingService, // ignore: prefer_initializing_formals
        _syncService = syncService, // ignore: prefer_initializing_formals
        _recoveryService = recoveryService, // ignore: prefer_initializing_formals
        _backgroundLocationService = backgroundLocationService, // ignore: prefer_initializing_formals
        _ref = ref, // ignore: prefer_initializing_formals
        super(const ActivityTrackingState());

  @override
  void dispose() {
    _cleanupSubscriptions();
    _tickerTimer?.cancel();
    super.dispose();
  }

  void _cleanupSubscriptions() {
    _pointSub?.cancel();
    _pointSub = null;
    _accuracySub?.cancel();
    _accuracySub = null;
    _syncStatusSub?.cancel();
    _syncStatusSub = null;
    _watermarkSub?.cancel();
    _watermarkSub = null;
    _pointsResponseSub?.cancel();
    _pointsResponseSub = null;
  }

  /// Check startup recovery for existing active activity.
  Future<void> checkStartupRecovery() async {
    state = state.copyWith(status: ActivityStatus.starting);
    final recovery = await _recoveryService.checkAndRecoverActivity();

    if (recovery.outcome == RecoveryOutcome.restoredProcessing &&
        recovery.activity != null) {
      final act = recovery.activity!;
      final points = await _persistenceService.getAllPoints(act.activityId);

      state = state.copyWith(
        activity: act,
        status: ActivityStatus.processing,
        routePoints: points,
        distanceM: act.totalDistanceM,
        currentSeq: act.currentSeq,
        lastAckSeq: act.lastAckSeq,
      );

      // Resume polling for processing activity in the background
      try {
        final result = await _pollUntilFinished(act.activityId);
        await _concludeSession(act.activityId, result);
      } catch (e) {
        appLogger.w('Startup recovery polling encountered delay: $e');
        // Keep in processing state so player can see feedback
      }
    } else if (recovery.outcome == RecoveryOutcome.finishedOnBackend &&
        recovery.activity != null &&
        recovery.result != null) {
      final act = recovery.activity!;
      final points = await _persistenceService.getAllPoints(act.activityId);

      state = state.copyWith(
        activity: act,
        routePoints: points,
        distanceM: act.totalDistanceM,
        currentSeq: act.currentSeq,
        lastAckSeq: act.lastAckSeq,
      );

      await _concludeSession(act.activityId, recovery.result!);
    } else if (recovery.activity != null &&
        recovery.outcome != RecoveryOutcome.noActivity &&
        recovery.outcome != RecoveryOutcome.cleanedOrphanLocal) {
      final act = recovery.activity!;
      final points = await _persistenceService.getAllPoints(act.activityId);

      if (act.status == ActivityStatus.paused) {
        state = state.copyWith(
          activity: act,
          status: ActivityStatus.paused,
          routePoints: points,
          distanceM: act.totalDistanceM,
          currentSeq: act.currentSeq,
          lastAckSeq: act.lastAckSeq,
        );
      } else if (act.status == ActivityStatus.stale) {
        state = state.copyWith(
          activity: act,
          status: ActivityStatus.stale,
          endReason: recovery.endReason ?? 'idle_timeout',
          routePoints: points,
          distanceM: act.totalDistanceM,
          currentSeq: act.currentSeq,
          lastAckSeq: act.lastAckSeq,
        );
      } else {
        state = state.copyWith(
          activity: act,
          status: ActivityStatus.active,
          routePoints: points,
          distanceM: act.totalDistanceM,
          currentSeq: act.currentSeq,
          lastAckSeq: act.lastAckSeq,
        );

        _resumeTrackingServices(act, points);
      }
    } else {
      state = state.copyWith(status: ActivityStatus.idle);
    }
  }

  /// Initiates a new Walk or Run tracking activity.
  Future<bool> startActivity(ActivityType type) async {
    state = state.copyWith(
      status: ActivityStatus.starting,
      clearError: true,
    );

    // 1. Check and request location permissions
    final hasPermission =
        await _backgroundLocationService.checkAndRequestPermissions();
    if (!hasPermission) {
      state = state.copyWith(
        status: ActivityStatus.error,
        errorMessage: 'Location permission is required for activity tracking.',
      );
      return false;
    }

    final startIdempotencyKey = _uuid.v4();

    try {
      // 2. Call backend POST /v1/activities/start
      final startResponse = await _repository.startActivity(
        type,
        startIdempotencyKey,
      );

      final activity = Activity(
        activityId: startResponse.activityId,
        activityType: type,
        status: ActivityStatus.active,
        startedAt: startResponse.startedAt,
        integrityNonce: startResponse.integrityNonce,
        startIdempotencyKey: startIdempotencyKey,
        currentSeq: 0,
        lastAckSeq: 0,
        totalDistanceM: 0.0,
      );

      // 3. Persist active state in SQLite database
      await _persistenceService.saveActiveActivity(activity);

      // 4. Initialize tracking state and services
      state = state.copyWith(
        activity: activity,
        status: ActivityStatus.active,
        routePoints: [],
        distanceM: 0.0,
        currentSeq: 0,
        lastAckSeq: 0,
        gpsAccuracy: GpsAccuracyStatus.searching,
        syncStatus: SyncStatus.idle,
      );

      _resumeTrackingServices(activity, []);
      return true;
    } catch (e) {
      appLogger.e('Failed to start activity: $e');
      state = state.copyWith(
        status: ActivityStatus.error,
        errorMessage: e.toString().replaceFirst('AppException: ', ''),
      );
      return false;
    }
  }

  void _resumeTrackingServices(
    Activity activity,
    List<dynamic> existingPoints,
  ) {
    _cleanupSubscriptions();

    _gpsTrackingService.initializeTracking(
      activityType: activity.activityType,
      initialSeq: activity.currentSeq,
      initialDistanceM: activity.totalDistanceM,
      existingPoints: state.routePoints,
    );

    _syncService.start(
      activityId: activity.activityId,
      initialAckSeq: activity.lastAckSeq,
    );

    _pointSub = _gpsTrackingService.onPointRecorded.listen((point) async {
      // 1. Persist to local database
      await _persistenceService.persistPoint(activity.activityId, point);

      // 2. Update local state
      final updatedPoints = List.of(state.routePoints)..add(point);
      final currentDist = _gpsTrackingService.totalDistanceM;
      final currentSeq = point.seq;

      await _persistenceService.updateProgress(
        activityId: activity.activityId,
        currentSeq: currentSeq,
        totalDistanceM: currentDist,
        lastPointAt: point.ts,
      );

      state = state.copyWith(
        routePoints: updatedPoints,
        distanceM: currentDist,
        currentSeq: currentSeq,
        lastPointAt: point.ts,
      );

      // 3. Notify sync buffer
      _syncService.onPointQueued(point);
    });

    _accuracySub =
        _gpsTrackingService.onAccuracyStatusChanged.listen((status) {
      state = state.copyWith(gpsAccuracy: status);
    });

    _syncStatusSub = _syncService.onStatusChanged.listen((status) {
      state = state.copyWith(syncStatus: status);
    });

    _watermarkSub = _syncService.onWatermarkUpdated.listen((ackSeq) {
      state = state.copyWith(lastAckSeq: ackSeq);
    });

    _pointsResponseSub = _syncService.onPointsResponse.listen((res) async {
      if (res.status.toLowerCase() == 'stale') {
        await _gpsTrackingService.stop();
        _syncService.stop();
        _tickerTimer?.cancel();
        _cleanupSubscriptions();
        await _persistenceService.updateProgress(
          activityId: activity.activityId,
          status: ActivityStatus.stale,
        );
        state = state.copyWith(
          status: ActivityStatus.stale,
          endReason: res.endReason ?? 'idle_timeout',
          clearDwell: true,
        );
        return;
      }

      if ((res.idleForS != null && res.idleForS! >= 600) ||
          res.autoEndInS != null) {
        state = state.copyWith(
          idleForS: res.idleForS,
          autoEndInS: res.autoEndInS,
        );
      } else {
        if (state.idleForS != null || state.autoEndInS != null) {
          state = state.copyWith(clearDwell: true);
        }
      }
    });

    // Start native GPS tracking
    _gpsTrackingService.start();

    // Start 1-second UI duration ticker
    _tickerTimer?.cancel();
    _tickerTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && state.status == ActivityStatus.active) {
        state = state.copyWith(); // triggers UI tick for elapsedDuration
      }
    });
  }

  /// Pauses the active tracking session.
  Future<bool> pauseActivity() async {
    final activity = state.activity;
    if (activity == null || state.status != ActivityStatus.active) {
      return false;
    }

    try {
      // 1. Stop GPS collection and flush remaining points
      await _gpsTrackingService.stop();
      await _syncService.flush();
      _syncService.stop();
      _tickerTimer?.cancel();
      _cleanupSubscriptions();

      final expectedSeq = _syncService.lastAckSeq > state.currentSeq
          ? _syncService.lastAckSeq
          : state.currentSeq;

      final idempotencyKey = _uuid.v4();
      final pauseRes = await _repository.pauseActivity(
        activity.activityId,
        lastSeq: expectedSeq,
        idempotencyKey: idempotencyKey,
      );

      final updatedActivity = activity.copyWith(
        status: ActivityStatus.paused,
        currentSeq: state.currentSeq,
        lastAckSeq: _syncService.lastAckSeq,
        totalDistanceM: state.distanceM,
      );

      await _persistenceService.updateProgress(
        activityId: activity.activityId,
        status: ActivityStatus.paused,
      );

      state = state.copyWith(
        activity: updatedActivity,
        status: ActivityStatus.paused,
        pausedAt: pauseRes.pausedAt,
        autoEndAt: pauseRes.autoEndAt,
        clearDwell: true,
        clearError: true,
      );

      return true;
    } catch (e) {
      appLogger.e('Failed to pause activity: $e');
      // Resume local tracking if pause API failed
      _resumeTrackingServices(activity, state.routePoints);
      state = state.copyWith(
        errorMessage: e.toString().replaceFirst('AppException: ', ''),
      );
      return false;
    }
  }

  /// Resumes a paused tracking session.
  Future<bool> resumeActivity() async {
    final activity = state.activity;
    if (activity == null || state.status != ActivityStatus.paused) {
      return false;
    }

    try {
      final idempotencyKey = _uuid.v4();
      await _repository.resumeActivity(
        activity.activityId,
        idempotencyKey: idempotencyKey,
      );

      final updatedActivity = activity.copyWith(
        status: ActivityStatus.active,
        currentSeq: state.currentSeq,
        lastAckSeq: state.lastAckSeq,
        totalDistanceM: state.distanceM,
      );

      await _persistenceService.updateProgress(
        activityId: activity.activityId,
        status: ActivityStatus.active,
      );

      state = state.copyWith(
        activity: updatedActivity,
        status: ActivityStatus.active,
        clearPauseTimes: true,
        clearDwell: true,
        clearError: true,
      );

      _resumeTrackingServices(updatedActivity, state.routePoints);
      return true;
    } catch (e) {
      appLogger.e('Failed to resume activity: $e');
      state = state.copyWith(
        errorMessage: e.toString().replaceFirst('AppException: ', ''),
      );
      return false;
    }
  }

  /// Concludes and validates the active activity.
  Future<ActivityResultModel?> finishActivity() async {
    final activity = state.activity;
    if (activity == null) return null;

    state = state.copyWith(status: ActivityStatus.finishing);

    // 1. Stop GPS collection
    await _gpsTrackingService.stop();

    // 2. Flush remaining buffered points
    await _syncService.flush();

    final expectedSeq = _syncService.lastAckSeq > state.currentSeq
        ? _syncService.lastAckSeq
        : state.currentSeq;

    final idempotencyKey = activity.finishIdempotencyKey ?? _uuid.v4();
    await _persistenceService.updateProgress(
      activityId: activity.activityId,
      finishIdempotencyKey: idempotencyKey,
      status: ActivityStatus.finishing,
    );

    try {
      // 3. Call finish endpoint
      var result = await _callFinishWithRetry(
        activity.activityId,
        expectedSeq,
        idempotencyKey,
        activity.integrityNonce,
      );

      // 4. Handle HTTP 202 Async processing
      if (result.isProcessing) {
        state = state.copyWith(status: ActivityStatus.processing);
        await _persistenceService.updateProgress(
          activityId: activity.activityId,
          status: ActivityStatus.processing,
        );
        result = await _pollUntilFinished(activity.activityId);
      }

      // 5. Conclude session
      await _concludeSession(activity.activityId, result);
      return result;
    } catch (e) {
      appLogger.e('Error finishing activity: $e');
      // Restore active status so the user can retry Finish or Abandon cleanly
      state = state.copyWith(
        status: ActivityStatus.active,
        errorMessage: e.toString().replaceFirst('AppException: ', ''),
      );
      _resumeTrackingServices(activity, state.routePoints);
      return null;
    }
  }

  Future<ActivityResultModel> _callFinishWithRetry(
    String activityId,
    int expectedSeq,
    String idempotencyKey,
    String? integrityNonce,
  ) async {
    final token = (integrityNonce != null && integrityNonce.isNotEmpty)
        ? 'fake:$integrityNonce'
        : 'valid_token';

    int attempts = 0;
    while (attempts < 3) {
      attempts++;
      try {
        return await _repository.finishActivity(
          activityId,
          expectedLastSeq: expectedSeq,
          idempotencyKey: idempotencyKey,
          integrityToken: token,
        );
      } on ConflictException catch (e) {
        // HTTP 409 points_missing: server is missing sequence numbers
        if (e.code == 'points_missing' && e.details is Map<String, dynamic>) {
          final details = e.details as Map<String, dynamic>;
          final missingFrom = (details['missing_from'] as num?)?.toInt() ?? 1;
          appLogger.w('Finish 409 points_missing from seq $missingFrom. Re-uploading...');

          final missingPoints =
              await _persistenceService.getPointsFromSeq(activityId, missingFrom);
          if (missingPoints.isNotEmpty) {
            final res = await _repository.uploadPoints(activityId, missingPoints);
            _syncService.updateWatermark(res.lastSeq);
            await _persistenceService.markPointsAcknowledged(activityId, res.lastSeq);
            await _syncService.flush();
          }

          // Retry finish with same idempotency key
          return await _repository.finishActivity(
            activityId,
            expectedLastSeq: expectedSeq,
            idempotencyKey: idempotencyKey,
            integrityToken: token,
          );
        }
        rethrow;
      } on ServiceUnavailableException {
        if (attempts < 3) {
          final delayMs = 500 + (150 * attempts);
          appLogger.w('Finish 503 busy. Retrying in ${delayMs}ms with same key...');
          await Future.delayed(Duration(milliseconds: delayMs));
          continue;
        }
        rethrow;
      }
    }

    throw const ServiceUnavailableException(
      message: 'Service is temporarily busy. Please retry.',
    );
  }

  Future<ActivityResultModel> _pollUntilFinished(String activityId) async {
    int consecutiveErrors = 0;
    for (int i = 0; i < 20; i++) {
      if (!mounted) break;
      await Future.delayed(const Duration(milliseconds: 1500));
      try {
        final res = await _repository.getActivityDetails(activityId);
        consecutiveErrors = 0;
        if (res.isFinished || !res.isProcessing) {
          return res;
        }
      } catch (e) {
        consecutiveErrors++;
        appLogger.w(
          'Poll attempt ${i + 1} encountered network error (consecutive: $consecutiveErrors): $e',
        );
        if (consecutiveErrors >= 5) {
          // Backoff on sustained network interruptions
          await Future.delayed(const Duration(seconds: 3));
        }
      }
    }
    throw const AppException(
      message: 'Activity processing took longer than expected. Please check your activity history.',
    );
  }

  /// Discards the active activity session.
  Future<bool> abandonActivity() async {
    final activity = state.activity;
    if (activity == null) return false;

    state = state.copyWith(status: ActivityStatus.abandoning);

    // Stop tracking immediately
    await _gpsTrackingService.stop();
    _syncService.stop();
    _tickerTimer?.cancel();

    final idempotencyKey = activity.abandonIdempotencyKey ?? _uuid.v4();
    try {
      await _repository.abandonActivity(activity.activityId, idempotencyKey);
    } catch (e) {
      appLogger.w('Abandon API call encountered error (continuing local cleanup): $e');
    }

    // Clean up local persistence
    await _persistenceService.clearActiveActivity(activity.activityId);
    _cleanupSubscriptions();

    state = const ActivityTrackingState(
      status: ActivityStatus.abandoned,
    );

    return true;
  }

  Future<void> _concludeSession(
    String activityId,
    ActivityResultModel result,
  ) async {
    _cleanupSubscriptions();
    _tickerTimer?.cancel();
    _syncService.stop();
    await _gpsTrackingService.stop();

    // Remove active activity from local queue
    await _persistenceService.clearActiveActivity(activityId);

    // If result was validated and includes territory delta, apply immediately to map
    final ref = _ref;
    if (ref != null) {
      if (result.isValidated && result.deltaFeatures.isNotEmpty) {
        ref.read(mapProvider.notifier).upsertDeltaFeatures(result.deltaFeatures);
      }

      // Refresh viewport to ensure full consistency with server PostGIS state
      final bounds = ref.read(mapProvider).currentBounds;
      if (bounds != null) {
        ref.read(mapProvider.notifier).fetchViewportTerritories(
              bounds,
              ref.read(mapProvider).currentZoom,
              force: true,
            );
      }

      // Refresh player stats (owned area, territory count, ground covered)
      if (result.isValidated) {
        ref.read(playerStatsProvider.notifier).updateWithClaim(
              additionalAreaM2: result.areaClaimedM2,
              additionalCoveredM2: result.coveredAreaM2,
              additionalDistanceM: result.distanceM,
            );
      } else {
        ref.read(playerStatsProvider.notifier).fetchStats();
      }

      // Refresh player profile, history, and leaderboards
      ref.read(profileProvider.notifier).fetchProfile();
      ref.read(historyProvider.notifier).refresh();
      ref.read(leaderboardNotifierProvider.notifier).invalidateAndRefreshAll();
    }

    state = state.copyWith(
      status: ActivityStatus.completed,
      lastResult: result,
    );
  }

  void resetToIdle() {
    state = const ActivityTrackingState(status: ActivityStatus.idle);
  }
}
