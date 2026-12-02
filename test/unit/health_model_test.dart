import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/health/data/models/health_model.dart';

void main() {
  group('HealthModel', () {
    test('deserializes correctly from backend JSON', () {
      final json = {
        'status': 'ok',
        'database': 'connected',
        'postgis_version': '3.6.2',
      };

      final model = HealthModel.fromJson(json);

      expect(model.status, 'ok');
      expect(model.database, 'connected');
      expect(model.postgisVersion, '3.6.2');
    });

    test('serializes correctly to JSON', () {
      const model = HealthModel(
        status: 'ok',
        database: 'connected',
        postgisVersion: '3.6.2',
      );

      final json = model.toJson();

      expect(json['status'], 'ok');
      expect(json['database'], 'connected');
      expect(json['postgis_version'], '3.6.2');
    });

    test('supports copyWith and equality', () {
      const model1 = HealthModel(
        status: 'ok',
        database: 'connected',
        postgisVersion: '3.6.2',
      );

      final model2 = model1.copyWith(status: 'degraded');
      expect(model2.status, 'degraded');
      expect(model2.database, 'connected');
      expect(model1 == model1.copyWith(), true);
    });
  });
}
