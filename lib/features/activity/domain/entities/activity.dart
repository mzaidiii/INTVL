enum ActivityType {
  walk,
  run;

  String get displayName => this == ActivityType.walk ? 'Walk' : 'Run';

  String toJson() => name;

  static ActivityType fromString(String value) {
    return value.toLowerCase() == 'run' ? ActivityType.run : ActivityType.walk;
  }
}

enum ActivityStatus {
  idle,
  starting,
  active,
  paused,
  stale,
  finishing,
  processing,
  completed,
  abandoning,
  abandoned,
  error;

  bool get isActiveOrFinishing =>
      this == ActivityStatus.active ||
      this == ActivityStatus.paused ||
      this == ActivityStatus.stale ||
      this == ActivityStatus.finishing ||
      this == ActivityStatus.processing;

  bool get isPaused => this == ActivityStatus.paused;
  bool get isStale => this == ActivityStatus.stale;
}

class Activity {
  final String activityId;
  final ActivityType activityType;
  final ActivityStatus status;
  final DateTime startedAt;
  final DateTime? lastPointAt;
  final int currentSeq;
  final int lastAckSeq;
  final double totalDistanceM;
  final String? integrityNonce;
  final String? startIdempotencyKey;
  final String? finishIdempotencyKey;
  final String? abandonIdempotencyKey;

  const Activity({
    required this.activityId,
    required this.activityType,
    this.status = ActivityStatus.active,
    required this.startedAt,
    this.lastPointAt,
    this.currentSeq = 0,
    this.lastAckSeq = 0,
    this.totalDistanceM = 0.0,
    this.integrityNonce,
    this.startIdempotencyKey,
    this.finishIdempotencyKey,
    this.abandonIdempotencyKey,
  });

  Activity copyWith({
    String? activityId,
    ActivityType? activityType,
    ActivityStatus? status,
    DateTime? startedAt,
    DateTime? lastPointAt,
    int? currentSeq,
    int? lastAckSeq,
    double? totalDistanceM,
    String? integrityNonce,
    String? startIdempotencyKey,
    String? finishIdempotencyKey,
    String? abandonIdempotencyKey,
  }) {
    return Activity(
      activityId: activityId ?? this.activityId,
      activityType: activityType ?? this.activityType,
      status: status ?? this.status,
      startedAt: startedAt ?? this.startedAt,
      lastPointAt: lastPointAt ?? this.lastPointAt,
      currentSeq: currentSeq ?? this.currentSeq,
      lastAckSeq: lastAckSeq ?? this.lastAckSeq,
      totalDistanceM: totalDistanceM ?? this.totalDistanceM,
      integrityNonce: integrityNonce ?? this.integrityNonce,
      startIdempotencyKey: startIdempotencyKey ?? this.startIdempotencyKey,
      finishIdempotencyKey: finishIdempotencyKey ?? this.finishIdempotencyKey,
      abandonIdempotencyKey: abandonIdempotencyKey ?? this.abandonIdempotencyKey,
    );
  }
}
