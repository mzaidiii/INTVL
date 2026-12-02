import 'package:flutter/foundation.dart';
import '../../../../features/activity/domain/entities/activity.dart';
import '../../../history/domain/entities/activity_history_item.dart';

@immutable
class ProgressDataPoint {
  final String activityId;
  final DateTime startedAt;
  final double distanceM;
  final double areaClaimedM2;
  final ActivityType activityType;
  final bool isValidatedCapture;

  const ProgressDataPoint({
    required this.activityId,
    required this.startedAt,
    required this.distanceM,
    required this.areaClaimedM2,
    required this.activityType,
    required this.isValidatedCapture,
  });

  double get distanceKm => distanceM / 1000.0;
  double get areaClaimedHa => areaClaimedM2 / 10000.0;

  String get shortDate {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final local = startedAt.toLocal();
    return '${local.day} ${months[local.month - 1]}';
  }
}

@immutable
class ActivityProgressSummary {
  final int totalActivities;
  final int completedCount;
  final int captureCount;
  final int pathOnlyCount;
  final int abandonedCount;
  final double totalDistanceM;
  final double totalAreaClaimedM2;
  final double totalCoveredAreaM2;
  final List<ProgressDataPoint> recentTrendPoints;

  const ActivityProgressSummary({
    this.totalActivities = 0,
    this.completedCount = 0,
    this.captureCount = 0,
    this.pathOnlyCount = 0,
    this.abandonedCount = 0,
    this.totalDistanceM = 0.0,
    this.totalAreaClaimedM2 = 0.0,
    this.totalCoveredAreaM2 = 0.0,
    this.recentTrendPoints = const [],
  });

  factory ActivityProgressSummary.fromHistory(List<ActivityHistoryItem> items) {
    if (items.isEmpty) {
      return const ActivityProgressSummary();
    }

    int completed = 0;
    int captures = 0;
    int pathsOnly = 0;
    int abandoned = 0;
    double distM = 0.0;
    double claimedM2 = 0.0;
    double coveredM2 = 0.0;

    for (final item in items) {
      if (item.isAbandoned) {
        abandoned++;
      } else if (item.isFinished) {
        completed++;
        distM += item.distanceM;
        claimedM2 += item.areaClaimedM2;
        coveredM2 += item.coveredAreaM2;
        if (item.hasClaimedArea) {
          captures++;
        } else {
          pathsOnly++;
        }
      }
    }

    // Build chronological trend points for up to 10 recent completed activities
    final finishedItems = items.where((i) => i.isFinished).toList();
    // finishedItems are usually newest first from API, reverse to make chronological
    final chronological = finishedItems.take(10).toList().reversed.toList();
    final points = chronological.map((i) {
      return ProgressDataPoint(
        activityId: i.activityId,
        startedAt: i.startedAt,
        distanceM: i.distanceM,
        areaClaimedM2: i.areaClaimedM2,
        activityType: i.activityType,
        isValidatedCapture: i.isValidatedCapture,
      );
    }).toList();

    return ActivityProgressSummary(
      totalActivities: items.length,
      completedCount: completed,
      captureCount: captures,
      pathOnlyCount: pathsOnly,
      abandonedCount: abandoned,
      totalDistanceM: distM,
      totalAreaClaimedM2: claimedM2,
      totalCoveredAreaM2: coveredM2,
      recentTrendPoints: points,
    );
  }

  double get captureSuccessRate {
    if (completedCount == 0) return 0.0;
    return (captureCount / completedCount) * 100.0;
  }

  String get formattedTotalDistance {
    if (totalDistanceM >= 1000) {
      return '${(totalDistanceM / 1000).toStringAsFixed(2)} km';
    }
    return '${totalDistanceM.toStringAsFixed(0)} m';
  }

  String get formattedTotalAreaClaimed {
    if (totalAreaClaimedM2 >= 1000000) {
      return '${(totalAreaClaimedM2 / 1000000).toStringAsFixed(2)} km²';
    } else if (totalAreaClaimedM2 >= 10000) {
      return '${(totalAreaClaimedM2 / 10000).toStringAsFixed(2)} ha';
    }
    return '${totalAreaClaimedM2.toStringAsFixed(0)} m²';
  }

  bool get hasData => completedCount > 0;
}
