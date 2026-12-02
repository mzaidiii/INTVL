import '../../data/models/active_activity_response.dart';
import '../../data/models/activity_pause_response.dart';
import '../../data/models/activity_point_model.dart';
import '../../data/models/activity_points_response.dart';
import '../../data/models/activity_result_model.dart';
import '../../data/models/activity_start_response.dart';
import '../entities/activity.dart';

abstract class ActivityRepository {
  /// Checks whether an active activity exists on the backend.
  /// Returns null if 204 No Content.
  Future<ActiveActivityResponse?> getActiveActivity();

  /// Starts a new tracking activity.
  Future<ActivityStartResponse> startActivity(
    ActivityType type,
    String idempotencyKey,
  );

  /// Streams a batch of sequential GPS points.
  Future<ActivityPointsResponse> uploadPoints(
    String activityId,
    List<ActivityPointModel> points,
  );

  /// Pauses an active tracking session.
  Future<ActivityPauseResponse> pauseActivity(
    String activityId, {
    required int lastSeq,
    required String idempotencyKey,
  });

  /// Resumes a paused tracking session.
  Future<bool> resumeActivity(
    String activityId, {
    required String idempotencyKey,
  });

  /// Concludes the activity, validating loop closure and anti-cheat.
  Future<ActivityResultModel> finishActivity(
    String activityId, {
    required int expectedLastSeq,
    required String idempotencyKey,
    String? integrityToken,
    Map<String, dynamic>? deviceMeta,
  });

  /// Queries activity result or processing status.
  Future<ActivityResultModel> getActivityDetails(String activityId);

  /// Abandons an active activity without claiming territory.
  Future<bool> abandonActivity(
    String activityId,
    String idempotencyKey,
  );
}
