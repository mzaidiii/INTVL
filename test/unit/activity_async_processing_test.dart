import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/activity/data/datasources/activity_local_datasource.dart';
import 'package:intvl/features/activity/data/models/active_activity_response.dart';
import 'package:intvl/features/activity/data/models/activity_pause_response.dart';
import 'package:intvl/features/activity/data/models/activity_point_model.dart';
import 'package:intvl/features/activity/data/models/activity_points_response.dart';
import 'package:intvl/features/activity/data/models/activity_result_model.dart';
import 'package:intvl/features/activity/data/models/activity_start_response.dart';
import 'package:intvl/features/activity/domain/entities/activity.dart';
import 'package:intvl/features/activity/domain/repositories/activity_repository.dart';
import 'package:intvl/features/activity/services/activity_persistence_service.dart';
import 'package:intvl/features/activity/services/activity_recovery_service.dart';

class AsyncTestActivityRepo implements ActivityRepository {
  int pollCount = 0;
  bool returnProcessingThenFinish = true;
  bool simulateNetworkGlitches = false;

  @override
  Future<ActiveActivityResponse?> getActiveActivity() async => null;

  @override
  Future<ActivityStartResponse> startActivity(
    ActivityType type,
    String idempotencyKey,
  ) async {
    throw UnimplementedError();
  }

  @override
  Future<ActivityPointsResponse> uploadPoints(
    String activityId,
    List<ActivityPointModel> points,
  ) async {
    throw UnimplementedError();
  }

  @override
  Future<ActivityPauseResponse> pauseActivity(
    String activityId, {
    required int lastSeq,
    required String idempotencyKey,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<bool> resumeActivity(
    String activityId, {
    required String idempotencyKey,
  }) async => true;

  @override
  Future<ActivityResultModel> finishActivity(
    String activityId, {
    required int expectedLastSeq,
    required String idempotencyKey,
    String? integrityToken,
    Map<String, dynamic>? deviceMeta,
  }) async {
    // Returns 202 Accepted (processing)
    return ActivityResultModel(
      activityId: activityId,
      status: 'processing',
    );
  }

  @override
  Future<ActivityResultModel> getActivityDetails(String activityId) async {
    pollCount++;

    if (simulateNetworkGlitches && pollCount == 1) {
      throw Exception('SocketException: Connection timed out');
    }

    if (returnProcessingThenFinish && pollCount < 3) {
      return ActivityResultModel(
        activityId: activityId,
        status: 'processing',
      );
    }

    return ActivityResultModel(
      activityId: activityId,
      status: 'finished',
      result: 'validated',
      areaClaimedM2: 18500.0,
      territoryDelta: {
        'type': 'FeatureCollection',
        'features': [
          {
            'type': 'Feature',
            'properties': {
              'territory_id': 'terr-async-1',
              'owner_id': 'alex-uuid',
              'owner_name': 'alex',
              'area_m2': 18500.0,
            },
            'geometry': {
              'type': 'Polygon',
              'coordinates': [
                [
                  [77.1, 12.1],
                  [77.1, 12.2],
                  [77.2, 12.2],
                  [77.2, 12.1],
                  [77.1, 12.1],
                ]
              ],
            },
          }
        ],
      },
      distanceM: 850.0,
      coveredAreaM2: 22000.0,
    );
  }

  @override
  Future<bool> abandonActivity(
    String activityId,
    String idempotencyKey,
  ) async =>
      true;
}

void main() {
  group('Asynchronous Territory Processing & Crash Recovery Tests', () {
    late InMemoryActivityLocalDataSource localDb;
    late ActivityPersistenceService persistence;
    late AsyncTestActivityRepo repository;
    late ActivityRecoveryService recoveryService;

    setUp(() {
      localDb = InMemoryActivityLocalDataSource();
      persistence = ActivityPersistenceService(localDb);
      repository = AsyncTestActivityRepo();
      recoveryService = ActivityRecoveryService(repository, persistence);
    });

    test('Crash recovery restores in-flight processing activity and preserves session', () async {
      const actId = 'session-processing-999';

      // Simulate local DB holding an activity that was submitted for finish
      await persistence.saveActiveActivity(Activity(
        activityId: actId,
        activityType: ActivityType.walk,
        status: ActivityStatus.processing,
        startedAt: DateTime.utc(2026, 11, 12, 19, 0, 0),
        finishIdempotencyKey: 'idemp-finish-key-999',
        currentSeq: 30,
        lastAckSeq: 30,
      ));

      // Repository poll 1 and 2 will return status: processing
      repository.pollCount = 0;
      repository.returnProcessingThenFinish = true;

      final result = await recoveryService.checkAndRecoverActivity();

      expect(result.outcome, RecoveryOutcome.restoredProcessing);
      expect(result.activity?.activityId, actId);
      expect(result.activity?.status, ActivityStatus.processing);
      expect(result.result?.isProcessing, isTrue);

      // Verify activity was NOT wiped as orphan local
      final local = await persistence.getActiveActivity();
      expect(local, isNotNull);
      expect(local?.activityId, actId);
    });

    test('Crash recovery concludes session when backend has finished processing while app was closed', () async {
      const actId = 'session-already-finished-888';

      await persistence.saveActiveActivity(Activity(
        activityId: actId,
        activityType: ActivityType.run,
        status: ActivityStatus.finishing,
        startedAt: DateTime.utc(2026, 11, 12, 19, 0, 0),
        finishIdempotencyKey: 'idemp-finish-key-888',
      ));

      // Repository will return status: finished immediately
      repository.returnProcessingThenFinish = false;

      final result = await recoveryService.checkAndRecoverActivity();

      expect(result.outcome, RecoveryOutcome.finishedOnBackend);
      expect(result.activity?.activityId, actId);
      expect(result.result?.isFinished, isTrue);
      expect(result.result?.isValidated, isTrue);
      expect(result.result?.areaClaimedM2, 18500.0);
    });
  });
}
