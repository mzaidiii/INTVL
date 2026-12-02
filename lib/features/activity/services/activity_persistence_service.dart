import '../domain/entities/activity.dart';
import '../data/datasources/activity_local_datasource.dart';
import '../data/models/activity_point_model.dart';

class ActivityPersistenceService {
  final ActivityLocalDataSource _localDataSource;

  ActivityPersistenceService(this._localDataSource);

  Future<void> saveActiveActivity(Activity activity) {
    return _localDataSource.saveActiveActivity(activity);
  }

  Future<void> updateProgress({
    required String activityId,
    int? currentSeq,
    int? lastAckSeq,
    double? totalDistanceM,
    DateTime? lastPointAt,
    ActivityStatus? status,
    String? finishIdempotencyKey,
    String? abandonIdempotencyKey,
  }) {
    return _localDataSource.updateActivityProgress(
      activityId: activityId,
      currentSeq: currentSeq,
      lastAckSeq: lastAckSeq,
      totalDistanceM: totalDistanceM,
      lastPointAt: lastPointAt,
      status: status,
      finishIdempotencyKey: finishIdempotencyKey,
      abandonIdempotencyKey: abandonIdempotencyKey,
    );
  }

  Future<Activity?> getActiveActivity() {
    return _localDataSource.getActiveActivity();
  }

  Future<void> clearActiveActivity(String activityId) {
    return _localDataSource.clearActiveActivity(activityId);
  }

  Future<void> persistPoint(String activityId, ActivityPointModel point) {
    return _localDataSource.insertPoint(activityId, point);
  }

  Future<void> persistPoints(String activityId, List<ActivityPointModel> points) {
    return _localDataSource.insertPoints(activityId, points);
  }

  Future<List<ActivityPointModel>> getPendingPoints(
    String activityId, {
    int limit = 500,
  }) {
    return _localDataSource.getPendingPoints(activityId, limit: limit);
  }

  Future<List<ActivityPointModel>> getPointsFromSeq(
    String activityId,
    int fromSeq,
  ) {
    return _localDataSource.getPointsFromSeq(activityId, fromSeq);
  }

  Future<List<ActivityPointModel>> getAllPoints(String activityId) {
    return _localDataSource.getAllPoints(activityId);
  }

  Future<void> markPointsAcknowledged(String activityId, int upToSeq) {
    return _localDataSource.markPointsAcknowledged(activityId, upToSeq);
  }

  Future<int> getPointCount(String activityId) {
    return _localDataSource.getPointCount(activityId);
  }
}
