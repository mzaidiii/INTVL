/// Geometry representation of a territory (Polygon or MultiPolygon).
class TerritoryGeometry {
  final String type;
  final List<dynamic> coordinates;

  const TerritoryGeometry({
    required this.type,
    required this.coordinates,
  });

  factory TerritoryGeometry.fromJson(Map<String, dynamic> json) {
    return TerritoryGeometry(
      type: (json['type'] ?? 'Polygon').toString(),
      coordinates: (json['coordinates'] as List<dynamic>?) ?? const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'coordinates': coordinates,
    };
  }

  bool get isPolygon => type == 'Polygon';
  bool get isMultiPolygon => type == 'MultiPolygon';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TerritoryGeometry &&
        other.type == type &&
        _deepListEquals(other.coordinates, coordinates);
  }

  @override
  int get hashCode => Object.hash(type, coordinates.length);

  static bool _deepListEquals(List<dynamic> a, List<dynamic> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      final elemA = a[i];
      final elemB = b[i];
      if (elemA is List && elemB is List) {
        if (!_deepListEquals(elemA, elemB)) return false;
      } else if (elemA != elemB) {
        return false;
      }
    }
    return true;
  }
}
