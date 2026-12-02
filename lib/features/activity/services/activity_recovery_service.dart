import '../../../core/utils/logger.dart';
import '../domain/entities/activity.dart';
import '../domain/repositories/activity_repository.dart';
import '../data/models/active_activity_response.dart';
import '../data/models/activity_result_model.dart';
import 'activity_persistence_service.dart';

enum RecoveryOutcome {
  noActivity,
  matchedAndRestored,
  restoredFromBackend,
  restoredProcessing,
  finishedOnBackend,
  cleanedOrphanLocal,
  error,
}

class RecoveryResult {
  final RecoveryOutcome outcome;
  final Activity? activity;
  final ActivityResultModel? result;
  final String? message;
  final String? endReason;

  const RecoveryResult({
    required this.outcome,
    this.activity,
    this.result,
    this.message,
    this.endReason,
  });
}

class ActivityRecoveryService {
  final ActivityRepository _activityRepository;
  final ActivityPersistenceService _persistenceService;

  ActivityRecoveryService(
    this._activityRepository,
    this._persistenceService,
  );

  /// Performs full startup reconciliation between local SQLite database and backend.
  Future<RecoveryResult> checkAndRecoverActivity() async {
    try {
      final localActivity = await _persistenceService.getActiveActivity();
      ActiveActivityResponse? remoteActivity;

      try {
        remoteActivity = await _activityRepository.getActiveActivity();
      } catch (e) {
        appLogger.w('Failed to check remote active activity (offline/network error): $e');
        // If offline and we have local activity, keep it so user doesn't lose their session!
        if (localActivity != null && localActivity.status.isActiveOrFinishing) {
          return RecoveryResult(
            outcome: localActivity.status == ActivityStatus.processing
                ? RecoveryOutcome.restoredProcessing
                : RecoveryOutcome.matchedAndRestored,
            activity: localActivity,
            message: 'Recovered local activity in offline mode.',
          );
        }
        return const RecoveryResult(outcome: RecoveryOutcome.noActivity);
      }

      // Case 1: Neither exists
      if (localActivity == null && remoteActivity == null) {
        return const RecoveryResult(outcome: RecoveryOutcome.noActivity);
      }

      // Case 2: Both exist and match
      if (localActivity != null &&
          remoteActivity != null &&
          localActivity.activityId == remoteActivity.activityId) {
        // Reconcile sequence numbers
        final reconciledAckSeq = remoteActivity.lastSeq > localActivity.lastAckSeq
            ? remoteActivity.lastSeq
            : localActivity.lastAckSeq;

        await _persistenceService.markPointsAcknowledged(
          localActivity.activityId,
          reconciledAckSeq,
        );

        final mappedStatus = _mapRemoteStatus(remoteActivity.status);
        final updatedActivity = localActivity.copyWith(
          status: mappedStatus,
          lastAckSeq: reconciledAckSeq,
          lastPointAt: remoteActivity.lastPointAt ?? localActivity.lastPointAt,
        );

        await _persistenceService.updateProgress(
          activityId: updatedActivity.activityId,
          status: mappedStatus,
          lastAckSeq: reconciledAckSeq,
          lastPointAt: updatedActivity.lastPointAt,
        );

        appLogger.i('Successfully reconciled active activity: ${updatedActivity.activityId} (status: ${mappedStatus.name})');
        return RecoveryResult(
          outcome: RecoveryOutcome.matchedAndRestored,
          activity: updatedActivity,
          endReason: remoteActivity.endReason,
          message: 'Active activity recovered and synchronized.',
        );
      }

      // Case 3: Remote exists, but no local record
      if (localActivity == null && remoteActivity != null) {
        final mappedStatus = _mapRemoteStatus(remoteActivity.status);
        final newLocalActivity = Activity(
          activityId: remoteActivity.activityId,
          activityType: ActivityType.fromString(remoteActivity.activityType),
          status: mappedStatus,
          startedAt: remoteActivity.startedAt,
          lastPointAt: remoteActivity.lastPointAt,
          currentSeq: remoteActivity.lastSeq,
          lastAckSeq: remoteActivity.lastSeq,
        );

        await _persistenceService.saveActiveActivity(newLocalActivity);
        appLogger.i('Restored active activity from backend: ${newLocalActivity.activityId} (status: ${mappedStatus.name})');
        return RecoveryResult(
          outcome: RecoveryOutcome.restoredFromBackend,
          activity: newLocalActivity,
          endReason: remoteActivity.endReason,
          message: 'Restored active activity session from cloud.',
        );
      }

      // Case 4: Local exists, but remote is not in active state (e.g. processing, finished, or abandoned)
      if (localActivity != null && remoteActivity == null) {
        // Check if the activity was finishing or processing when the app closed
        if (localActivity.status == ActivityStatus.finishing ||
            localActivity.status == ActivityStatus.processing ||
            localActivity.finishIdempotencyKey != null) {
          try {
            final details = await _activityRepository
                .getActivityDetails(localActivity.activityId);
            if (details.isProcessing) {
              final processingActivity = localActivity.copyWith(
                status: ActivityStatus.processing,
              );
              await _persistenceService.updateProgress(
                activityId: localActivity.activityId,
                status: ActivityStatus.processing,
              );
              appLogger.i(
                'Recovered in-flight processing activity: ${localActivity.activityId}',
              );
              return RecoveryResult(
                outcome: RecoveryOutcome.restoredProcessing,
                activity: processingActivity,
                result: details,
                message:
                    'Activity claim is currently being processed on the server.',
              );
            } else if (details.isFinished) {
              appLogger.i(
                'Recovered finished activity claim from server: ${localActivity.activityId}',
              );
              return RecoveryResult(
                outcome: RecoveryOutcome.finishedOnBackend,
                activity: localActivity.copyWith(status: ActivityStatus.completed),
                result: details,
                message: 'Activity processing concluded on the server.',
              );
            }
          } catch (e) {
            appLogger.w(
              'Failed to check details for processing activity ${localActivity.activityId}: $e',
            );
            return RecoveryResult(
              outcome: RecoveryOutcome.restoredProcessing,
              activity: localActivity.copyWith(status: ActivityStatus.processing),
              message: 'Preserved processing activity in offline mode.',
            );
          }
        }

        appLogger.w(
          'Local activity ${localActivity.activityId} not found on backend. Clearing local state.',
        );
        await _persistenceService.clearActiveActivity(localActivity.activityId);
        return const RecoveryResult(
          outcome: RecoveryOutcome.cleanedOrphanLocal,
          message: 'Previous activity was concluded or timed out on server.',
        );
      }

      // Case 5: Different activity IDs
      if (localActivity != null && remoteActivity != null) {
        appLogger.w(
          'Activity ID mismatch. Local: ${localActivity.activityId}, Remote: ${remoteActivity.activityId}',
        );
        await _persistenceService.clearActiveActivity(localActivity.activityId);
        final mappedStatus = _mapRemoteStatus(remoteActivity.status);
        final newLocal = Activity(
          activityId: remoteActivity.activityId,
          activityType: ActivityType.fromString(remoteActivity.activityType),
          status: mappedStatus,
          startedAt: remoteActivity.startedAt,
          lastPointAt: remoteActivity.lastPointAt,
          currentSeq: remoteActivity.lastSeq,
          lastAckSeq: remoteActivity.lastSeq,
        );
        await _persistenceService.saveActiveActivity(newLocal);
        return RecoveryResult(
          outcome: RecoveryOutcome.restoredFromBackend,
          activity: newLocal,
          endReason: remoteActivity.endReason,
          message: 'Synced with new active session from cloud.',
        );
      }

      return const RecoveryResult(outcome: RecoveryOutcome.noActivity);
    } catch (e) {
      appLogger.e('Error during activity recovery: $e');
      return RecoveryResult(
        outcome: RecoveryOutcome.error,
        message: 'Recovery check failed: $e',
      );
    }
  }

  ActivityStatus _mapRemoteStatus(String status) {
    switch (status.toLowerCase()) {
      case 'paused':
        return ActivityStatus.paused;
      case 'stale':
        return ActivityStatus.stale;
      default:
        return ActivityStatus.active;
    }
  }
}
