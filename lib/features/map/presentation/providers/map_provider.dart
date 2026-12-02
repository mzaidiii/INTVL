import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import '../../../../core/config/mapbox_config.dart';
import '../../../../core/utils/logger.dart';
import '../../../../providers/app_providers.dart';
import '../../data/models/territory_collection.dart';
import '../../data/models/territory_feature.dart';
import '../../data/models/viewport_bounds.dart';
import '../../domain/repositories/map_repository.dart';

class MapState {
  final bool isInitialized;
  final bool isTokenConfigured;
  final bool isLoading;
  final String? error;
  final TerritoryCollection territories;
  final TerritoryFeature? selectedTerritory;
  final ViewportBounds? currentBounds;
  final double currentZoom;
  final String? currentEtag;
  final String? lastFetchedBbox;
  final int? currentMapVersion;
  final bool isDeltaSyncActive;
  final ViewportBounds? pendingCameraFocus;

  const MapState({
    this.isInitialized = false,
    this.isTokenConfigured = false,
    this.isLoading = false,
    this.error,
    this.territories = const TerritoryCollection(features: []),
    this.selectedTerritory,
    this.currentBounds,
    this.currentZoom = MapboxConfig.defaultZoom,
    this.currentEtag,
    this.lastFetchedBbox,
    this.currentMapVersion,
    this.isDeltaSyncActive = false,
    this.pendingCameraFocus,
  });

  MapState copyWith({
    bool? isInitialized,
    bool? isTokenConfigured,
    bool? isLoading,
    String? error,
    bool clearError = false,
    TerritoryCollection? territories,
    TerritoryFeature? selectedTerritory,
    bool clearSelectedTerritory = false,
    ViewportBounds? currentBounds,
    double? currentZoom,
    String? currentEtag,
    String? lastFetchedBbox,
    int? currentMapVersion,
    bool? isDeltaSyncActive,
    ViewportBounds? pendingCameraFocus,
    bool clearPendingCameraFocus = false,
  }) {
    return MapState(
      isInitialized: isInitialized ?? this.isInitialized,
      isTokenConfigured: isTokenConfigured ?? this.isTokenConfigured,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      territories: territories ?? this.territories,
      selectedTerritory: clearSelectedTerritory
          ? null
          : (selectedTerritory ?? this.selectedTerritory),
      currentBounds: currentBounds ?? this.currentBounds,
      currentZoom: currentZoom ?? this.currentZoom,
      currentEtag: currentEtag ?? this.currentEtag,
      lastFetchedBbox: lastFetchedBbox ?? this.lastFetchedBbox,
      currentMapVersion: currentMapVersion ?? this.currentMapVersion,
      isDeltaSyncActive: isDeltaSyncActive ?? this.isDeltaSyncActive,
      pendingCameraFocus: clearPendingCameraFocus
          ? null
          : (pendingCameraFocus ?? this.pendingCameraFocus),
    );
  }
}

class MapNotifier extends StateNotifier<MapState> {
  final MapRepository _mapRepository;

  Timer? _debounceTimer;
  Timer? _deltaPollingTimer;
  CancelToken? _cancelToken;

  MapNotifier(this._mapRepository)
      : super(MapState(isTokenConfigured: MapboxConfig.isConfigured));

  /// Marks map as created and initialized.
  void setInitialized(bool value) {
    state = state.copyWith(isInitialized: value);
  }

