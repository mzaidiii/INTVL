import 'package:geolocator/geolocator.dart';
import '../../domain/entities/activity.dart';
import '../../data/models/activity_point_model.dart';
import '../../data/models/activity_result_model.dart';
import '../../services/activity_sync_service.dart';
import '../../services/gps_tracking_service.dart';

class ActivityTrackingState {
  final Activity? activity;
  final ActivityStatus status;
  final GpsAccuracyStatus gpsAccuracy;
  final SyncStatus syncStatus;
  final Position? currentPosition;
  final DateTime? lastPointAt;
  final List<ActivityPointModel> routePoints;
  final double distanceM;
  final int currentSeq;
  final int lastAckSeq;
  final int pendingPointsCount;
  final String? errorMessage;
  final ActivityResultModel? lastResult;
  final int? idleForS;
  final int? autoEndInS;
  final String? endReason;
  final DateTime? pausedAt;
  final DateTime? autoEndAt;

  const ActivityTrackingState({
    this.activity,
    this.status = ActivityStatus.idle,
    this.gpsAccuracy = GpsAccuracyStatus.searching,
    this.syncStatus = SyncStatus.idle,
    this.currentPosition,
    this.lastPointAt,
    this.routePoints = const [],
    this.distanceM = 0.0,
    this.currentSeq = 0,
    this.lastAckSeq = 0,
    this.pendingPointsCount = 0,
    this.errorMessage,
    this.lastResult,
    this.idleForS,
    this.autoEndInS,
    this.endReason,
    this.pausedAt,
    this.autoEndAt,
  });

  bool get isTracking =>
      status == ActivityStatus.active ||
      status == ActivityStatus.paused ||
      status == ActivityStatus.stale ||
      status == ActivityStatus.finishing ||
      status == ActivityStatus.processing;

  bool get isPaused => status == ActivityStatus.paused;
  bool get isStale => status == ActivityStatus.stale;

  String get formattedAutoEndCountdown {
    final s = autoEndInS ?? 0;
    final mins = s ~/ 60;
    final secs = s % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  Duration get elapsedDuration {
    if (activity == null) return Duration.zero;
    return DateTime.now().toUtc().difference(activity!.startedAt);
  }

  String get formattedDuration {
    final duration = elapsedDuration;
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String get formattedDistance {
    if (distanceM >= 1000) {
      return '${(distanceM / 1000).toStringAsFixed(2)} km';
    }
    return '${distanceM.toStringAsFixed(0)} m';
  }

  /// Distance in metres from current/last point back to the loop start point.
  double? get distanceToStartM {
    if (routePoints.length < 2) return null;
    final first = routePoints.first;
    final last = routePoints.last;
    return Geolocator.distanceBetween(
      first.lat,
      first.lng,
      last.lat,
      last.lng,
    );
  }

  /// True when enough points & distance are recorded and end is within 25m of start.
  bool get canCloseLoop {
    final d = distanceToStartM;
    return d != null && d <= 25.0 && distanceM >= 50.0 && routePoints.length >= 4;
  }

  ActivityTrackingState copyWith({
    Activity? activity,
    ActivityStatus? status,
    GpsAccuracyStatus? gpsAccuracy,
    SyncStatus? syncStatus,
    Position? currentPosition,
    DateTime? lastPointAt,
    List<ActivityPointModel>? routePoints,
    double? distanceM,
    int? currentSeq,
    int? lastAckSeq,
    int? pendingPointsCount,
    String? errorMessage,
    ActivityResultModel? lastResult,
    int? idleForS,
    int? autoEndInS,
    String? endReason,
    DateTime? pausedAt,
    DateTime? autoEndAt,
    bool clearError = false,
    bool clearDwell = false,
    bool clearPauseTimes = false,
  }) {
    return ActivityTrackingState(
      activity: activity ?? this.activity,
      status: status ?? this.status,
      gpsAccuracy: gpsAccuracy ?? this.gpsAccuracy,
      syncStatus: syncStatus ?? this.syncStatus,
      currentPosition: currentPosition ?? this.currentPosition,
      lastPointAt: lastPointAt ?? this.lastPointAt,
      routePoints: routePoints ?? this.routePoints,
      distanceM: distanceM ?? this.distanceM,
      currentSeq: currentSeq ?? this.currentSeq,
      lastAckSeq: lastAckSeq ?? this.lastAckSeq,
      pendingPointsCount: pendingPointsCount ?? this.pendingPointsCount,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lastResult: lastResult ?? this.lastResult,
      idleForS: clearDwell ? null : (idleForS ?? this.idleForS),
      autoEndInS: clearDwell ? null : (autoEndInS ?? this.autoEndInS),
      endReason: endReason ?? this.endReason,
      pausedAt: clearPauseTimes ? null : (pausedAt ?? this.pausedAt),
      autoEndAt: clearPauseTimes ? null : (autoEndAt ?? this.autoEndAt),
    );
  }
}
