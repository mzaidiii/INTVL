import '../../../activity/domain/entities/activity.dart';
import '../../domain/entities/activity_history_item.dart';

class ActivityHistoryResponse {
  final List<ActivityHistoryItem> items;
  final String? nextCursor;

  const ActivityHistoryResponse({
    required this.items,
    this.nextCursor,
  });

  factory ActivityHistoryResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List<dynamic>?) ?? [];
    final items = rawItems.map((item) {
      final m = item as Map<String, dynamic>;
      return ActivityHistoryItem(
        activityId: m['activity_id'] as String? ?? '',
        activityType: ActivityType.fromString(m['activity_type'] as String? ?? 'walk'),
        status: m['status'] as String? ?? 'finished',
        startedAt: DateTime.tryParse(m['started_at'] as String? ?? '') ?? DateTime.now(),
        finishedAt: m['finished_at'] != null ? DateTime.tryParse(m['finished_at'] as String) : null,
        distanceM: (m['distance_m'] as num?)?.toDouble() ?? 0.0,
        coveredAreaM2: (m['covered_area_m2'] as num?)?.toDouble() ?? 0.0,
        areaClaimedM2: (m['area_claimed_m2'] as num?)?.toDouble() ?? 0.0,
      );
    }).toList();

    return ActivityHistoryResponse(
      items: items,
      nextCursor: json['next_cursor'] as String?,
    );
  }
}
