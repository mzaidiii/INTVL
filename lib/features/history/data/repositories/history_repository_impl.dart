import '../../domain/repositories/history_repository.dart';
import '../datasources/history_remote_datasource.dart';
import '../models/activity_history_response.dart';

class HistoryRepositoryImpl implements HistoryRepository {
  final HistoryRemoteDataSource _remoteDataSource;

  HistoryRepositoryImpl(this._remoteDataSource);

  @override
  Future<ActivityHistoryResponse> getActivities({int limit = 20, String? cursor}) {
    return _remoteDataSource.getActivities(limit: limit, cursor: cursor);
  }
}
