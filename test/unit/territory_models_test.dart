import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/map/data/models/territory_change_response.dart';
import 'package:intvl/features/map/data/models/territory_collection.dart';
import 'package:intvl/features/map/data/models/territory_feature.dart';
import 'package:intvl/features/map/data/models/territory_geometry.dart';
import 'package:intvl/features/map/data/models/territory_properties.dart';
import 'package:intvl/features/map/data/models/viewport_bounds.dart';
import 'package:intvl/features/map/presentation/utils/territory_color_utils.dart';

void main() {
  group('Territory Properties & Geometry Models', () {
    test('TerritoryProperties deserializes correctly from backend JSON', () {
      final json = {
        'territory_id': '3c7b6d19-48fe-4a41-86e7-814d483321ef',
        'owner_id': 'b43bbefc-cc99-4ea5-ae5c-515d485cf157',
        'owner_name': 'alex',
        'area_m2': 10245.5,
        'version': 42,
      };

      final props = TerritoryProperties.fromJson(json);

      expect(props.territoryId, '3c7b6d19-48fe-4a41-86e7-814d483321ef');
      expect(props.ownerId, 'b43bbefc-cc99-4ea5-ae5c-515d485cf157');
      expect(props.ownerName, 'alex');
      expect(props.areaM2, 10245.5);
      expect(props.version, 42);
    });

    test('TerritoryGeometry supports Polygon and MultiPolygon geometries', () {
      final polygonJson = {
        'type': 'Polygon',
        'coordinates': [
          [
            [77.5946, 12.9716],
            [77.5946, 12.9726],
            [77.5956, 12.9726],
            [77.5956, 12.9716],
            [77.5946, 12.9716],
          ]
        ],
      };

      final multiPolygonJson = {
        'type': 'MultiPolygon',
        'coordinates': [
          [
            [
              [77.5946, 12.9716],
              [77.5946, 12.9726],
              [77.5956, 12.9726],
              [77.5956, 12.9716],
              [77.5946, 12.9716],
            ]
          ]
        ],
      };

      final poly = TerritoryGeometry.fromJson(polygonJson);
      final multiPoly = TerritoryGeometry.fromJson(multiPolygonJson);

      expect(poly.isPolygon, isTrue);
      expect(poly.isMultiPolygon, isFalse);
      expect(poly.coordinates.length, 1);

      expect(multiPoly.isPolygon, isFalse);
      expect(multiPoly.isMultiPolygon, isTrue);
      expect(multiPoly.coordinates.length, 1);
    });

    test('TerritoryFeature formats area into human readable units', () {
      const smallProps = TerritoryProperties(
        territoryId: '1',
        ownerId: 'u1',
        ownerName: 'Runner',
        areaM2: 540.0,
        version: 1,
      );
      const smallFeature = TerritoryFeature(
        properties: smallProps,
        geometry: TerritoryGeometry(type: 'Polygon', coordinates: []),
      );
      expect(smallFeature.formattedArea, '540 m²');

      const mediumProps = TerritoryProperties(
        territoryId: '2',
        ownerId: 'u1',
        ownerName: 'Runner',
        areaM2: 10245.0,
        version: 1,
      );
      const mediumFeature = TerritoryFeature(
        properties: mediumProps,
        geometry: TerritoryGeometry(type: 'Polygon', coordinates: []),
      );
      expect(mediumFeature.formattedArea, '10,245 m²');

      const largeProps = TerritoryProperties(
        territoryId: '3',
        ownerId: 'u1',
        ownerName: 'Runner',
        areaM2: 2500000.0,
        version: 1,
      );
      const largeFeature = TerritoryFeature(
        properties: largeProps,
        geometry: TerritoryGeometry(type: 'Polygon', coordinates: []),
      );
      expect(largeFeature.formattedArea, '2.50 km²');
    });
  });

  group('Territory Color Determination Rules', () {
    test('Current user receives INTVL primary green fill and stroke', () {
      final fill = TerritoryColorUtils.getFillColorHex(
        ownerId: 'my-user-uuid',
        ownerName: 'MyPlayer',
        currentUserId: 'my-user-uuid',
        currentUserName: 'MyPlayer',
      );
      final stroke = TerritoryColorUtils.getStrokeColorHex(
        ownerId: 'my-user-uuid',
        ownerName: 'MyPlayer',
        currentUserId: 'my-user-uuid',
        currentUserName: 'MyPlayer',
      );

      expect(fill, TerritoryColorUtils.currentUserFillHex);
      expect(stroke, TerritoryColorUtils.currentUserStrokeHex);
      expect(
        TerritoryColorUtils.isCurrentUser(
          ownerId: 'my-user-uuid',
          ownerName: 'MyPlayer',
          currentUserId: 'my-user-uuid',
        ),
        isTrue,
      );
    });

    test('Current user match works by ownerName case-insensitively', () {
      final isOwned = TerritoryColorUtils.isCurrentUser(
        ownerId: 'some-other-uuid',
        ownerName: 'Zaidi',
        currentUserName: 'zaidi',
      );
      expect(isOwned, isTrue);
    });

    test('Other players receive deterministic, non-green colors', () {
      final color1 = TerritoryColorUtils.getFillColorHex(
        ownerId: 'player-alpha',
        ownerName: 'Alpha',
        currentUserId: 'me',
      );
      final color2 = TerritoryColorUtils.getFillColorHex(
        ownerId: 'player-alpha',
        ownerName: 'Alpha',
        currentUserId: 'me',
      );
      final color3 = TerritoryColorUtils.getFillColorHex(
        ownerId: 'player-beta',
        ownerName: 'Beta',
        currentUserId: 'me',
      );

      // Deterministic: same owner always produces identical color
      expect(color1, equals(color2));
      // Not current user's green
      expect(color1, isNot(equals(TerritoryColorUtils.currentUserFillHex)));
      // Valid hex format
      expect(color1.startsWith('#'), isTrue);
      expect(color3.startsWith('#'), isTrue);
    });
  });

  group('ViewportBounds', () {
    test('Formats BBox in minLng,minLat,maxLng,maxLat coordinate order', () {
      const bounds = ViewportBounds(
        minLng: 77.5800,
        minLat: 12.9600,
        maxLng: 77.6100,
        maxLat: 12.9900,
      );

      expect(bounds.toBBoxString(), '77.580000,12.960000,77.610000,12.990000');
      expect(bounds.contains(77.5950, 12.9750), isTrue);
      expect(bounds.contains(77.5000, 12.9000), isFalse);
    });
  });

  group('TerritoryCollection & Delta Upsert/Removal', () {
    test('Serializes to enriched GeoJSON string for Mapbox GPU layers', () {
      final collection = TerritoryCollection(
        features: [
          const TerritoryFeature(
            properties: TerritoryProperties(
              territoryId: 't1',
              ownerId: 'u1',
              ownerName: 'MyUser',
              areaM2: 1200.0,
              version: 1,
            ),
            geometry: TerritoryGeometry(
              type: 'Polygon',
              coordinates: [
                [
                  [77.59, 12.97],
                  [77.59, 12.98],
                  [77.60, 12.98],
                  [77.60, 12.97],
                  [77.59, 12.97],
                ]
              ],
            ),
          ),
        ],
      );

      final geoJsonStr = collection.toGeoJsonString(
        currentUserId: 'u1',
        currentUserName: 'MyUser',
      );

      expect(geoJsonStr.contains('"type":"FeatureCollection"'), isTrue);
      expect(geoJsonStr.contains('"fill_color":"#00E676"'), isTrue);
      expect(geoJsonStr.contains('"is_owned":true'), isTrue);
    });

    test('Delta updates apply additions, updates, and removals correctly', () {
      final initial = TerritoryCollection(
        features: [
          const TerritoryFeature(
            properties: TerritoryProperties(
              territoryId: 't1',
              ownerId: 'u1',
              ownerName: 'Alice',
              areaM2: 1000,
              version: 1,
            ),
            geometry: TerritoryGeometry(type: 'Polygon', coordinates: []),
          ),
          const TerritoryFeature(
            properties: TerritoryProperties(
              territoryId: 't2',
              ownerId: 'u2',
              ownerName: 'Bob',
              areaM2: 2000,
              version: 1,
            ),
            geometry: TerritoryGeometry(type: 'Polygon', coordinates: []),
          ),
        ],
      );

      // Remove t1
      final removed = initial.removeFeatureIds(['t1']);
      expect(removed.length, 1);
      expect(removed.findFeatureById('t1'), isNull);
      expect(removed.findFeatureById('t2'), isNotNull);

      // Upsert t2 with new area, and add t3
      final updated = removed.upsertFeatures([
        const TerritoryFeature(
          properties: TerritoryProperties(
            territoryId: 't2',
            ownerId: 'u2',
            ownerName: 'Bob',
            areaM2: 2500,
            version: 2,
          ),
          geometry: TerritoryGeometry(type: 'Polygon', coordinates: []),
        ),
        const TerritoryFeature(
          properties: TerritoryProperties(
            territoryId: 't3',
            ownerId: 'u3',
            ownerName: 'Charlie',
            areaM2: 800,
            version: 2,
          ),
          geometry: TerritoryGeometry(type: 'Polygon', coordinates: []),
        ),
      ]);

      expect(updated.length, 2);
      expect(updated.findFeatureById('t2')?.properties.areaM2, 2500);
      expect(updated.findFeatureById('t3')?.properties.ownerName, 'Charlie');
    });

    test('TerritoryChangeResponse deserializes correctly', () {
      final json = {
        'version': 45,
        'changed': {
          'type': 'FeatureCollection',
          'features': [
            {
              'type': 'Feature',
              'properties': {
                'territory_id': 't99',
                'owner_id': 'u99',
                'owner_name': 'Winner',
                'area_m2': 5000.0,
                'version': 45,
              },
              'geometry': {'type': 'Polygon', 'coordinates': []},
            }
          ],
        },
        'removed': ['t1', 't2'],
      };

      final response = TerritoryChangeResponse.fromJson(json);

      expect(response.version, 45);
      expect(response.changed.length, 1);
      expect(response.removed, ['t1', 't2']);
    });
  });
}
