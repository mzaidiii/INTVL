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

class MockRecoveryRepository implements ActivityRepository {
  ActiveActivityResponse? mockActiveResponse;

  @override
  Future<ActiveActivityResponse?> getActiveActivity() async => mockActiveResponse;

  @override
  Future<ActivityStartResponse> startActivity(ActivityType type, String idempotencyKey) async {
    throw UnimplementedError();
  }

  @override
  Future<ActivityPointsResponse> uploadPoints(String activityId, List<ActivityPointModel> points) async {
    throw UnimplementedError();
  }

  @override
  Future<ActivityResultModel> finishActivity(String activityId, {required int expectedLastSeq, required String idempotencyKey, String? integrityToken, Map<String, dynamic>? deviceMeta}) async {
    throw UnimplementedError();
  }

  @override
  Future<ActivityResultModel> getActivityDetails(String activityId) async {
    throw UnimplementedError();
  }

  @override
  Future<bool> abandonActivity(String activityId, String idempotencyKey) async => true;

  @override
  Future<ActivityPauseResponse> pauseActivity(String activityId, {required int lastSeq, required String idempotencyKey}) async {
    throw UnimplementedError();
  }

  @override
  Future<bool> resumeActivity(String activityId, {required String idempotencyKey}) async => true;
}

void main() {
  group('ActivityRecoveryService Startup Reconciliation Tests', () {
    late InMemoryActivityLocalDataSource localDb;
    late ActivityPersistenceService persistence;
    late MockRecoveryRepository repository;
    late ActivityRecoveryService recoveryService;

    setUp(() {
      localDb = InMemoryActivityLocalDataSource();
      persistence = ActivityPersistenceService(localDb);
      repository = MockRecoveryRepository();
      recoveryService = ActivityRecoveryService(repository, persistence);
    });

    test('Clean state returns noActivity when neither local nor remote exists', () async {
      final result = await recoveryService.checkAndRecoverActivity();
      expect(result.outcome, RecoveryOutcome.noActivity);
      expect(result.activity, isNull);
    });

    test('Reconciles active session and updates watermark when local matches remote', () async {
      const actId = 'session-matching-123';
      final started = DateTime.utc(2026, 11, 12, 19, 0, 0);

      await persistence.saveActiveActivity(Activity(
        activityId: actId,
        activityType: ActivityType.run,
        status: ActivityStatus.active,
        startedAt: started,
        currentSeq: 20,
        lastAckSeq: 15,
      ));

      repository.mockActiveResponse = ActiveActivityResponse(
        activityId: actId,
        activityType: 'run',
        status: 'active',
        startedAt: started,
        lastSeq: 18,
      );

      final result = await recoveryService.checkAndRecoverActivity();
      expect(result.outcome, RecoveryOutcome.matchedAndRestored);
      expect(result.activity?.activityId, actId);
      expect(result.activity?.lastAckSeq, 18);
    });

    test('Restores active session from backend if local database was cleared', () async {
      const actId = 'remote-only-session';
      final started = DateTime.utc(2026, 11, 12, 19, 0, 0);

      repository.mockActiveResponse = ActiveActivityResponse(
        activityId: actId,
        activityType: 'walk',
        status: 'active',
        startedAt: started,
        lastSeq: 42,
      );

      final result = await recoveryService.checkAndRecoverActivity();
      expect(result.outcome, RecoveryOutcome.restoredFromBackend);
      expect(result.activity?.activityId, actId);
      expect(result.activity?.lastAckSeq, 42);

      // Verify persisted in local DB
      final saved = await persistence.getActiveActivity();
      expect(saved?.activityId, actId);
    });

    test('Clears orphan local activity if backend reports 204 No Content', () async {
      const actId = 'local-orphan-session';
      await persistence.saveActiveActivity(Activity(
        activityId: actId,
        activityType: ActivityType.walk,
        status: ActivityStatus.active,
        startedAt: DateTime.utc(2026, 11, 12, 19, 0, 0),
      ));

      repository.mockActiveResponse = null; // 204 No Content

      final result = await recoveryService.checkAndRecoverActivity();
      expect(result.outcome, RecoveryOutcome.cleanedOrphanLocal);

      final localAfter = await persistence.getActiveActivity();
      expect(localAfter, isNull);
    });
  });
}
