import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart' hide ActivityType;
import 'package:intvl/features/activity/data/datasources/activity_local_datasource.dart';
import 'package:intvl/features/activity/data/models/active_activity_response.dart';
import 'package:intvl/features/activity/data/models/activity_pause_response.dart';
import 'package:intvl/features/activity/data/models/activity_point_model.dart';
import 'package:intvl/features/activity/data/models/activity_points_response.dart';
import 'package:intvl/features/activity/data/models/activity_result_model.dart';
import 'package:intvl/features/activity/data/models/activity_start_response.dart';
import 'package:intvl/features/activity/domain/entities/activity.dart';
import 'package:intvl/features/activity/domain/repositories/activity_repository.dart';
import 'package:intvl/features/activity/presentation/providers/activity_tracking_provider.dart';
import 'package:intvl/features/activity/services/activity_persistence_service.dart';
import 'package:intvl/features/activity/services/activity_recovery_service.dart';
import 'package:intvl/features/activity/services/activity_sync_service.dart';
import 'package:intvl/features/activity/services/background_location_service.dart';
import 'package:intvl/features/activity/services/gps_tracking_service.dart';

class MockActivityRepo implements ActivityRepository {
  bool failStart = false;

  @override
  Future<ActiveActivityResponse?> getActiveActivity() async => null;

  @override
  Future<ActivityStartResponse> startActivity(ActivityType type, String idempotencyKey) async {
    if (failStart) throw Exception('Permission or network error');
    return ActivityStartResponse(
      activityId: 'act-start-test-id',
      status: 'active',
      integrityNonce: 'nonce-xyz',
      startedAt: DateTime.utc(2026, 11, 12, 19, 0, 0),
    );
  }

  @override
  Future<ActivityPointsResponse> uploadPoints(String activityId, List<ActivityPointModel> points) async {
    return ActivityPointsResponse(accepted: points.length, lastSeq: points.last.seq);
  }

  @override
  Future<ActivityResultModel> finishActivity(String activityId, {required int expectedLastSeq, required String idempotencyKey, String? integrityToken, Map<String, dynamic>? deviceMeta}) async {
    return const ActivityResultModel(
      activityId: 'act-start-test-id',
      status: 'finished',
      result: 'validated',
      areaClaimedM2: 7500.0,
      distanceM: 620.0,
    );
  }

  @override
  Future<ActivityResultModel> getActivityDetails(String activityId) async {
    return const ActivityResultModel(activityId: 'act-start-test-id', status: 'finished');
  }

  @override
  Future<ActivityPauseResponse> pauseActivity(String activityId, {required int lastSeq, required String idempotencyKey}) async {
    return ActivityPauseResponse(
      activityId: activityId,
      status: 'paused',
      pausedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<bool> resumeActivity(String activityId, {required String idempotencyKey}) async => true;

  @override
  Future<bool> abandonActivity(String activityId, String idempotencyKey) async => true;
}

class FakeBackgroundLocationService implements BackgroundLocationService {
  @override
  Stream<Position> get positionStream => const Stream.empty();
  @override
  bool get isTracking => false;
  @override
  Future<bool> checkAndRequestPermissions() async => true;
  @override
  Future<void> startTracking() async {}
  @override
  Future<void> stopTracking() async {}
}

void main() {
  group('ActivityTrackingNotifier State Tests', () {
    late InMemoryActivityLocalDataSource localDb;
    late ActivityPersistenceService persistence;
    late MockActivityRepo repository;
    late FakeBackgroundLocationService bgService;
    late GpsTrackingService gpsService;
    late ActivitySyncService syncService;
    late ActivityRecoveryService recoveryService;
    late ActivityTrackingNotifier notifier;

    setUp(() {
      localDb = InMemoryActivityLocalDataSource();
      persistence = ActivityPersistenceService(localDb);
      repository = MockActivityRepo();
      bgService = FakeBackgroundLocationService();
      gpsService = GpsTrackingService(bgService);
      syncService = ActivitySyncService(repository, persistence);
      recoveryService = ActivityRecoveryService(repository, persistence);

      notifier = ActivityTrackingNotifier(
        repository: repository,
        persistenceService: persistence,
        gpsTrackingService: gpsService,
        syncService: syncService,
        recoveryService: recoveryService,
        backgroundLocationService: bgService,
      );
    });

    tearDown(() {
      notifier.dispose();
      gpsService.dispose();
      syncService.dispose();
    });

    test('Initial state is idle', () {
      expect(notifier.state.status, ActivityStatus.idle);
      expect(notifier.state.isTracking, isFalse);
      expect(notifier.state.distanceM, 0.0);
    });

    test('startActivity transitions to active state and persists activity', () async {
      final success = await notifier.startActivity(ActivityType.walk);
      expect(success, isTrue);
      expect(notifier.state.status, ActivityStatus.active);
      expect(notifier.state.isTracking, isTrue);
      expect(notifier.state.activity?.activityId, 'act-start-test-id');

      final persisted = await persistence.getActiveActivity();
      expect(persisted?.activityId, 'act-start-test-id');
    });

    test('finishActivity concludes activity and sets completed state with result', () async {
      await notifier.startActivity(ActivityType.walk);
      final result = await notifier.finishActivity();

      expect(result, isNotNull);
      expect(result!.isValidated, isTrue);
      expect(notifier.state.status, ActivityStatus.completed);
      expect(notifier.state.lastResult?.areaClaimedM2, 7500.0);

      // Cleans active activity from queue
      final persisted = await persistence.getActiveActivity();
      expect(persisted, isNull);
    });

    test('abandonActivity resets state to abandoned and clears local DB', () async {
      await notifier.startActivity(ActivityType.run);
      final abandoned = await notifier.abandonActivity();

      expect(abandoned, isTrue);
      expect(notifier.state.status, ActivityStatus.abandoned);
      expect(notifier.state.isTracking, isFalse);

      final persisted = await persistence.getActiveActivity();
      expect(persisted, isNull);
    });
  });
}
