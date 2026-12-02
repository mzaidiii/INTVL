import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' hide Size;
import '../../../../app/theme/app_colors.dart';
import '../../../../core/config/mapbox_config.dart';
import '../../../../core/utils/logger.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../activity/domain/entities/activity.dart';
import '../../../activity/presentation/providers/activity_tracking_provider.dart';
import '../../../activity/presentation/widgets/activity_route_overlay.dart';
import '../../data/models/viewport_bounds.dart';
import '../providers/location_provider.dart';
import '../providers/map_provider.dart';
import '../providers/map_theme_provider.dart';
import 'location_permission_view.dart';
import 'map_controls.dart';
import 'map_loading_overlay.dart';
import 'mapbox_token_missing_view.dart';
import 'territory_info_sheet.dart';
import 'territory_layer_manager.dart';
import 'territory_legend.dart';

/// Central interactive Mapbox territory map component.
class TerritoryMap extends ConsumerStatefulWidget {
  const TerritoryMap({super.key});

  @override
  ConsumerState<TerritoryMap> createState() => _TerritoryMapState();
}

class _TerritoryMapState extends ConsumerState<TerritoryMap>
    with WidgetsBindingObserver {
  MapboxMap? _mapboxMap;
  bool _initialCentered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _mapboxMap?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(mapProvider.notifier).onAppResume();
    }
  }

  Future<void> _onMapCreated(MapboxMap mapboxMap) async {
    _mapboxMap = mapboxMap;
    ref.read(mapProvider.notifier).setInitialized(true);

    // 1. Enable location puck indicator & tidy Mapbox ornaments
    try {
      await mapboxMap.location.updateSettings(
        LocationComponentSettings(
          enabled: true,
          pulsingEnabled: true,
          showAccuracyRing: true,
        ),
      );
      await mapboxMap.scaleBar.updateSettings(
        ScaleBarSettings(enabled: false),
      );
      await mapboxMap.compass.updateSettings(
        CompassSettings(
          marginTop: 12,
          marginRight: 12,
        ),
      );
    } catch (e) {
      appLogger.w('Failed to configure Mapbox settings: $e');
    }

    // 2. Setup Tap interaction for territory polygon selection
    try {
      mapboxMap.addInteraction(
        TapInteraction.onMap(
          (context) => _handleMapTap(context.touchPosition),
        ),
      );
    } catch (e) {
      appLogger.w('Failed to attach Mapbox tap interaction: $e');
    }
  }

  Future<void> _onStyleLoaded(StyleLoadedEventData event) async {
    if (_mapboxMap == null) return;

    // Restore territory layers whenever style finishes loading (initial or theme change)
    await TerritoryLayerManager.setupLayers(_mapboxMap!);

    // Restore live activity route layers
    await ActivityRouteLayerManager.setupLayers(_mapboxMap!);
    final activeRoute = ref.read(activityTrackingProvider).routePoints;
    if (activeRoute.isNotEmpty) {
      await ActivityRouteLayerManager.updateRouteData(_mapboxMap!, activeRoute);
    }

    final player = ref.read(profileProvider).value;
    final territories = ref.read(mapProvider).territories;
    if (territories.isNotEmpty) {
      await TerritoryLayerManager.updateSourceData(
        _mapboxMap!,
        territories,
        currentUserId: player?.playerId,
        currentUserName: player?.displayName,
      );
    }

    // Fetch initial viewport bounds
    await _queryCurrentBoundsAndFetch();
  }

  Future<void> _onCameraChangeListener(CameraChangedEventData data) async {
    if (_mapboxMap == null) return;
    try {
      final cameraState = data.cameraState;
      final bounds = await _mapboxMap!.coordinateBoundsForCamera(
        CameraOptions(
          center: cameraState.center,
          zoom: cameraState.zoom,
          bearing: cameraState.bearing,
          pitch: cameraState.pitch,
        ),
      );

      final minLng = bounds.southwest.coordinates.lng.toDouble();
      final minLat = bounds.southwest.coordinates.lat.toDouble();
      final maxLng = bounds.northeast.coordinates.lng.toDouble();
      final maxLat = bounds.northeast.coordinates.lat.toDouble();

      final viewportBounds = ViewportBounds(
        minLng: minLng,
        minLat: minLat,
        maxLng: maxLng,
        maxLat: maxLat,
      );

      ref.read(mapProvider.notifier).onCameraMoved(
            viewportBounds,
            cameraState.zoom,
          );
    } catch (e) {
      appLogger.w('Error calculating coordinate bounds on camera change: $e');
    }
  }

  Future<void> _queryCurrentBoundsAndFetch() async {
    if (_mapboxMap == null) return;
    try {
      final cameraState = await _mapboxMap!.getCameraState();
      final bounds = await _mapboxMap!.coordinateBoundsForCamera(
        CameraOptions(
          center: cameraState.center,
          zoom: cameraState.zoom,
          bearing: cameraState.bearing,
          pitch: cameraState.pitch,
        ),
      );

      final minLng = bounds.southwest.coordinates.lng.toDouble();
      final minLat = bounds.southwest.coordinates.lat.toDouble();
      final maxLng = bounds.northeast.coordinates.lng.toDouble();
      final maxLat = bounds.northeast.coordinates.lat.toDouble();

      final viewportBounds = ViewportBounds(
        minLng: minLng,
        minLat: minLat,
        maxLng: maxLng,
        maxLat: maxLat,
      );

      ref.read(mapProvider.notifier).fetchViewportTerritories(
            viewportBounds,
            cameraState.zoom,
            force: true,
          );
    } catch (e) {
      appLogger.w('Initial viewport query failed: $e');
    }
  }

  Future<void> _handleMapTap(ScreenCoordinate touchPosition) async {
    if (_mapboxMap == null) return;

    try {
      final features = await _mapboxMap!.queryRenderedFeatures(
        RenderedQueryGeometry.fromScreenCoordinate(touchPosition),
        RenderedQueryOptions(
          layerIds: [TerritoryLayerManager.fillLayerId],
        ),
      );

      if (features.isNotEmpty && features.first != null) {
        final queried = features.first!;
        final props = queried.queriedFeature.feature['properties']
            as Map<dynamic, dynamic>?;
        final territoryId = props?['territory_id']?.toString() ??
            queried.queriedFeature.feature['id']?.toString();

        if (territoryId != null && territoryId.isNotEmpty) {
          final matched =
              ref.read(mapProvider).territories.findFeatureById(territoryId);
          if (matched != null) {
            ref.read(mapProvider.notifier).selectTerritory(matched);
            return;
          }
        }
      }

      // Tap on empty area: clear selection
      ref.read(mapProvider.notifier).clearSelectedTerritory();
    } catch (e) {
      appLogger.w('Error querying rendered features on tap: $e');
      ref.read(mapProvider.notifier).clearSelectedTerritory();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mapState = ref.watch(mapProvider);
    final locationState = ref.watch(locationProvider);
    final styleUri = ref.watch(mapThemeProvider);
    final player = ref.watch(profileProvider).value;

    // Reactively update style URI when theme changes
    ref.listen(mapThemeProvider, (previous, next) {
      if (previous != null && previous != next && _mapboxMap != null) {
        _mapboxMap!.loadStyleURI(next);
      }
    });

    // Reactively update territory GeoJSON data when new polygons arrive
    ref.listen(mapProvider.select((s) => s.territories), (previous, next) {
      if (_mapboxMap != null) {
        TerritoryLayerManager.updateSourceData(
          _mapboxMap!,
          next,
          currentUserId: player?.playerId,
          currentUserName: player?.displayName,
        );
      }
    });

    // Reactively re-style territories when player identity changes (e.g. multi-player switch)
    ref.listen(profileProvider, (previous, next) {
      final p = next.value;
      if (p != null && _mapboxMap != null) {
        final terrs = ref.read(mapProvider).territories;
        if (terrs.isNotEmpty) {
          TerritoryLayerManager.updateSourceData(
            _mapboxMap!,
            terrs,
            currentUserId: p.playerId,
            currentUserName: p.displayName,
          );
        }
      }
    });

    // Reactively update live route on the map
    ref.listen(activityTrackingProvider.select((s) => s.routePoints),
        (previous, next) {
      if (_mapboxMap != null) {
        if (next.isNotEmpty) {
          ActivityRouteLayerManager.updateRouteData(_mapboxMap!, next);
        } else {
          ActivityRouteLayerManager.clearRouteData(_mapboxMap!);
        }
      }
    });

    // Clear live route layer when activity completes or resets
    ref.listen(activityTrackingProvider.select((s) => s.status),
        (previous, next) {
      if (_mapboxMap != null) {
        if (next == ActivityStatus.completed ||
            next == ActivityStatus.idle ||
            next == ActivityStatus.abandoned) {
          ActivityRouteLayerManager.clearRouteData(_mapboxMap!);
        }
      }
    });

    // Fly camera to pending bounds (e.g. newly captured territory)
    ref.listen(mapProvider.select((s) => s.pendingCameraFocus),
        (previous, next) {
      if (next != null && _mapboxMap != null) {
        ref.read(mapProvider.notifier).focusOnBounds(_mapboxMap, next);
        ref.read(mapProvider.notifier).clearCameraFocus();
      }
    });

    // Centering on user's initial location if acquired
    ref.listen(locationProvider.select((s) => s.currentPosition),
        (previous, next) {
      if (!_initialCentered && next != null && _mapboxMap != null) {
        _initialCentered = true;
        ref.read(mapProvider.notifier).recenterCamera(_mapboxMap, next);
      }
    });

    // Display meaningful setup error if token is not configured
    if (!mapState.isTokenConfigured) {
      return const MapboxTokenMissingView();
    }

    final initialCenter = Point(
      coordinates: Position(
        locationState.currentPosition?.longitude ??
            MapboxConfig.defaultLongitude,
        locationState.currentPosition?.latitude ??
            MapboxConfig.defaultLatitude,
      ),
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder,
          width: 1.0,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Stack(
        children: [
          // 1. The Real Interactive Mapbox Map
          MapWidget(
            key: const ValueKey('intvl_mapbox_map'),
            styleUri: styleUri,
            viewport: CameraViewportState(
              center: initialCenter,
              zoom: MapboxConfig.defaultZoom,
            ),
            onMapCreated: _onMapCreated,
            onStyleLoadedListener: _onStyleLoaded,
            onCameraChangeListener: _onCameraChangeListener,
          ),

          // 2. Top-Left: Small Territory Legend
          const Positioned(
            top: 14,
            left: 14,
            child: TerritoryLegend(),
          ),

          // 3. Top-Right: Map Loading Overlay (below compass)
          if (mapState.isLoading)
            const Positioned(
              top: 64,
              right: 12,
              child: MapLoadingOverlay(),
            ),

          // 4. Top Banner: Location Permission / Service notice if required
          const Positioned(
            top: 50,
            left: 0,
            right: 0,
            child: LocationPermissionView(),
          ),

          // 5. Error Banner if territory fetch failed
          if (mapState.error != null && !mapState.isLoading)
            Positioned(
              top: 54,
              left: 16,
              right: 16,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: (isDark ? AppColors.darkSurface : AppColors.white)
                      .withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.6),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      color: Color(0xFFEF4444),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        mapState.error!,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                    TextButton(
                      onPressed: _queryCurrentBoundsAndFetch,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Retry',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 6. Right Side: Map Controls (Recenter & Zoom)
          Positioned(
            right: 14,
            bottom: mapState.selectedTerritory != null ? 180 : 16,
            child: MapControls(
              isLocationAvailable: locationState.isLocationAvailable,
              onRecenter: () {
                final pos = locationState.currentPosition;
                if (pos != null) {
                  ref
                      .read(mapProvider.notifier)
                      .recenterCamera(_mapboxMap, pos);
                } else {
                  ref.read(locationProvider.notifier).requestPermission();
                }
              },
              onZoomIn: () =>
                  ref.read(mapProvider.notifier).zoomIn(_mapboxMap),
              onZoomOut: () =>
                  ref.read(mapProvider.notifier).zoomOut(_mapboxMap),
            ),
          ),

          // 7. Bottom: Selected Territory Details Sheet
          if (mapState.selectedTerritory != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 4,
              child: TerritoryInfoSheet(
                territory: mapState.selectedTerritory!,
                currentUserId: player?.playerId,
                currentUserName: player?.displayName,
                onClose: () =>
                    ref.read(mapProvider.notifier).clearSelectedTerritory(),
              ),
            ),
        ],
      ),
      ),
    );
  }
}