  /// Debounces camera change and requests territories for the new bounding box.
  void onCameraMoved(ViewportBounds bounds, double zoom) {
    state = state.copyWith(currentBounds: bounds, currentZoom: zoom);

    // Debounce network requests by 300ms
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      fetchViewportTerritories(bounds, zoom);
    });
  }

  /// Fetches territory polygons for the given bounding box.
  /// Supports ETag caching (HTTP 304 Not Modified).
  Future<void> fetchViewportTerritories(
    ViewportBounds bounds,
    double zoom, {
    bool force = false,
  }) async {
    final bboxString = bounds.toBBoxString();

    // Avoid redundant fetches if bounds haven't changed and not forced
    if (!force && bboxString == state.lastFetchedBbox && !state.isLoading) {
      return;
    }

    _cancelToken?.cancel();
    _cancelToken = CancelToken();

    state = state.copyWith(
      isLoading: true,
      clearError: true,
      lastFetchedBbox: bboxString,
    );

    try {
      final result = await _mapRepository.getViewportTerritories(
        bounds: bounds,
        zoom: zoom,
        ifNoneMatch: state.currentEtag,
        cancelToken: _cancelToken,
      );

      if (result.notModified) {
        // Backend returned 304: retain existing polygons with zero payload transferred
        state = state.copyWith(
          isLoading: false,
          currentEtag: result.etag ?? state.currentEtag,
          clearError: true,
        );
        appLogger.d('Viewport territories unchanged (HTTP 304). Retained cache.');
      } else if (result.collection != null) {
        // Backend returned 200: swap/update feature collection
        state = state.copyWith(
          isLoading: false,
          territories: result.collection!,
          currentEtag: result.etag,
          clearError: true,
        );
        appLogger.d(
          'Viewport territories updated (${result.collection!.length} polygons).',
        );
      } else {
        state = state.copyWith(isLoading: false);
      }
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        // Ignored: superseding camera movement cancelled the request
        return;
      }
      state = state.copyWith(
        isLoading: false,
        error: 'Unable to load territories in this area.',
      );
      appLogger.e('Error fetching viewport territories: ${e.message}');
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to display territories.',
      );
      appLogger.e('Unexpected error fetching territories: $e');
    }
  }

  /// Selects a tapped territory to show details.
  void selectTerritory(TerritoryFeature? feature) {
    state = state.copyWith(selectedTerritory: feature);
  }

  /// Deselects the currently selected territory.
  void clearSelectedTerritory() {
    state = state.copyWith(clearSelectedTerritory: true);
  }

  /// Recenter the camera around a specific position (e.g. user location).
  Future<void> recenterCamera(
    MapboxMap? mapboxMap,
    geo.Position position, {
    double zoom = 15.5,
  }) async {
    if (mapboxMap == null) return;

    try {
      await mapboxMap.flyTo(
        CameraOptions(
          center: Point(
            coordinates: Position(position.longitude, position.latitude),
          ),
          zoom: zoom,
        ),
        MapAnimationOptions(duration: 800),
      );
    } catch (e) {
      appLogger.w('Recenter camera animation failed: $e');
    }
  }

  /// Immediately upserts backend-validated territory delta features into the current collection.
  void upsertDeltaFeatures(List<TerritoryFeature> deltaFeatures) {
    if (deltaFeatures.isEmpty) return;
    final updated = state.territories.upsertFeatures(deltaFeatures);
    state = state.copyWith(territories: updated);
    appLogger.i('Applied ${deltaFeatures.length} territory delta features to map collection.');
  }

  /// Focuses map camera on the given coordinate bounds (e.g. after territory capture).
  Future<void> focusOnBounds(
    MapboxMap? mapboxMap,
    ViewportBounds bounds, {
    double zoom = 16.0,
  }) async {
    if (mapboxMap == null) return;
    try {
      await mapboxMap.flyTo(
        CameraOptions(
          center: Point(
            coordinates: Position(bounds.centerLng, bounds.centerLat),
          ),
          zoom: zoom,
        ),
        MapAnimationOptions(duration: 1200),
      );
    } catch (e) {
      appLogger.w('Failed to fly camera to bounds: $e');
    }
  }

  /// Requests camera animation to a target bounding box on next map build/ready.
  void requestCameraFocus(ViewportBounds bounds) {
    state = state.copyWith(pendingCameraFocus: bounds);
  }

  /// Clears pending camera animation request once consumed.
  void clearCameraFocus() {
    state = state.copyWith(clearPendingCameraFocus: true);
  }

  /// Zooms in by 1 zoom level.
  Future<void> zoomIn(MapboxMap? mapboxMap) async {
    if (mapboxMap == null) return;
    try {
      final camera = await mapboxMap.getCameraState();
      await mapboxMap.easeTo(
        CameraOptions(zoom: camera.zoom + 1.0),
        MapAnimationOptions(duration: 250),
      );
    } catch (e) {
      appLogger.w('Zoom in failed: $e');
    }
  }

  /// Zooms out by 1 zoom level.
  Future<void> zoomOut(MapboxMap? mapboxMap) async {
    if (mapboxMap == null) return;
    try {
      final camera = await mapboxMap.getCameraState();
      await mapboxMap.easeTo(
        CameraOptions(zoom: camera.zoom - 1.0),
        MapAnimationOptions(duration: 250),
      );
    } catch (e) {
      appLogger.w('Zoom out failed: $e');
    }
  }

  /// Incremental map synchronization (Delta sync).
  ///
  /// Contract verification note:
  /// The GET /v1/territories endpoint returns a pure GeoJSON FeatureCollection
  /// without a top-level global version. Delta sync requires a global version number.
  /// This method is prepared, isolated, and disabled until an initial global
  /// version is provided by the backend contract.
  Future<void> syncDeltaChanges() async {
    final version = state.currentMapVersion;
    if (version == null) {
      // Contract gap: initial global map version is unavailable from /territories
      return;
    }

    try {
      final response = await _mapRepository.getTerritoryChanges(since: version);

      // 1. Remove polygons in response.removed
      var updated = state.territories.removeFeatureIds(response.removed);

      // 2. Upsert polygons in response.changed.features
      if (response.changed.isNotEmpty) {
        updated = updated.upsertFeatures(response.changed.features);
      }

      // 3. Update version & state
      state = state.copyWith(
        territories: updated,
        currentMapVersion: response.version,
      );
    } catch (e) {
      appLogger.w('Incremental territory sync failed: $e');
    }
  }

  /// Starts delta polling if a valid global version is established.
  void startDeltaPolling() {
    if (state.currentMapVersion == null) return;
    _deltaPollingTimer?.cancel();
    _deltaPollingTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      syncDeltaChanges();
    });
  }

  /// Stops delta polling when map is hidden or backgrounded.
  void stopDeltaPolling() {
    _deltaPollingTimer?.cancel();
    _deltaPollingTimer = null;
  }

  /// Refreshes territories when returning from background.
  void onAppResume() {
    if (state.currentBounds != null) {
      fetchViewportTerritories(
        state.currentBounds!,
        state.currentZoom,
        force: true,
      );
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _deltaPollingTimer?.cancel();
    _cancelToken?.cancel();
    super.dispose();
  }
}

final mapProvider = StateNotifierProvider<MapNotifier, MapState>((ref) {
  final repository = ref.watch(mapRepositoryProvider);
  return MapNotifier(repository);
});
