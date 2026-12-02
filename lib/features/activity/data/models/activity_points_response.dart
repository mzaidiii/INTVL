class ActivityPointsResponse {
  final int accepted;
  final int lastSeq;
  final String status;
  final String? endReason;
  final int? idleForS;
  final int? autoEndInS;

  const ActivityPointsResponse({
    required this.accepted,
    required this.lastSeq,
    this.status = 'active',
    this.endReason,
    this.idleForS,
    this.autoEndInS,
  });

  factory ActivityPointsResponse.fromJson(Map<String, dynamic> json) {
    return ActivityPointsResponse(
      accepted: (json['accepted'] as num?)?.toInt() ?? 0,
      lastSeq: (json['last_seq'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'active',
      endReason: json['end_reason'] as String?,
      idleForS: (json['idle_for_s'] as num?)?.toInt(),
      autoEndInS: (json['auto_end_in_s'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'accepted': accepted,
      'last_seq': lastSeq,
      'status': status,
      if (endReason != null) 'end_reason': endReason,
      if (idleForS != null) 'idle_for_s': idleForS,
      if (autoEndInS != null) 'auto_end_in_s': autoEndInS,
    };
  }
}
