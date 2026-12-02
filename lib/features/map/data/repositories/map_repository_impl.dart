import 'package:dio/dio.dart';
import '../../domain/repositories/map_repository.dart';
import '../datasources/territory_remote_datasource.dart';
import '../models/territory_change_response.dart';
import '../models/viewport_bounds.dart';

class MapRepositoryImpl implements MapRepository {
  final TerritoryRemoteDataSource _remoteDataSource;

  // Lightweight memory cache for recent viewport responses
  String? _lastBbox;
  String? _lastEtag;

  MapRepositoryImpl(this._remoteDataSource);

  @override
  Future<ViewportTerritoriesResult> getViewportTerritories({
    required ViewportBounds bounds,
    double? zoom,
    String? ifNoneMatch,
    CancelToken? cancelToken,
  }) async {
    final bboxString = bounds.toBBoxString();
    final effectiveEtag = ifNoneMatch ?? (_lastBbox == bboxString ? _lastEtag : null);

    final result = await _remoteDataSource.getTerritories(
      bbox: bboxString,
      zoom: zoom,
      ifNoneMatch: effectiveEtag,
      cancelToken: cancelToken,
    );

    _lastBbox = bboxString;
    if (result.etag != null) {
      _lastEtag = result.etag;
    }

    return result;
  }

  @override
  Future<TerritoryChangeResponse> getTerritoryChanges({
    required int since,
    CancelToken? cancelToken,
  }) {
    return _remoteDataSource.getTerritoryChanges(
      since: since,
      cancelToken: cancelToken,
    );
  }
}
