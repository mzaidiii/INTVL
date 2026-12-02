/// Geographic bounding box for map viewport queries.
///
/// PostGIS and GeoJSON coordinate ordering: `[longitude, latitude]`.
/// BBox string format: `minLng,minLat,maxLng,maxLat`.
class ViewportBounds {
  final double minLng;
  final double minLat;
  final double maxLng;
  final double maxLat;

  const ViewportBounds({
    required this.minLng,
    required this.minLat,
    required this.maxLng,
    required this.maxLat,
  });

  /// Formats bounds as standard query parameter: `minLng,minLat,maxLng,maxLat`.
  String toBBoxString() {
    return '${minLng.toStringAsFixed(6)},${minLat.toStringAsFixed(6)},'
        '${maxLng.toStringAsFixed(6)},${maxLat.toStringAsFixed(6)}';
  }

  /// Whether a point (lng, lat) is within this bounding box.
  bool contains(double lng, double lat) {
    return lng >= minLng && lng <= maxLng && lat >= minLat && lat <= maxLat;
  }

  /// Center longitude.
  double get centerLng => (minLng + maxLng) / 2.0;

  /// Center latitude.
  double get centerLat => (minLat + maxLat) / 2.0;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ViewportBounds &&
        (other.minLng - minLng).abs() < 1e-6 &&
        (other.minLat - minLat).abs() < 1e-6 &&
        (other.maxLng - maxLng).abs() < 1e-6 &&
        (other.maxLat - maxLat).abs() < 1e-6;
  }

  @override
  int get hashCode => Object.hash(
        (minLng * 1e4).round(),
        (minLat * 1e4).round(),
        (maxLng * 1e4).round(),
        (maxLat * 1e4).round(),
      );

  @override
  String toString() => 'ViewportBounds(${toBBoxString()})';
}
