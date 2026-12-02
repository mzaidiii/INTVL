import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/activity_result_model.dart';
import '../../domain/entities/activity.dart';
import 'activity_tracking_provider.dart';

enum TerritoryClaimStatus {
  idle,
  submitting,
  processing,
  validated,
  rejected,
  flagged,
  error;

  bool get isProcessing => this == TerritoryClaimStatus.processing;
  bool get isValidated => this == TerritoryClaimStatus.validated;
  bool get isRejected => this == TerritoryClaimStatus.rejected;
  bool get isFlagged => this == TerritoryClaimStatus.flagged;
  bool get isTerminal =>
      this == TerritoryClaimStatus.validated ||
      this == TerritoryClaimStatus.rejected ||
      this == TerritoryClaimStatus.flagged ||
      this == TerritoryClaimStatus.error;
}

class TerritoryClaimState {
  final TerritoryClaimStatus status;
  final String? activityId;
  final ActivityResultModel? result;
  final String? errorMessage;
  final int pollAttempts;

  const TerritoryClaimState({
    this.status = TerritoryClaimStatus.idle,
    this.activityId,
    this.result,
    this.errorMessage,
    this.pollAttempts = 0,
  });

  bool get isClaimActive =>
      status == TerritoryClaimStatus.submitting ||
      status == TerritoryClaimStatus.processing;

  TerritoryClaimState copyWith({
    TerritoryClaimStatus? status,
    String? activityId,
    ActivityResultModel? result,
    String? errorMessage,
    int? pollAttempts,
    bool clearError = false,
  }) {
    return TerritoryClaimState(
      status: status ?? this.status,
      activityId: activityId ?? this.activityId,
      result: result ?? this.result,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      pollAttempts: pollAttempts ?? this.pollAttempts,
    );
  }
}

class TerritoryClaimNotifier extends StateNotifier<TerritoryClaimState> {
  TerritoryClaimNotifier() : super(const TerritoryClaimState());

  TerritoryClaimStatus get currentStatus => state.status;
  bool get isSubmitting => state.status == TerritoryClaimStatus.submitting;
  bool get isIdle => state.status == TerritoryClaimStatus.idle;

  void setSubmitting(String activityId) {
    state = TerritoryClaimState(
      status: TerritoryClaimStatus.submitting,
      activityId: activityId,
    );
  }

  void setProcessing({required String activityId, int pollAttempts = 0}) {
    state = state.copyWith(
      status: TerritoryClaimStatus.processing,
      activityId: activityId,
      pollAttempts: pollAttempts,
      clearError: true,
    );
  }

  void setClaimResult(ActivityResultModel result) {
    TerritoryClaimStatus status;
    if (result.isValidated) {
      status = TerritoryClaimStatus.validated;
    } else if (result.isRejected) {
      status = TerritoryClaimStatus.rejected;
    } else if (result.isFlagged) {
      status = TerritoryClaimStatus.flagged;
    } else {
      status = TerritoryClaimStatus.error;
    }

    state = TerritoryClaimState(
      status: status,
      activityId: result.activityId,
      result: result,
      pollAttempts: state.pollAttempts,
    );
  }

  void setError(String message) {
    state = state.copyWith(
      status: TerritoryClaimStatus.error,
      errorMessage: message,
    );
  }

  void reset() {
    state = const TerritoryClaimState(status: TerritoryClaimStatus.idle);
  }
}

final territoryClaimProvider =
    StateNotifierProvider<TerritoryClaimNotifier, TerritoryClaimState>((ref) {
  final notifier = TerritoryClaimNotifier();

  // Keep claim provider synchronized with activity tracking lifecycle
  ref.listen(activityTrackingProvider, (previous, next) {
    if (next.status == ActivityStatus.finishing && !notifier.isSubmitting) {
      final actId = next.activity?.activityId;
      if (actId != null) notifier.setSubmitting(actId);
    } else if (next.status == ActivityStatus.processing) {
      final actId = next.activity?.activityId;
      if (actId != null) notifier.setProcessing(activityId: actId);
    } else if (next.status == ActivityStatus.completed &&
        next.lastResult != null) {
      notifier.setClaimResult(next.lastResult!);
    } else if (next.status == ActivityStatus.error &&
        next.errorMessage != null &&
        previous?.status == ActivityStatus.finishing) {
      notifier.setError(next.errorMessage!);
    } else if (next.status == ActivityStatus.idle && !notifier.isIdle) {
      notifier.reset();
    }
  });

  return notifier;
});
