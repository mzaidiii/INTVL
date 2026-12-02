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
import 'package:intvl/features/activity/services/activity_sync_service.dart';

class MockActivityRepository implements ActivityRepository {
  final List<List<ActivityPointModel>> uploadedBatches = [];
  int simulatedLastSeq = 0;
  bool shouldFailNextUpload = false;

  @override
  Future<ActiveActivityResponse?> getActiveActivity() async => null;

  @override
  Future<ActivityStartResponse> startActivity(ActivityType type, String idempotencyKey) async {
    return ActivityStartResponse(
      activityId: 'mock-act-id',
      status: 'active',
      integrityNonce: 'nonce-123',
      startedAt: DateTime.utc(2026, 11, 12, 19, 0, 0),
    );
  }

  @override
  Future<ActivityPointsResponse> uploadPoints(
    String activityId,
    List<ActivityPointModel> points,
  ) async {
    if (shouldFailNextUpload) {
      throw Exception('Simulated network timeout');
    }
    uploadedBatches.add(points);
    final lastSeq = simulatedLastSeq > 0 ? simulatedLastSeq : points.last.seq;
    return ActivityPointsResponse(
      accepted: points.length,
      lastSeq: lastSeq,
    );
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
    return const ActivityResultModel(
      activityId: 'mock-act-id',
      status: 'finished',
      result: 'validated',
      areaClaimedM2: 5000.0,
    );
  }

  @override
  Future<ActivityResultModel> getActivityDetails(String activityId) async {
    return const ActivityResultModel(
      activityId: 'mock-act-id',
      status: 'finished',
    );
  }

  @override
  Future<bool> abandonActivity(String activityId, String idempotencyKey) async => true;
}

void main() {
  group('ActivitySyncService Batching & Watermark Tests', () {
    late InMemoryActivityLocalDataSource localDb;
    late ActivityPersistenceService persistence;
    late MockActivityRepository repository;
    late ActivitySyncService syncService;

    const activityId = 'act-test-123';

    setUp(() async {
      localDb = InMemoryActivityLocalDataSource();
      persistence = ActivityPersistenceService(localDb);
      repository = MockActivityRepository();
      syncService = ActivitySyncService(repository, persistence);

      await persistence.saveActiveActivity(
        Activity(
          activityId: activityId,
          activityType: ActivityType.walk,
          status: ActivityStatus.active,
          startedAt: DateTime.utc(2026, 11, 12, 19, 0, 0),
          currentSeq: 0,
          lastAckSeq: 0,
        ),
      );
    });

    tearDown(() {
      syncService.dispose();
    });

    test('Buffers GPS points and uploads when synced', () async {
      syncService.start(activityId: activityId, syncInterval: const Duration(hours: 1));

      // Add 5 points to persistence
      for (int i = 1; i <= 5; i++) {
        final pt = ActivityPointModel(
          seq: i,
          lat: 12.9716 + (i * 0.0001),
          lng: 77.5946,
          ts: DateTime.utc(2026, 11, 12, 19, 0, i),
        );
        await persistence.persistPoint(activityId, pt);
      }

      final pendingBefore = await persistence.getPendingPoints(activityId);
      expect(pendingBefore.length, 5);

      // Trigger sync
      final success = await syncService.syncPendingPoints();
      expect(success, isTrue);
      expect(repository.uploadedBatches.length, 1);
      expect(repository.uploadedBatches.first.length, 5);
      expect(syncService.lastAckSeq, 5);

      final pendingAfter = await persistence.getPendingPoints(activityId);
      expect(pendingAfter.isEmpty, isTrue);
    });

    test('Handles partial acknowledgement watermark correctly', () async {
      syncService.start(activityId: activityId, syncInterval: const Duration(hours: 1));

      for (int i = 1; i <= 10; i++) {
        await persistence.persistPoint(
          activityId,
          ActivityPointModel(
            seq: i,
            lat: 12.97,
            lng: 77.59,
            ts: DateTime.utc(2026, 11, 12, 19, 0, i),
          ),
        );
      }

      // Simulate server only acknowledging up to seq 6 (gap at seq 7)
      // When upload succeeds:
      repository.simulatedLastSeq = 6;
      final response = await repository.uploadPoints(
        activityId,
        await persistence.getPendingPoints(activityId),
      );
      // Manually set server response watermark
      await persistence.markPointsAcknowledged(activityId, response.lastSeq);

      expect(response.lastSeq, 6);
      final remaining = await persistence.getPendingPoints(activityId);
      expect(remaining.length, 4);
      expect(remaining.first.seq, 7);
      expect(remaining.last.seq, 10);
    });

    test('Handles network failure gracefully and marks status as error', () async {
      syncService.start(activityId: activityId, syncInterval: const Duration(hours: 1));

      await persistence.persistPoint(
        activityId,
        ActivityPointModel(
          seq: 1,
          lat: 12.97,
          lng: 77.59,
          ts: DateTime.utc(2026, 11, 12, 19, 0, 1),
        ),
      );

      repository.shouldFailNextUpload = true;

      final success = await syncService.syncPendingPoints();
      expect(success, isFalse);
      expect(syncService.status, SyncStatus.error);

      // Point must remain pending for retry!
      final pending = await persistence.getPendingPoints(activityId);
      expect(pending.length, 1);
    });

    test('Flush clears all pending points before finish', () async {
      syncService.start(activityId: activityId, syncInterval: const Duration(hours: 1));

      for (int i = 1; i <= 3; i++) {
        await persistence.persistPoint(
          activityId,
          ActivityPointModel(
            seq: i,
            lat: 12.97,
            lng: 77.59,
            ts: DateTime.utc(2026, 11, 12, 19, 0, i),
          ),
        );
      }

      final flushed = await syncService.flush();
      expect(flushed, isTrue);
      expect(syncService.lastAckSeq, 3);
    });
  });
}
