import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/activity/domain/entities/activity.dart';
import 'package:intvl/features/history/domain/entities/activity_history_item.dart';
import 'package:intvl/features/profile/domain/entities/activity_progress_summary.dart';

void main() {
  group('ActivityHistoryItem Metrics & Status Tests', () {
    test('Correctly identifies captured, path-only, and abandoned activities', () {
      final captured = ActivityHistoryItem(
        activityId: 'act-cap',
        activityType: ActivityType.run,
        status: 'finished',
        startedAt: DateTime(2026, 11, 15, 10, 0),
        finishedAt: DateTime(2026, 11, 15, 10, 30),
        distanceM: 5000.0,
        coveredAreaM2: 30000.0,
        areaClaimedM2: 12000.0,
      );

      expect(captured.isFinished, isTrue);
      expect(captured.isAbandoned, isFalse);
      expect(captured.isValidatedCapture, isTrue);
      expect(captured.isPathRecorded, isFalse);
      expect(captured.hasClaimedArea, isTrue);
      expect(captured.formattedAreaClaimed, '1.20 ha');
      expect(captured.averageSpeedKmh, closeTo(10.0, 0.1));
      expect(captured.formattedSpeed, '10.0 km/h');
      expect(captured.formattedPace, '6\'00" /km');

      final pathOnly = ActivityHistoryItem(
        activityId: 'act-path',
        activityType: ActivityType.walk,
        status: 'finished',
        startedAt: DateTime(2026, 11, 16, 14, 0),
        finishedAt: DateTime(2026, 11, 16, 14, 20),
        distanceM: 2000.0,
        coveredAreaM2: 15000.0,
        areaClaimedM2: 0.0,
      );

      expect(pathOnly.isFinished, isTrue);
      expect(pathOnly.isAbandoned, isFalse);
      expect(pathOnly.isValidatedCapture, isFalse);
      expect(pathOnly.isPathRecorded, isTrue);
      expect(pathOnly.hasClaimedArea, isFalse);
      expect(pathOnly.formattedDistance, '2.00 km');

      final abandoned = ActivityHistoryItem(
        activityId: 'act-ab',
        activityType: ActivityType.walk,
        status: 'abandoned',
        startedAt: DateTime(2026, 11, 17, 8, 0),
        finishedAt: null,
        distanceM: 600.0,
        coveredAreaM2: 4000.0,
        areaClaimedM2: 0.0,
      );

      expect(abandoned.isFinished, isFalse);
      expect(abandoned.isAbandoned, isTrue);
      expect(abandoned.isValidatedCapture, isFalse);
      expect(abandoned.isPathRecorded, isFalse);
    });
  });

  group('ActivityProgressSummary Aggregations Tests', () {
    test('Calculates totals, success rate, and chronological trend points', () {
      final items = [
        // Newest first as from backend API
        ActivityHistoryItem(
          activityId: 'act-3',
          activityType: ActivityType.run,
          status: 'finished',
          startedAt: DateTime(2026, 11, 18, 9, 0),
          finishedAt: DateTime(2026, 11, 18, 9, 30),
          distanceM: 4000.0,
          coveredAreaM2: 25000.0,
          areaClaimedM2: 10000.0,
        ),
        ActivityHistoryItem(
          activityId: 'act-2',
          activityType: ActivityType.walk,
          status: 'abandoned',
          startedAt: DateTime(2026, 11, 17, 10, 0),
          finishedAt: null,
          distanceM: 500.0,
          coveredAreaM2: 3000.0,
          areaClaimedM2: 0.0,
        ),
        ActivityHistoryItem(
          activityId: 'act-1',
          activityType: ActivityType.walk,
          status: 'finished',
          startedAt: DateTime(2026, 11, 16, 7, 0),
          finishedAt: DateTime(2026, 11, 16, 7, 25),
          distanceM: 2000.0,
          coveredAreaM2: 12000.0,
          areaClaimedM2: 0.0,
        ),
      ];

      final summary = ActivityProgressSummary.fromHistory(items);

      expect(summary.totalActivities, 3);
      expect(summary.completedCount, 2);
      expect(summary.captureCount, 1);
      expect(summary.pathOnlyCount, 1);
      expect(summary.abandonedCount, 1);
      expect(summary.totalDistanceM, 6000.0);
      expect(summary.formattedTotalDistance, '6.00 km');
      expect(summary.totalAreaClaimedM2, 10000.0);
      expect(summary.formattedTotalAreaClaimed, '1.00 ha');
      expect(summary.captureSuccessRate, 50.0);
      expect(summary.hasData, isTrue);

      // Trend points should be in chronological order (act-1 then act-3)
      expect(summary.recentTrendPoints.length, 2);
      expect(summary.recentTrendPoints.first.activityId, 'act-1');
      expect(summary.recentTrendPoints.last.activityId, 'act-3');
      expect(summary.recentTrendPoints.last.areaClaimedM2, 10000.0);
    });

    test('Handles empty history cleanly with zeroed safe defaults', () {
      final summary = ActivityProgressSummary.fromHistory([]);

      expect(summary.totalActivities, 0);
      expect(summary.completedCount, 0);
      expect(summary.captureCount, 0);
      expect(summary.captureSuccessRate, 0.0);
      expect(summary.hasData, isFalse);
      expect(summary.recentTrendPoints, isEmpty);
      expect(summary.formattedTotalDistance, '0 m');
      expect(summary.formattedTotalAreaClaimed, '0 m²');
    });
  });
}
