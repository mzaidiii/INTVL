import 'package:intvl/features/health/data/datasources/health_remote_datasource.dart';
import 'package:intvl/features/health/data/models/health_model.dart';
import 'package:intvl/features/health/domain/repositories/health_repository.dart';

class HealthRepositoryImpl implements HealthRepository {
  final HealthRemoteDataSource _remoteDataSource;

  HealthRepositoryImpl(this._remoteDataSource);

  @override
  Future<HealthModel> checkHealth() async {
    return await _remoteDataSource.getHealth();
  }
}
