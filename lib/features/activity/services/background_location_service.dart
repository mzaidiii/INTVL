import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/utils/logger.dart';

abstract class BackgroundLocationService {
  Stream<Position> get positionStream;
  Future<bool> checkAndRequestPermissions();
  Future<void> startTracking();
  Future<void> stopTracking();
  bool get isTracking;
}

class BackgroundLocationServiceImpl implements BackgroundLocationService {
  StreamSubscription<Position>? _positionSubscription;
  final StreamController<Position> _controller = StreamController<Position>.broadcast();
  bool _isTracking = false;

  @override
  Stream<Position> get positionStream => _controller.stream;

  @override
  bool get isTracking => _isTracking;

  @override
  Future<bool> checkAndRequestPermissions() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      appLogger.w('Location services are disabled on device');
      return false;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      appLogger.w('Location permission is denied: $permission');
      return false;
    }

    return true;
  }

  LocationSettings _buildLocationSettings() {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 4,
        intervalDuration: const Duration(seconds: 2),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'INTVL Activity Active',
          notificationText: 'Tracking your route & capturing territories...',
          enableWakeLock: true,
          setOngoing: true,
          notificationIcon: AndroidResource(name: 'ic_launcher'),
        ),
      );
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 4,
        activityType: ActivityType.fitness,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
        allowBackgroundLocationUpdates: true,
      );
    }

    return const LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 3,
    );
  }

  @override
  Future<void> startTracking() async {
    if (_isTracking) return;

    final hasPermission = await checkAndRequestPermissions();
    if (!hasPermission) {
      throw Exception('Location permission not granted for background tracking');
    }

    final locationSettings = _buildLocationSettings();

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      (position) {
        if (!_controller.isClosed) {
          _controller.add(position);
        }
      },
      onError: (error) {
        appLogger.e('GPS position stream error: $error');
        if (!_controller.isClosed) {
          _controller.addError(error);
        }
      },
    );

    _isTracking = true;
    appLogger.i('Background location service started.');
  }

  @override
  Future<void> stopTracking() async {
    if (!_isTracking) return;

    await _positionSubscription?.cancel();
    _positionSubscription = null;
    _isTracking = false;
    appLogger.i('Background location service stopped.');
  }

  void dispose() {
    stopTracking();
    _controller.close();
  }
}
