import 'package:dio/dio.dart';
import '../../data/datasources/territory_remote_datasource.dart';
import '../../data/models/territory_change_response.dart';
import '../../data/models/viewport_bounds.dart';

abstract class MapRepository {
  /// Fetches territory polygons for the visible map viewport.
  /// Handles ETag caching (HTTP 304) and returns [ViewportTerritoriesResult].
  Future<ViewportTerritoriesResult> getViewportTerritories({
    required ViewportBounds bounds,
    double? zoom,
    String? ifNoneMatch,
    CancelToken? cancelToken,
  });

  /// Fetches incremental changes since [since] version.
  Future<TerritoryChangeResponse> getTerritoryChanges({
    required int since,
    CancelToken? cancelToken,
  });
}
