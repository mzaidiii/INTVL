import 'package:dio/dio.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../models/territory_change_response.dart';
import '../models/territory_collection.dart';

/// Result wrapper for viewport territory queries supporting HTTP 304 Not Modified.
class ViewportTerritoriesResult {
  final bool notModified;
  final TerritoryCollection? collection;
  final String? etag;

  const ViewportTerritoriesResult.notModified({this.etag})
      : notModified = true,
        collection = null;

  const ViewportTerritoriesResult.updated({
    required this.collection,
    this.etag,
  }) : notModified = false;
}

abstract class TerritoryRemoteDataSource {
  /// Fetches territory polygons for the current bounding box.
  /// Supports ETag validation (HTTP 304 Not Modified).
  Future<ViewportTerritoriesResult> getTerritories({
    required String bbox,
    double? zoom,
    String? ifNoneMatch,
    CancelToken? cancelToken,
  });

  /// Incremental changes feed since a known version.
  Future<TerritoryChangeResponse> getTerritoryChanges({
    required int since,
    CancelToken? cancelToken,
  });
}

class TerritoryRemoteDataSourceImpl implements TerritoryRemoteDataSource {
  final ApiClient _apiClient;

  TerritoryRemoteDataSourceImpl(this._apiClient);

  @override
  Future<ViewportTerritoriesResult> getTerritories({
    required String bbox,
    double? zoom,
    String? ifNoneMatch,
    CancelToken? cancelToken,
  }) async {
    final queryParams = <String, dynamic>{
      'bbox': bbox,
    };
    if (zoom != null) {
      queryParams['zoom'] = zoom.round();
    }

    final headers = <String, dynamic>{};
    if (ifNoneMatch != null && ifNoneMatch.isNotEmpty) {
      headers[ApiConstants.headerIfNoneMatch] = ifNoneMatch;
    }

    final response = await _apiClient.get(
      ApiConstants.territories,
      queryParameters: queryParams,
      options: Options(
        headers: headers,
        validateStatus: (status) =>
            status != null && ((status >= 200 && status < 300) || status == 304),
      ),
      cancelToken: cancelToken,
    );

    final rawEtag = response.headers.value(ApiConstants.headerETag);
    final etag = rawEtag?.replaceAll(r'\"', '"');

    if (response.statusCode == 304) {
      return ViewportTerritoriesResult.notModified(etag: etag ?? ifNoneMatch);
    }

    final collection = TerritoryCollection.fromJson(
      response.data as Map<String, dynamic>,
    );
    return ViewportTerritoriesResult.updated(
      collection: collection,
      etag: etag,
    );
  }

  @override
  Future<TerritoryChangeResponse> getTerritoryChanges({
    required int since,
    CancelToken? cancelToken,
  }) async {
    final response = await _apiClient.get(
      ApiConstants.territoryChanges,
      queryParameters: {'since': since},
      cancelToken: cancelToken,
    );

    return TerritoryChangeResponse.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}
