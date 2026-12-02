class ActivityStartResponse {
  final String activityId;
  final String status;
  final String integrityNonce;
  final DateTime startedAt;

  const ActivityStartResponse({
    required this.activityId,
    required this.status,
    required this.integrityNonce,
    required this.startedAt,
  });

  factory ActivityStartResponse.fromJson(Map<String, dynamic> json) {
    return ActivityStartResponse(
      activityId: json['activity_id'] as String,
      status: json['status'] as String,
      integrityNonce: json['integrity_nonce'] as String? ?? '',
      startedAt: DateTime.parse(json['started_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'activity_id': activityId,
      'status': status,
      'integrity_nonce': integrityNonce,
      'started_at': startedAt.toUtc().toIso8601String(),
    };
  }
}
