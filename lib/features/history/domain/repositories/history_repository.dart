import '../../data/models/activity_history_response.dart';

abstract class HistoryRepository {
  Future<ActivityHistoryResponse> getActivities({int limit = 20, String? cursor});
}
