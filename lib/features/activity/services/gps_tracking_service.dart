import 'dart:async';
import 'package:geolocator/geolocator.dart' hide ActivityType;
import '../../../core/utils/logger.dart';
import '../domain/entities/activity.dart';
import '../data/models/activity_point_model.dart';
import 'background_location_service.dart';

enum GpsAccuracyStatus {
  searching,
  good,
  fair,
  poor;

  String get displayName {
    switch (this) {
      case GpsAccuracyStatus.searching:
        return 'Searching GPS...';
      case GpsAccuracyStatus.good:
        return 'High Accuracy';
      case GpsAccuracyStatus.fair:
        return 'Fair Accuracy';
      case GpsAccuracyStatus.poor:
        return 'Weak GPS Signal';
    }
  }
}

class GpsTrackingService {
  final BackgroundLocationService _backgroundLocationService;
  StreamSubscription<Position>? _subscription;

  final StreamController<ActivityPointModel> _pointStreamController =
      StreamController<ActivityPointModel>.broadcast();
  final StreamController<GpsAccuracyStatus> _accuracyStatusController =
      StreamController<GpsAccuracyStatus>.broadcast();

  ActivityType _activityType = ActivityType.walk;
  int _currentSeq = 0;
  double _totalDistanceM = 0.0;
  Position? _lastValidPosition;
  DateTime? _lastPointTimestamp;
  GpsAccuracyStatus _accuracyStatus = GpsAccuracyStatus.searching;

  final List<ActivityPointModel> _routePoints = [];

  GpsTrackingService(this._backgroundLocationService);

  Stream<ActivityPointModel> get onPointRecorded => _pointStreamController.stream;
  Stream<GpsAccuracyStatus> get onAccuracyStatusChanged => _accuracyStatusController.stream;

  int get currentSeq => _currentSeq;
  double get totalDistanceM => _totalDistanceM;
  Position? get lastValidPosition => _lastValidPosition;
  GpsAccuracyStatus get accuracyStatus => _accuracyStatus;
  List<ActivityPointModel> get routePoints => List.unmodifiable(_routePoints);

  void initializeTracking({
    required ActivityType activityType,
    int initialSeq = 0,
    double initialDistanceM = 0.0,
    List<ActivityPointModel> existingPoints = const [],
  }) {
    _activityType = activityType;
    _currentSeq = initialSeq;
    _totalDistanceM = initialDistanceM;
    _routePoints.clear();
    _routePoints.addAll(existingPoints);
    if (existingPoints.isNotEmpty) {
      final last = existingPoints.last;
      _lastValidPosition = Position(
        latitude: last.lat,
        longitude: last.lng,
        timestamp: last.ts,
        accuracy: last.accuracyM ?? 10.0,
        altitude: 0.0,
        altitudeAccuracy: 0.0,
        heading: 0.0,
        headingAccuracy: 0.0,
        speed: 0.0,
        speedAccuracy: 0.0,
      );
      _lastPointTimestamp = last.ts;
    } else {
      _lastValidPosition = null;
      _lastPointTimestamp = null;
    }
    _updateAccuracyStatus(GpsAccuracyStatus.searching);
  }

  Future<void> start() async {
    await _backgroundLocationService.startTracking();

    _subscription = _backgroundLocationService.positionStream.listen(
      _handlePositionUpdate,
      onError: (err) {
        appLogger.e('Error from background location stream: $err');
        _updateAccuracyStatus(GpsAccuracyStatus.poor);
      },
    );
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    await _backgroundLocationService.stopTracking();
  }

  void _handlePositionUpdate(Position position) {
    // 1. Evaluate accuracy
    if (position.accuracy <= 10.0) {
      _updateAccuracyStatus(GpsAccuracyStatus.good);
    } else if (position.accuracy <= 25.0) {
      _updateAccuracyStatus(GpsAccuracyStatus.fair);
    } else {
      _updateAccuracyStatus(GpsAccuracyStatus.poor);
    }

    // 2. Filter out fixes worse than 30m (backend constraint: ACCURACY_MAX_M = 30)
    if (position.accuracy > 30.0) {
      appLogger.d('Discarded inaccurate GPS fix: ${position.accuracy}m');
      return;
    }

    final now = position.timestamp;

    // 3. If we have a previous position, perform sanity & speed ceiling checks
    if (_lastValidPosition != null && _lastPointTimestamp != null) {
      final elapsedSeconds =
          now.difference(_lastPointTimestamp!).inMilliseconds / 1000.0;

      // Filter duplicate or backwards-in-time timestamp fixes
      if (elapsedSeconds <= 0.2) {
        return;
      }

      final deltaDistance = Geolocator.distanceBetween(
        _lastValidPosition!.latitude,
        _lastValidPosition!.longitude,
        position.latitude,
        position.longitude,
      );

      // Filter micro jitter & indoor GPS drift proportional to accuracy
      final minMoveM = (position.accuracy * 0.35).clamp(2.5, 8.0);
      if (deltaDistance < minMoveM) {
        return;
      }

      final calculatedSpeedMps = deltaDistance / elapsedSeconds;
      final speedKmh = calculatedSpeedMps * 3.6;

      // Anti-cheat speed ceilings (walk: 20 km/h, run: 30 km/h)
      // Allow slight 15% buffer for GPS jitter, discard obvious vehicle movements
      final maxSpeedKmh = _activityType == ActivityType.walk ? 23.0 : 35.0;
      if (speedKmh > maxSpeedKmh) {
        appLogger.w('Discarding point exceeding speed ceiling: ${speedKmh.toStringAsFixed(1)} km/h');
        return;
      }

      // Check instant teleport (> 200m at > 45 m/s)
      if (deltaDistance > 200 && calculatedSpeedMps > 45) {
        appLogger.w('Teleport detected: $deltaDistance m in $elapsedSeconds s');
        return;
      }

      _totalDistanceM += deltaDistance;
    }

    _lastValidPosition = position;
    _lastPointTimestamp = now;
    _currentSeq++;

    final point = ActivityPointModel(
      seq: _currentSeq,
      lat: position.latitude,
      lng: position.longitude,
      ts: now,
      accuracyM: double.parse(position.accuracy.toStringAsFixed(1)),
    );

    _routePoints.add(point);
    _pointStreamController.add(point);
  }

  void _updateAccuracyStatus(GpsAccuracyStatus status) {
    if (_accuracyStatus != status) {
      _accuracyStatus = status;
      _accuracyStatusController.add(status);
    }
  }

  void dispose() {
    stop();
    _pointStreamController.close();
    _accuracyStatusController.close();
  }
}
