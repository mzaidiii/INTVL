import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/activity/data/models/activity_result_model.dart';
import 'package:intvl/features/activity/domain/entities/activity.dart';
import 'package:intvl/features/activity/presentation/providers/activity_tracking_provider.dart';
import 'package:intvl/features/activity/presentation/providers/activity_tracking_state.dart';
import 'package:intvl/features/activity/presentation/screens/activity_result_screen.dart';
import 'package:intvl/features/activity/presentation/widgets/activity_controls.dart';
import 'package:intvl/features/activity/presentation/widgets/activity_stats_card.dart';
import 'package:intvl/features/activity/presentation/widgets/activity_status_indicator.dart';
import 'package:intvl/features/activity/services/activity_sync_service.dart';
import 'package:intvl/features/activity/services/gps_tracking_service.dart';

void main() {
  group('Activity UI Widgets Tests', () {
    testWidgets('ActivityStatusIndicator displays GPS and Cloud Sync status', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ActivityStatusIndicator(
              gpsStatus: GpsAccuracyStatus.good,
              syncStatus: SyncStatus.synced,
            ),
          ),
        ),
      );

      expect(find.text('High Accuracy'), findsOneWidget);
      expect(find.text('Synced with Cloud'), findsOneWidget);
    });

    testWidgets('ActivityStatsCard renders formatted distance and duration', (tester) async {
      final state = ActivityTrackingState(
        activity: Activity(
          activityId: 'test-123',
          activityType: ActivityType.run,
          status: ActivityStatus.active,
          startedAt: DateTime.now().subtract(const Duration(minutes: 5, seconds: 30)),
        ),
        distanceM: 1450.0,
        currentSeq: 25,
        lastAckSeq: 20,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ActivityStatsCard(state: state),
          ),
        ),
      );

      expect(find.text('RUN'), findsOneWidget);
      expect(find.text('1.45 km'), findsOneWidget);
      expect(find.text('Pts: 25 • Ack: 20'), findsOneWidget);
      expect(find.text('DURATION'), findsOneWidget);
      expect(find.text('DISTANCE'), findsOneWidget);
    });

    testWidgets('ActivityControls shows confirm dialog when Abandon is pressed', (tester) async {
      bool abandonCalled = false;
      bool finishCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ActivityControls(
              isLoading: false,
              onFinish: () => finishCalled = true,
              onAbandon: () => abandonCalled = true,
            ),
          ),
        ),
      );

      expect(find.text('Finish Run'), findsOneWidget);
      expect(find.text('Abandon'), findsOneWidget);

      // Tap Abandon
      await tester.tap(find.text('Abandon'));
      await tester.pumpAndSettle();

      // Dialog should appear
      expect(find.text('Abandon Walk?'), findsOneWidget);
      expect(find.text('Keep Going'), findsOneWidget);

      // Tap Confirm Abandon inside dialog
      final dialogAbandon = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Abandon'),
      );
      await tester.tap(dialogAbandon);
      await tester.pumpAndSettle();

      expect(abandonCalled, isTrue);
      expect(finishCalled, isFalse);
    });

    testWidgets('ActivityResultScreen renders validated outcome with territory area', (tester) async {
      final container = ProviderContainer(
        overrides: [
          activityTrackingProvider.overrideWith(
            (ref) => FakeActivityTrackingNotifier(
              ActivityTrackingState(
                status: ActivityStatus.completed,
                lastResult: const ActivityResultModel(
                  activityId: 'result-act-1',
                  status: 'finished',
                  result: 'validated',
                  areaClaimedM2: 12500.0,
                  distanceM: 2100.0,
                  coveredAreaM2: 18000.0,
                ),
              ),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: ActivityResultScreen(),
          ),
        ),
      );

      expect(find.text('Territory Captured!'), findsOneWidget);
      expect(find.text('1.25 ha'), findsOneWidget);
      expect(find.text('2.10 km'), findsOneWidget);
      expect(find.text('Back to Territory Map'), findsOneWidget);
    });
  });
}

class FakeActivityTrackingNotifier extends StateNotifier<ActivityTrackingState>
    implements ActivityTrackingNotifier {
  FakeActivityTrackingNotifier(super.state);

  @override
  Future<void> checkStartupRecovery() async {}
  @override
  Future<bool> startActivity(ActivityType type) async => true;
  @override
  Future<ActivityResultModel?> finishActivity() async => null;
  @override
  Future<bool> abandonActivity() async => true;
  @override
  void resetToIdle() {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
