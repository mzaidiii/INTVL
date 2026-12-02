import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../history/presentation/providers/history_provider.dart';
import '../../domain/entities/activity_progress_summary.dart';

final activityProgressProvider = Provider<ActivityProgressSummary>((ref) {
  final historyState = ref.watch(historyProvider);
  return ActivityProgressSummary.fromHistory(historyState.items);
});
