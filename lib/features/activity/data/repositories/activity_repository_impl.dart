import '../../domain/entities/activity.dart';
import '../../domain/repositories/activity_repository.dart';
import '../datasources/activity_remote_datasource.dart';
import '../models/active_activity_response.dart';
import '../models/activity_pause_response.dart';
import '../models/activity_point_model.dart';
import '../models/activity_points_response.dart';
import '../models/activity_result_model.dart';
import '../models/activity_start_response.dart';

class ActivityRepositoryImpl implements ActivityRepository {
  final ActivityRemoteDataSource _remoteDataSource;

  ActivityRepositoryImpl(this._remoteDataSource);

  @override
  Future<ActiveActivityResponse?> getActiveActivity() {
    return _remoteDataSource.getActiveActivity();
  }

  @override
  Future<ActivityStartResponse> startActivity(
    ActivityType type,
    String idempotencyKey,
  ) {
    return _remoteDataSource.startActivity(
      type: type,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<ActivityPointsResponse> uploadPoints(
    String activityId,
    List<ActivityPointModel> points,
  ) {
    return _remoteDataSource.uploadPoints(
      activityId: activityId,
      points: points,
    );
  }

  @override
  Future<ActivityPauseResponse> pauseActivity(
    String activityId, {
    required int lastSeq,
    required String idempotencyKey,
  }) {
    return _remoteDataSource.pauseActivity(
      activityId: activityId,
      lastSeq: lastSeq,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<bool> resumeActivity(
    String activityId, {
    required String idempotencyKey,
  }) {
    return _remoteDataSource.resumeActivity(
      activityId: activityId,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<ActivityResultModel> finishActivity(
    String activityId, {
    required int expectedLastSeq,
    required String idempotencyKey,
    String? integrityToken,
    Map<String, dynamic>? deviceMeta,
  }) {
    return _remoteDataSource.finishActivity(
      activityId: activityId,
      expectedLastSeq: expectedLastSeq,
      idempotencyKey: idempotencyKey,
      integrityToken: integrityToken,
      deviceMeta: deviceMeta,
    );
  }

  @override
  Future<ActivityResultModel> getActivityDetails(String activityId) {
    return _remoteDataSource.getActivityDetails(activityId);
  }

  @override
  Future<bool> abandonActivity(
    String activityId,
    String idempotencyKey,
  ) {
    return _remoteDataSource.abandonActivity(
      activityId: activityId,
      idempotencyKey: idempotencyKey,
    );
  }
}
