import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

enum LocationPermissionState {
  initial,
  checking,
  available,
  denied,
  permanentlyDenied,
  serviceDisabled,
}

class LocationState {
  final LocationPermissionState permissionState;
  final Position? currentPosition;
  final String? errorMessage;

  const LocationState({
    this.permissionState = LocationPermissionState.initial,
    this.currentPosition,
    this.errorMessage,
  });

  bool get isLocationAvailable =>
      permissionState == LocationPermissionState.available && currentPosition != null;

  LocationState copyWith({
    LocationPermissionState? permissionState,
    Position? currentPosition,
    String? errorMessage,
  }) {
    return LocationState(
      permissionState: permissionState ?? this.permissionState,
      currentPosition: currentPosition ?? this.currentPosition,
      errorMessage: errorMessage,
    );
  }
}

class LocationNotifier extends StateNotifier<LocationState> {
  LocationNotifier() : super(const LocationState());

  /// Checks location service and foreground permission.
  Future<void> checkPermission() async {
    state = state.copyWith(permissionState: LocationPermissionState.checking);

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      state = state.copyWith(
        permissionState: LocationPermissionState.serviceDisabled,
        errorMessage: 'Location services are disabled on this device.',
      );
      return;
    }

    final permission = await Geolocator.checkPermission();
    _handlePermissionResult(permission);
  }

  /// Requests foreground location permission from the user.
  Future<void> requestPermission() async {
    state = state.copyWith(permissionState: LocationPermissionState.checking);

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      state = state.copyWith(
        permissionState: LocationPermissionState.serviceDisabled,
        errorMessage: 'Location services are disabled. Please turn on GPS.',
      );
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    _handlePermissionResult(permission);
  }

  void _handlePermissionResult(LocationPermission permission) {
    switch (permission) {
      case LocationPermission.always:
      case LocationPermission.whileInUse:
        state = state.copyWith(
          permissionState: LocationPermissionState.available,
          errorMessage: null,
        );
        fetchCurrentLocation();
        break;
      case LocationPermission.denied:
        state = state.copyWith(
          permissionState: LocationPermissionState.denied,
          errorMessage: 'Location permission was denied.',
        );
        break;
      case LocationPermission.deniedForever:
        state = state.copyWith(
          permissionState: LocationPermissionState.permanentlyDenied,
          errorMessage:
              'Location permission is permanently denied. Enable it in App Settings.',
        );
        break;
      case LocationPermission.unableToDetermine:
        state = state.copyWith(
          permissionState: LocationPermissionState.denied,
          errorMessage: 'Unable to determine location permission.',
        );
        break;
    }
  }

  /// Fetches single current location fix for foreground map centering.
  /// (Does not start continuous activity tracking).
  Future<Position?> fetchCurrentLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 10),
        ),
      );
      state = state.copyWith(
        permissionState: LocationPermissionState.available,
        currentPosition: position,
        errorMessage: null,
      );
      return position;
    } catch (e) {
      // If single fix fails or times out, try last known position
      try {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null) {
          state = state.copyWith(
            permissionState: LocationPermissionState.available,
            currentPosition: lastKnown,
          );
          return lastKnown;
        }
      } catch (_) {}

      state = state.copyWith(
        errorMessage: 'Unable to acquire GPS location: $e',
      );
      return null;
    }
  }

  Future<void> openAppSettings() => Geolocator.openAppSettings();
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();
}

final locationProvider =
    StateNotifierProvider<LocationNotifier, LocationState>((ref) {
  final notifier = LocationNotifier();
  // Kick off permission check upon creation
  notifier.checkPermission();
  return notifier;
});
