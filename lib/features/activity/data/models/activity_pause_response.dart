class ActivityPauseResponse {
  final String activityId;
  final String status;
  final DateTime pausedAt;
  final DateTime? autoEndAt;

  const ActivityPauseResponse({
    required this.activityId,
    required this.status,
    required this.pausedAt,
    this.autoEndAt,
  });

  factory ActivityPauseResponse.fromJson(Map<String, dynamic> json) {
    return ActivityPauseResponse(
      activityId: json['activity_id'] as String,
      status: json['status'] as String? ?? 'paused',
      pausedAt: json['paused_at'] != null
          ? DateTime.parse(json['paused_at'] as String)
          : DateTime.now().toUtc(),
      autoEndAt: json['auto_end_at'] != null
          ? DateTime.parse(json['auto_end_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'activity_id': activityId,
      'status': status,
      'paused_at': pausedAt.toUtc().toIso8601String(),
      if (autoEndAt != null) 'auto_end_at': autoEndAt!.toUtc().toIso8601String(),
    };
  }
}
