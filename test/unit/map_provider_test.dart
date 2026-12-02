import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/map/data/datasources/territory_remote_datasource.dart';
import 'package:intvl/features/map/data/models/territory_change_response.dart';
import 'package:intvl/features/map/data/models/territory_collection.dart';
import 'package:intvl/features/map/data/models/territory_feature.dart';
import 'package:intvl/features/map/data/models/territory_geometry.dart';
import 'package:intvl/features/map/data/models/territory_properties.dart';
import 'package:intvl/features/map/data/models/viewport_bounds.dart';
import 'package:intvl/features/map/domain/repositories/map_repository.dart';
import 'package:intvl/features/map/presentation/providers/map_provider.dart';

class StubMapRepository implements MapRepository {
  ViewportTerritoriesResult Function(ViewportBounds bounds, String? ifNoneMatch)?
      onGetViewport;

  int callCount = 0;

  @override
  Future<ViewportTerritoriesResult> getViewportTerritories({
    required ViewportBounds bounds,
    double? zoom,
    String? ifNoneMatch,
    CancelToken? cancelToken,
  }) async {
    callCount++;
    if (onGetViewport != null) {
      return onGetViewport!(bounds, ifNoneMatch);
    }
    return ViewportTerritoriesResult.updated(
      collection: TerritoryCollection(
        features: [
          const TerritoryFeature(
            properties: TerritoryProperties(
              territoryId: 'poly-1',
              ownerId: 'player-1',
              ownerName: 'RunnerOne',
              areaM2: 5000,
              version: 1,
            ),
            geometry: TerritoryGeometry(type: 'Polygon', coordinates: []),
          ),
        ],
      ),
      etag: 'etag-v1',
    );
  }

  @override
  Future<TerritoryChangeResponse> getTerritoryChanges({
    required int since,
    CancelToken? cancelToken,
  }) async {
    return const TerritoryChangeResponse(
      version: 1,
      changed: TerritoryCollection(features: []),
      removed: [],
    );
  }
}

void main() {
  group('MapNotifier State Management Tests', () {
    late StubMapRepository stubRepo;
    late MapNotifier notifier;

    setUp(() {
      stubRepo = StubMapRepository();
      notifier = MapNotifier(stubRepo);
    });

    tearDown(() {
      notifier.dispose();
    });

    test('Initial state is uninitialized with empty territories', () {
      expect(notifier.state.isInitialized, isFalse);
      expect(notifier.state.isLoading, isFalse);
      expect(notifier.state.territories.isEmpty, isTrue);
      expect(notifier.state.selectedTerritory, isNull);
    });

    test('fetchViewportTerritories updates state with loaded features',
        () async {
      const bounds = ViewportBounds(
        minLng: 77.58,
        minLat: 12.96,
        maxLng: 77.61,
        maxLat: 12.99,
      );

      await notifier.fetchViewportTerritories(bounds, 15.0);

      expect(notifier.state.isLoading, isFalse);
      expect(notifier.state.territories.length, 1);
      expect(notifier.state.territories.features.first.properties.territoryId, 'poly-1');
      expect(notifier.state.currentEtag, 'etag-v1');
      expect(notifier.state.error, isNull);
    });

    test('304 Not Modified retains existing polygons with updated ETag',
        () async {
      const bounds = ViewportBounds(
        minLng: 77.58,
        minLat: 12.96,
        maxLng: 77.61,
        maxLat: 12.99,
      );

      // 1. Initial 200 OK load
      await notifier.fetchViewportTerritories(bounds, 15.0);
      expect(notifier.state.territories.length, 1);

      // 2. Configure 304 response
      stubRepo.onGetViewport = (b, etag) {
        expect(etag, 'etag-v1');
        return const ViewportTerritoriesResult.notModified(etag: 'etag-v2');
      };

      // 3. Second call
      await notifier.fetchViewportTerritories(bounds, 15.0, force: true);

      expect(notifier.state.isLoading, isFalse);
      // Polygons retained!
      expect(notifier.state.territories.length, 1);
      expect(notifier.state.territories.features.first.properties.territoryId, 'poly-1');
      expect(notifier.state.currentEtag, 'etag-v2');
    });

    test('selectTerritory and clearSelectedTerritory update selection state', () {
      const feature = TerritoryFeature(
        properties: TerritoryProperties(
          territoryId: 't-test',
          ownerId: 'u-test',
          ownerName: 'Tester',
          areaM2: 1000,
          version: 1,
        ),
        geometry: TerritoryGeometry(type: 'Polygon', coordinates: []),
      );

      notifier.selectTerritory(feature);
      expect(notifier.state.selectedTerritory, equals(feature));

      notifier.clearSelectedTerritory();
      expect(notifier.state.selectedTerritory, isNull);
    });

    test('onCameraMoved debounces calls by 300ms', () async {
      const bounds = ViewportBounds(
        minLng: 77.58,
        minLat: 12.96,
        maxLng: 77.61,
        maxLat: 12.99,
      );

      notifier.onCameraMoved(bounds, 15.0);
      notifier.onCameraMoved(bounds, 15.2);
      notifier.onCameraMoved(bounds, 15.5);

      // In-flight calls should not have run immediately
      expect(stubRepo.callCount, 0);

      // Wait 350ms for debounce
      await Future.delayed(const Duration(milliseconds: 350));

      expect(stubRepo.callCount, 1);
    });
  });
}
