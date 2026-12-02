import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/map/data/datasources/territory_remote_datasource.dart';
import 'package:intvl/features/map/data/models/territory_change_response.dart';
import 'package:intvl/features/map/data/models/territory_collection.dart';
import 'package:intvl/features/map/data/models/territory_feature.dart';
import 'package:intvl/features/map/data/models/territory_geometry.dart';
import 'package:intvl/features/map/data/models/territory_properties.dart';
import 'package:intvl/features/map/data/models/viewport_bounds.dart';
import 'package:intvl/features/map/data/repositories/map_repository_impl.dart';

class MockTerritoryRemoteDataSource implements TerritoryRemoteDataSource {
  int getTerritoriesCallCount = 0;
  String? lastIfNoneMatch;
  String? lastBbox;

  ViewportTerritoriesResult Function(String bbox, String? ifNoneMatch)?
      customGetTerritories;

  @override
  Future<ViewportTerritoriesResult> getTerritories({
    required String bbox,
    double? zoom,
    String? ifNoneMatch,
    CancelToken? cancelToken,
  }) async {
    getTerritoriesCallCount++;
    lastBbox = bbox;
    lastIfNoneMatch = ifNoneMatch;

    if (customGetTerritories != null) {
      return customGetTerritories!(bbox, ifNoneMatch);
    }

    return ViewportTerritoriesResult.updated(
      collection: TerritoryCollection(
        features: [
          const TerritoryFeature(
            properties: TerritoryProperties(
              territoryId: 't1',
              ownerId: 'u1',
              ownerName: 'alex',
              areaM2: 1500,
              version: 1,
            ),
            geometry: TerritoryGeometry(type: 'Polygon', coordinates: []),
          ),
        ],
      ),
      etag: 'W/"123-1-0"',
    );
  }

  @override
  Future<TerritoryChangeResponse> getTerritoryChanges({
    required int since,
    CancelToken? cancelToken,
  }) async {
    return const TerritoryChangeResponse(
      version: 2,
      changed: TerritoryCollection(features: []),
      removed: [],
    );
  }
}

void main() {
  group('MapRepositoryImpl Viewport & ETag Tests', () {
    late MockTerritoryRemoteDataSource mockDataSource;
    late MapRepositoryImpl repository;

    setUp(() {
      mockDataSource = MockTerritoryRemoteDataSource();
      repository = MapRepositoryImpl(mockDataSource);
    });

    test('getViewportTerritories passes bounding box and saves ETag on 200 OK',
        () async {
      const bounds = ViewportBounds(
        minLng: 77.58,
        minLat: 12.96,
        maxLng: 77.61,
        maxLat: 12.99,
      );

      final result = await repository.getViewportTerritories(bounds: bounds);

      expect(result.notModified, isFalse);
      expect(result.collection?.length, 1);
      expect(result.etag, 'W/"123-1-0"');
      expect(mockDataSource.lastBbox, bounds.toBBoxString());
      expect(mockDataSource.lastIfNoneMatch, isNull);
    });

    test(
        'Subsequent call for same viewport automatically supplies cached ETag in If-None-Match',
        () async {
      const bounds = ViewportBounds(
        minLng: 77.58,
        minLat: 12.96,
        maxLng: 77.61,
        maxLat: 12.99,
      );

      // First call (200 OK)
      await repository.getViewportTerritories(bounds: bounds);
      expect(mockDataSource.lastIfNoneMatch, isNull);

      // Setup 304 response for second call
      mockDataSource.customGetTerritories = (bbox, ifNoneMatch) {
        expect(ifNoneMatch, 'W/"123-1-0"');
        return const ViewportTerritoriesResult.notModified(etag: 'W/"123-1-0"');
      };

      // Second call (304 Not Modified)
      final secondResult = await repository.getViewportTerritories(bounds: bounds);

      expect(secondResult.notModified, isTrue);
      expect(secondResult.collection, isNull);
      expect(secondResult.etag, 'W/"123-1-0"');
    });

    test('getTerritoryChanges forwards since version correctly', () async {
      final changes = await repository.getTerritoryChanges(since: 1);
      expect(changes.version, 2);
    });
  });
}
