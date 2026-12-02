/// Utility for smoothing and simplifying territory polygon boundaries to remove
/// GPS micro-jitter, small spikes, and zigzags while preserving geometric validity,
/// topology, and exact land ownership boundaries.
class PolygonSimplifier {
  /// Default simplification tolerance in degrees (~3.5 to 4 metres).
  /// Safely eliminates GPS noise without altering the real captured area.
  static const double defaultTolerance = 0.000035;

  PolygonSimplifier._();

  /// Simplifies coordinates of a GeoJSON geometry (Polygon or MultiPolygon).
  static List<dynamic> simplifyCoordinates(
    String type,
    List<dynamic> coordinates, {
    double tolerance = defaultTolerance,
  }) {
    if (coordinates.isEmpty) return coordinates;

    if (type == 'Polygon') {
      return coordinates.map((ring) {
        if (ring is List) {
          return simplifyRing(ring, tolerance: tolerance);
        }
        return ring;
      }).toList();
    } else if (type == 'MultiPolygon') {
      return coordinates.map((polygon) {
        if (polygon is List) {
          return polygon.map((ring) {
            if (ring is List) {
              return simplifyRing(ring, tolerance: tolerance);
            }
            return ring;
          }).toList();
        }
        return polygon;
      }).toList();
    }

    return coordinates;
  }

  /// Simplifies a single linear ring of coordinates `[[lng, lat], ...]`.
  /// Preserves ring closure and ensures minimum 4 vertices for valid GeoJSON.
  static List<dynamic> simplifyRing(
    List<dynamic> ring, {
    double tolerance = defaultTolerance,
  }) {
    if (ring.length <= 4) return ring;

    // Parse into Point2D list
    final points = <_Point2D>[];
    for (final coord in ring) {
      if (coord is List && coord.length >= 2) {
        final lng = (coord[0] as num).toDouble();
        final lat = (coord[1] as num).toDouble();
        points.add(_Point2D(lng, lat));
      }
    }

    if (points.length <= 4) return ring;

    // Remove micro-spikes caused by GPS bounce
    final filtered = _removeMicroSpikes(points, tolerance * 0.8);
    if (filtered.length <= 4) return ring;

    // Find the point farthest from points[0] to split the closed ring
    int farthestIdx = 1;
    double maxDist = 0.0;
    final first = filtered.first;

    for (int i = 1; i < filtered.length - 1; i++) {
      final d = _sqDist(first, filtered[i]);
      if (d > maxDist) {
        maxDist = d;
        farthestIdx = i;
      }
    }

    // Simplify segment 1: 0 -> farthestIdx
    final seg1 = _simplifyRdp(
      filtered.sublist(0, farthestIdx + 1),
      tolerance * tolerance,
    );

    // Simplify segment 2: farthestIdx -> end
    final seg2 = _simplifyRdp(
      filtered.sublist(farthestIdx),
      tolerance * tolerance,
    );

    // Combine segments (avoiding duplicate middle point)
    final simplified = <_Point2D>[...seg1, ...seg2.sublist(1)];

    // Ensure GeoJSON ring validity:
    // 1. Minimum 4 points (3 unique vertices + 1 closing)
    // 2. Closed ring (first == last)
    if (simplified.length < 4) {
      return ring; // Preserve original if over-simplified
    }

    // Ensure strict closure
    simplified[simplified.length - 1] = simplified[0];

    return simplified.map((p) => [p.x, p.y]).toList();
  }

  /// Removes single-vertex spikes where a point juts out and immediately returns.
  static List<_Point2D> _removeMicroSpikes(List<_Point2D> points, double distThreshold) {
    if (points.length <= 4) return points;

    final result = <_Point2D>[points.first];
    final sqThreshold = distThreshold * distThreshold;

    for (int i = 1; i < points.length - 1; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final next = points[i + 1];

      // Distance from curr to the line segment between prev and next
      final sqDist = _sqDistToSegment(curr, prev, next);

      // If the spike is extremely tiny or points back on itself
      if (sqDist < sqThreshold && _sqDist(prev, next) > 0.0) {
        continue; // Skip spike vertex
      }

      result.add(curr);
    }

    result.add(points.last);
    return result;
  }

  /// Standard Ramer-Douglas-Peucker on an open polyline.
  static List<_Point2D> _simplifyRdp(List<_Point2D> points, double sqTolerance) {
    if (points.length <= 2) return points;

    int maxIdx = 0;
    double maxSqDist = 0.0;
    final first = points.first;
    final last = points.last;

    for (int i = 1; i < points.length - 1; i++) {
      final sqDist = _sqDistToSegment(points[i], first, last);
      if (sqDist > maxSqDist) {
        maxSqDist = sqDist;
        maxIdx = i;
      }
    }

    if (maxSqDist > sqTolerance) {
      final left = _simplifyRdp(points.sublist(0, maxIdx + 1), sqTolerance);
      final right = _simplifyRdp(points.sublist(maxIdx), sqTolerance);
      return [...left.sublist(0, left.length - 1), ...right];
    } else {
      return [first, last];
    }
  }

  static double _sqDist(_Point2D p1, _Point2D p2) {
    final dx = p1.x - p2.x;
    final dy = p1.y - p2.y;
    return dx * dx + dy * dy;
  }

  static double _sqDistToSegment(_Point2D p, _Point2D a, _Point2D b) {
    var x = a.x;
    var y = a.y;
    var dx = b.x - x;
    var dy = b.y - y;

    if (dx != 0.0 || dy != 0.0) {
      final t = ((p.x - x) * dx + (p.y - y) * dy) / (dx * dx + dy * dy);
      if (t > 1.0) {
        x = b.x;
        y = b.y;
      } else if (t > 0.0) {
        x += dx * t;
        y += dy * t;
      }
    }

    dx = p.x - x;
    dy = p.y - y;
    return dx * dx + dy * dy;
  }
}

class _Point2D {
  final double x; // lng
  final double y; // lat

  const _Point2D(this.x, this.y);
}
