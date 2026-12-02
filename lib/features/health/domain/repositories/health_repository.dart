import 'package:intvl/features/health/data/models/health_model.dart';

abstract class HealthRepository {
  Future<HealthModel> checkHealth();
}
