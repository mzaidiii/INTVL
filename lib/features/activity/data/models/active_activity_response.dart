class ActiveActivityResponse {
  final String activityId;
  final String activityType;
  final String status;
  final DateTime startedAt;
  final DateTime? lastPointAt;
  final int lastSeq;
  final DateTime? pausedAt;
  final DateTime? autoEndAt;
  final DateTime? endedAt;
  final String? endReason;

  const ActiveActivityResponse({
    required this.activityId,
    required this.activityType,
    required this.status,
    required this.startedAt,
    this.lastPointAt,
    required this.lastSeq,
    this.pausedAt,
    this.autoEndAt,
    this.endedAt,
    this.endReason,
  });

  factory ActiveActivityResponse.fromJson(Map<String, dynamic> json) {
    return ActiveActivityResponse(
      activityId: json['activity_id'] as String,
      activityType: json['activity_type'] as String? ?? 'walk',
      status: json['status'] as String? ?? 'active',
      startedAt: DateTime.parse(json['started_at'] as String),
      lastPointAt: json['last_point_at'] != null
          ? DateTime.parse(json['last_point_at'] as String)
          : null,
      lastSeq: (json['last_seq'] as num?)?.toInt() ?? 0,
      pausedAt: json['paused_at'] != null
          ? DateTime.parse(json['paused_at'] as String)
          : null,
      autoEndAt: json['auto_end_at'] != null
          ? DateTime.parse(json['auto_end_at'] as String)
          : null,
      endedAt: json['ended_at'] != null
          ? DateTime.parse(json['ended_at'] as String)
          : null,
      endReason: json['end_reason'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'activity_id': activityId,
      'activity_type': activityType,
      'status': status,
      'started_at': startedAt.toUtc().toIso8601String(),
      if (lastPointAt != null) 'last_point_at': lastPointAt!.toUtc().toIso8601String(),
      'last_seq': lastSeq,
      if (pausedAt != null) 'paused_at': pausedAt!.toUtc().toIso8601String(),
      if (autoEndAt != null) 'auto_end_at': autoEndAt!.toUtc().toIso8601String(),
      if (endedAt != null) 'ended_at': endedAt!.toUtc().toIso8601String(),
      if (endReason != null) 'end_reason': endReason,
    };
  }
}
