import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart' hide ActivityType;
import 'package:intvl/features/activity/domain/entities/activity.dart';
import 'package:intvl/features/activity/services/background_location_service.dart';
import 'package:intvl/features/activity/services/gps_tracking_service.dart';

class MockBackgroundLocationService implements BackgroundLocationService {
  final StreamController<Position> _controller = StreamController<Position>.broadcast();
  bool _tracking = false;

  @override
  Stream<Position> get positionStream => _controller.stream;

  @override
  bool get isTracking => _tracking;

  @override
  Future<bool> checkAndRequestPermissions() async => true;

  @override
  Future<void> startTracking() async {
    _tracking = true;
  }

  @override
  Future<void> stopTracking() async {
    _tracking = false;
  }

  void emitPosition(Position position) {
    _controller.add(position);
  }

  void dispose() {
    _controller.close();
  }
}

Position createPosition({
  required double lat,
  required double lng,
  required double accuracy,
  required DateTime timestamp,
  double speed = 1.5,
}) {
  return Position(
    latitude: lat,
    longitude: lng,
    timestamp: timestamp,
    accuracy: accuracy,
    altitude: 0.0,
    altitudeAccuracy: 0.0,
    heading: 0.0,
    headingAccuracy: 0.0,
    speed: speed,
    speedAccuracy: 0.0,
  );
}

void main() {
  group('GpsTrackingService Tests', () {
    late MockBackgroundLocationService mockBgService;
    late GpsTrackingService gpsService;

    setUp(() {
      mockBgService = MockBackgroundLocationService();
      gpsService = GpsTrackingService(mockBgService);
    });

    tearDown(() {
      gpsService.dispose();
      mockBgService.dispose();
    });

    test('Sequence numbers start at 1 and increase monotonically', () async {
      gpsService.initializeTracking(activityType: ActivityType.walk);
      await gpsService.start();

      final points = <int>[];
      final sub = gpsService.onPointRecorded.listen((p) => points.add(p.seq));

      final baseTime = DateTime.utc(2026, 11, 12, 19, 0, 0);

      // Emit fix 1
      mockBgService.emitPosition(createPosition(
        lat: 12.97160,
        lng: 77.59460,
        accuracy: 5.0,
        timestamp: baseTime,
      ));
      await Future.delayed(const Duration(milliseconds: 10));

      // Emit fix 2 (moved north by ~11 meters, 2 seconds later)
      mockBgService.emitPosition(createPosition(
        lat: 12.97170,
        lng: 77.59460,
        accuracy: 4.5,
        timestamp: baseTime.add(const Duration(seconds: 2)),
      ));
      await Future.delayed(const Duration(milliseconds: 10));

      // Emit fix 3 (moved east by ~11 meters, 4 seconds later)
      mockBgService.emitPosition(createPosition(
        lat: 12.97170,
        lng: 77.59470,
        accuracy: 4.0,
        timestamp: baseTime.add(const Duration(seconds: 4)),
      ));
      await Future.delayed(const Duration(milliseconds: 10));

      expect(points, [1, 2, 3]);
      expect(gpsService.currentSeq, 3);
      expect(gpsService.totalDistanceM, greaterThan(15.0));

      await sub.cancel();
    });

    test('Discards GPS fixes with horizontal accuracy > 30 meters', () async {
      gpsService.initializeTracking(activityType: ActivityType.walk);
      await gpsService.start();

      final recorded = <int>[];
      final sub = gpsService.onPointRecorded.listen((p) => recorded.add(p.seq));

      final baseTime = DateTime.utc(2026, 11, 12, 19, 0, 0);

      // Good fix (5m) -> Accepted
      mockBgService.emitPosition(createPosition(
        lat: 12.97160,
        lng: 77.59460,
        accuracy: 5.0,
        timestamp: baseTime,
      ));
      await Future.delayed(const Duration(milliseconds: 10));

      // Inaccurate fix (42m) -> Discarded
      mockBgService.emitPosition(createPosition(
        lat: 12.97170,
        lng: 77.59460,
        accuracy: 42.0,
        timestamp: baseTime.add(const Duration(seconds: 2)),
      ));
      await Future.delayed(const Duration(milliseconds: 10));

      // Another good fix (8m) -> Accepted as seq 2
      mockBgService.emitPosition(createPosition(
        lat: 12.97170,
        lng: 77.59460,
        accuracy: 8.0,
        timestamp: baseTime.add(const Duration(seconds: 4)),
      ));
      await Future.delayed(const Duration(milliseconds: 10));

      expect(recorded, [1, 2]);
      expect(gpsService.currentSeq, 2);

      await sub.cancel();
    });

    test('Discards fixes that violate walking speed ceiling (> 20 km/h)', () async {
      gpsService.initializeTracking(activityType: ActivityType.walk);
      await gpsService.start();

      final recorded = <int>[];
      final sub = gpsService.onPointRecorded.listen((p) => recorded.add(p.seq));

      final baseTime = DateTime.utc(2026, 11, 12, 19, 0, 0);

      // Fix 1
      mockBgService.emitPosition(createPosition(
        lat: 12.97160,
        lng: 77.59460,
        accuracy: 5.0,
        timestamp: baseTime,
      ));
      await Future.delayed(const Duration(milliseconds: 10));

      // Fix 2: 1 second later, jumped ~300 meters (vehicle speed: > 1000 km/h) -> Discarded
      mockBgService.emitPosition(createPosition(
        lat: 12.97460,
        lng: 77.59460,
        accuracy: 5.0,
        timestamp: baseTime.add(const Duration(seconds: 1)),
      ));
      await Future.delayed(const Duration(milliseconds: 10));

      expect(recorded, [1]);
      expect(gpsService.currentSeq, 1);

      await sub.cancel();
    });
  });
}
