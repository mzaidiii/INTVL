import '../../presentation/utils/polygon_simplifier.dart';
import '../../presentation/utils/territory_color_utils.dart';
import 'territory_geometry.dart';
import 'territory_properties.dart';

/// Single GeoJSON territory Feature.
class TerritoryFeature {
  final String type;
  final TerritoryProperties properties;
  final TerritoryGeometry geometry;

  const TerritoryFeature({
    this.type = 'Feature',
    required this.properties,
    required this.geometry,
  });

  factory TerritoryFeature.fromJson(Map<String, dynamic> json) {
    return TerritoryFeature(
      type: (json['type'] ?? 'Feature').toString(),
      properties: TerritoryProperties.fromJson(
        (json['properties'] as Map<String, dynamic>?) ?? {},
      ),
      geometry: TerritoryGeometry.fromJson(
        (json['geometry'] as Map<String, dynamic>?) ?? {},
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'properties': properties.toJson(),
      'geometry': geometry.toJson(),
    };
  }

  /// Converts this feature to a GeoJSON Map enriched with data-driven styling
  /// properties (`fill_color`, `stroke_color`) for Mapbox GPU layer expressions.
  Map<String, dynamic> toGeoJsonMap({
    String? currentUserId,
    String? currentUserName,
  }) {
    final fillColor = TerritoryColorUtils.getFillColorHex(
      ownerId: properties.ownerId,
      ownerName: properties.ownerName,
      currentUserId: currentUserId,
      currentUserName: currentUserName,
    );

    final strokeColor = TerritoryColorUtils.getStrokeColorHex(
      ownerId: properties.ownerId,
      ownerName: properties.ownerName,
      currentUserId: currentUserId,
      currentUserName: currentUserName,
    );

    final isOwned = TerritoryColorUtils.isCurrentUser(
      ownerId: properties.ownerId,
      ownerName: properties.ownerName,
      currentUserId: currentUserId,
      currentUserName: currentUserName,
    );

    final renderCoordinates = PolygonSimplifier.simplifyCoordinates(
      geometry.type,
      geometry.coordinates,
    );

    return {
      'type': 'Feature',
      'id': properties.territoryId,
      'properties': {
        ...properties.toJson(),
        'fill_color': fillColor,
        'stroke_color': strokeColor,
        'is_owned': isOwned,
      },
      'geometry': {
        'type': geometry.type,
        'coordinates': renderCoordinates,
      },
    };
  }

  /// Whether this territory belongs to the current user.
  bool isOwnedBy({String? currentUserId, String? currentUserName}) {
    return TerritoryColorUtils.isCurrentUser(
      ownerId: properties.ownerId,
      ownerName: properties.ownerName,
      currentUserId: currentUserId,
      currentUserName: currentUserName,
    );
  }

  /// Human-readable formatted area string (e.g., '10,245 m²' or '1.25 km²').
  String get formattedArea {
    final area = properties.areaM2;
    if (area >= 1000000) {
      return '${(area / 1000000).toStringAsFixed(2)} km²';
    } else if (area >= 10000) {
      return '${_formatThousands(area.round())} m²';
    } else {
      return '${_formatThousands(area.round())} m²';
    }
  }

  static String _formatThousands(num number) {
    final str = number.toString();
    final buffer = StringBuffer();
    var count = 0;
    for (var i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count % 3 == 0 && i > 0) {
        buffer.write(',');
      }
    }
    return buffer.toString().split('').reversed.join();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TerritoryFeature &&
        other.type == type &&
        other.properties == properties &&
        other.geometry == geometry;
  }

  @override
  int get hashCode => Object.hash(type, properties, geometry);
}
