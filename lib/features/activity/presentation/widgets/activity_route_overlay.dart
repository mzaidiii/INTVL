import 'dart:convert';
import 'dart:math' as math;
import 'package:geolocator/geolocator.dart' hide Position;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import '../../../../core/utils/logger.dart';
import '../../data/models/activity_point_model.dart';

/// Manages GeoJSON source and LineLayer for rendering the live GPS tracking route on Mapbox.
class ActivityRouteLayerManager {
  static const String routeSourceId = 'intvl-live-route-source';
  static const String routeLineLayerId = 'intvl-live-route-line';
  static const String routeGlowLayerId = 'intvl-live-route-glow';

  ActivityRouteLayerManager._();

  /// Sets up GeoJsonSource and LineLayer for live tracking polyline.
  /// Safe to call multiple times or upon style reload.
  static Future<void> setupLayers(MapboxMap mapboxMap) async {
    try {
      // 1. Setup Source if not already present
      final sourceExists = await mapboxMap.styleSourceExists(routeSourceId);
      if (!sourceExists) {
        final initialGeoJson = jsonEncode({
          'type': 'FeatureCollection',
          'features': [
            {
              'type': 'Feature',
              'properties': {},
              'geometry': {
                'type': 'LineString',
                'coordinates': [],
              },
            },
          ],
        });
        await mapboxMap.addSource(GeoJsonSource(
          id: routeSourceId,
          data: initialGeoJson,
        ));
      }

      // 2. Setup Route Glow / Border layer (for contrast against any map style)
      final glowExists = await mapboxMap.styleLayerExists(routeGlowLayerId);
      if (!glowExists) {
        await mapboxMap.addLayer(LineLayer(
          id: routeGlowLayerId,
          sourceId: routeSourceId,
          lineColor: 0xFF0F172A, // Dark contrast outline
          lineWidth: 6.5,
          lineOpacity: 0.7,
          lineJoin: LineJoin.ROUND,
          lineCap: LineCap.ROUND,
        ));
      }

      // 3. Setup Main Route Polyline Layer (Athletic vibrant neon green/cyan)
      final lineExists = await mapboxMap.styleLayerExists(routeLineLayerId);
      if (!lineExists) {
        await mapboxMap.addLayer(LineLayer(
          id: routeLineLayerId,
          sourceId: routeSourceId,
          lineColor: 0xFF10B981, // Vibrant Emerald/Athletic Green
          lineWidth: 4.2,
          lineOpacity: 1.0,
          lineJoin: LineJoin.ROUND,
          lineCap: LineCap.ROUND,
        ));
      }
    } catch (e) {
      appLogger.e('Failed to configure Mapbox activity route layers: $e');
    }
  }

  /// Pushes updated route points to Mapbox runtime source.
  /// Coordinates are strictly [lng, lat] for GeoJSON.
  static Future<void> updateRouteData(
    MapboxMap mapboxMap,
    List<ActivityPointModel> points,
  ) async {
    try {
      final exists = await mapboxMap.styleSourceExists(routeSourceId);
      if (!exists) {
        await setupLayers(mapboxMap);
      }

      // Split into separate LineString segments if a pause gap (> 50m & >= 120s) occurred
      final segments = <List<List<double>>>[];
      if (points.isNotEmpty) {
        var currentSegment = <List<double>>[
          [points.first.lng, points.first.lat],
        ];
        for (var i = 1; i < points.length; i++) {
          final prev = points[i - 1];
          final curr = points[i];
          final timeGapS = curr.ts.difference(prev.ts).inSeconds;
          final distM = Geolocator.distanceBetween(
            prev.lat,
            prev.lng,
            curr.lat,
            curr.lng,
          );
          if (timeGapS >= 120 && distM > 50.0) {
            if (currentSegment.isNotEmpty) {
              segments.add(currentSegment);
            }
            currentSegment = <List<double>>[
              [curr.lng, curr.lat],
            ];
          } else {
            currentSegment.add([curr.lng, curr.lat]);
          }
        }
        if (currentSegment.isNotEmpty) {
          segments.add(currentSegment);
        }
      }

      final features = segments.isEmpty
          ? [
              {
                'type': 'Feature',
                'properties': {},
                'geometry': {
                  'type': 'LineString',
                  'coordinates': <List<double>>[],
                },
              },
            ]
          : segments
              .map(
                (coords) => {
                  'type': 'Feature',
                  'properties': {},
                  'geometry': {
                    'type': 'LineString',
                    // Simplify GPS jitter into clean, straight street lines (~3.5m tolerance)
                    'coordinates': _simplifyDouglasPeucker(coords, 0.000032),
                  },
                },
              )
              .toList();

      final geoJson = jsonEncode({
        'type': 'FeatureCollection',
        'features': features,
      });

      await mapboxMap.setStyleSourceProperty(routeSourceId, 'data', geoJson);
    } catch (e) {
      appLogger.w('Failed to update live route GeoJSON on Mapbox: $e');
    }
  }

  /// Douglas-Peucker polyline simplification to eliminate GPS zig-zag jitter
  /// while preserving street corners and loop geometry.
  static List<List<double>> _simplifyDouglasPeucker(
    List<List<double>> points,
    double epsilon,
  ) {
    if (points.length <= 2) return points;

    double maxDist = 0.0;
    int index = 0;
    final end = points.length - 1;

    for (int i = 1; i < end; i++) {
      final d = _perpendicularDistance(points[i], points[0], points[end]);
      if (d > maxDist) {
        index = i;
        maxDist = d;
      }
    }

    if (maxDist > epsilon) {
      final left = _simplifyDouglasPeucker(points.sublist(0, index + 1), epsilon);
      final right = _simplifyDouglasPeucker(points.sublist(index), epsilon);
      return [...left.sublist(0, left.length - 1), ...right];
    } else {
      return [points.first, points.last];
    }
  }

  static double _perpendicularDistance(
    List<double> p,
    List<double> a,
    List<double> b,
  ) {
    final dx = b[0] - a[0];
    final dy = b[1] - a[1];
    if (dx == 0 && dy == 0) {
      return math.sqrt(math.pow(p[0] - a[0], 2) + math.pow(p[1] - a[1], 2));
    }
    final num = (dy * p[0] - dx * p[1] + b[0] * a[1] - b[1] * a[0]).abs();
    final den = math.sqrt(dx * dx + dy * dy);
    return num / den;
  }

  /// Clears the route polyline from the map.
  static Future<void> clearRouteData(MapboxMap mapboxMap) async {
    try {
      final exists = await mapboxMap.styleSourceExists(routeSourceId);
      if (exists) {
        final emptyGeoJson = jsonEncode({
          'type': 'FeatureCollection',
          'features': [],
        });
        await mapboxMap.setStyleSourceProperty(routeSourceId, 'data', emptyGeoJson);
      }
    } catch (e) {
      appLogger.w('Failed to clear route polyline: $e');
    }
  }
}
