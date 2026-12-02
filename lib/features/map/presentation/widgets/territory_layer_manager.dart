import 'dart:convert';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import '../../../../core/utils/logger.dart';
import '../../data/models/territory_collection.dart';

/// Manages GeoJSON sources and Fill/Line styling layers on the Mapbox instance.
class TerritoryLayerManager {
  static const String sourceId = 'intvl-territories-source';
  static const String fillLayerId = 'intvl-territories-fill';
  static const String lineLayerId = 'intvl-territories-line';

  TerritoryLayerManager._();

  /// Sets up GeoJSON source, fill layer, and line outline layer on the map.
  /// Safe to call multiple times or after a style reload.
  static Future<void> setupLayers(MapboxMap mapboxMap) async {
    try {
      // 1. Setup GeoJsonSource if not already present
      final sourceExists = await mapboxMap.styleSourceExists(sourceId);
      if (!sourceExists) {
        final initialGeoJson = jsonEncode({
          'type': 'FeatureCollection',
          'features': [],
        });
        await mapboxMap.addSource(GeoJsonSource(
          id: sourceId,
          data: initialGeoJson,
        ));
      }

      // 2. Setup Fill Layer for territory polygons
      final fillExists = await mapboxMap.styleLayerExists(fillLayerId);
      if (!fillExists) {
        await mapboxMap.addLayer(FillLayer(
          id: fillLayerId,
          sourceId: sourceId,
          fillColorExpression: ['get', 'fill_color'],
          fillOpacity: 0.40,
          fillAntialias: true,
        ));
      }

      // 3. Setup Line Layer for clean, crisp polygon outlines
      final lineExists = await mapboxMap.styleLayerExists(lineLayerId);
      if (!lineExists) {
        await mapboxMap.addLayer(LineLayer(
          id: lineLayerId,
          sourceId: sourceId,
          lineColorExpression: ['get', 'stroke_color'],
          lineWidth: 2.2,
          lineOpacity: 0.95,
          lineJoin: LineJoin.ROUND,
          lineCap: LineCap.ROUND,
        ));
      }
    } catch (e) {
      appLogger.e('Failed to configure Mapbox territory layers: $e');
    }
  }

  /// Pushes updated GeoJSON data to the Mapbox runtime GeoJsonSource.
  static Future<void> updateSourceData(
    MapboxMap mapboxMap,
    TerritoryCollection collection, {
    String? currentUserId,
    String? currentUserName,
  }) async {
    try {
      final exists = await mapboxMap.styleSourceExists(sourceId);
      if (!exists) {
        await setupLayers(mapboxMap);
      }

      final geoJson = collection.toGeoJsonString(
        currentUserId: currentUserId,
        currentUserName: currentUserName,
      );

      await mapboxMap.setStyleSourceProperty(sourceId, 'data', geoJson);
    } catch (e) {
      appLogger.w('Failed to update GeoJSON source data: $e');
    }
  }
}
