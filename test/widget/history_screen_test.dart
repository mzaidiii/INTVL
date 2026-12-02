import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/activity/domain/entities/activity.dart';
import 'package:intvl/features/history/data/models/activity_history_response.dart';
import 'package:intvl/features/history/domain/entities/activity_history_item.dart';
import 'package:intvl/features/history/domain/repositories/history_repository.dart';
import 'package:intvl/features/history/presentation/providers/history_provider.dart';
import 'package:intvl/features/history/presentation/screens/history_screen.dart';

class TestHistoryRepo implements HistoryRepository {
  final List<ActivityHistoryItem> items;
  TestHistoryRepo({this.items = const []});

  @override
  Future<ActivityHistoryResponse> getActivities({int limit = 20, String? cursor}) async {
    return ActivityHistoryResponse(items: items);
  }
}

void main() {
  testWidgets('HistoryScreen displays empty state when no activities exist', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyRepositoryProvider.overrideWithValue(TestHistoryRepo(items: [])),
        ],
        child: const MaterialApp(
          home: HistoryScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Activity History'), findsOneWidget);
    expect(find.text('No Activities Yet'), findsOneWidget);
    expect(find.text('Start an Activity'), findsOneWidget);
  });

  testWidgets('HistoryScreen renders activity cards with stats', (tester) async {
    final sampleItems = [
      ActivityHistoryItem(
        activityId: 'act-101',
        activityType: ActivityType.walk,
        status: 'finished',
        startedAt: DateTime(2026, 11, 15, 8, 30),
        finishedAt: DateTime(2026, 11, 15, 9, 0),
        distanceM: 2450.0,
        coveredAreaM2: 20000.0,
        areaClaimedM2: 10500.0,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyRepositoryProvider.overrideWithValue(TestHistoryRepo(items: sampleItems)),
        ],
        child: const MaterialApp(
          home: HistoryScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Activity History'), findsOneWidget);
    expect(find.text('Walk'), findsOneWidget);
    expect(find.text('2.45 km'), findsOneWidget);
    expect(find.text('30m 0s'), findsOneWidget);
    expect(find.text('1.05 ha'), findsOneWidget);
    expect(find.text('Captured'), findsOneWidget);
  });
}
