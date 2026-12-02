import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/map/presentation/utils/polygon_simplifier.dart';

void main() {
  group('PolygonSimplifier Tests', () {
    test('Preserves ring closure (first point equals last point)', () {
      final ring = [
        [77.5900, 12.9700],
        [77.5905, 12.97001], // micro-jitter
        [77.5910, 12.9700],
        [77.5910, 12.9710],
        [77.5900, 12.9710],
        [77.5900, 12.9700], // closure
      ];

      final simplified = PolygonSimplifier.simplifyRing(ring);

      expect(simplified.length, greaterThanOrEqualTo(4));
      expect(simplified.first[0], simplified.last[0]);
      expect(simplified.first[1], simplified.last[1]);
    });

    test('Removes collinear and micro-jitter vertices along straight edges', () {
      // A rectangle with 5 collinear points along the bottom edge
      final ring = [
        [77.5900, 12.9700],
        [77.5902, 12.970005], // tiny jitter 0.5m
        [77.5904, 12.970002], // tiny jitter
        [77.5906, 12.970004], // tiny jitter
        [77.5910, 12.9700],
        [77.5910, 12.9710],
        [77.5900, 12.9710],
        [77.5900, 12.9700],
      ];

      final simplified = PolygonSimplifier.simplifyRing(ring);

      // Should eliminate the intermediate jitter points
      expect(simplified.length, lessThan(ring.length));
      expect(simplified.first[0], simplified.last[0]);
      expect(simplified.first[1], simplified.last[1]);
    });

    test('Never simplifies a valid ring to fewer than 4 points', () {
      final triangle = [
        [77.5900, 12.9700],
        [77.5910, 12.9700],
        [77.5905, 12.9710],
        [77.5900, 12.9700],
      ];

      final simplified = PolygonSimplifier.simplifyRing(triangle, tolerance: 1.0);

      // Must remain at least 4 points to remain a valid GeoJSON ring
      expect(simplified.length, 4);
    });

    test('Handles MultiPolygon coordinates cleanly', () {
      final multiPoly = [
        [
          [
            [77.5900, 12.9700],
            [77.5910, 12.9700],
            [77.5910, 12.9710],
            [77.5900, 12.9710],
            [77.5900, 12.9700],
          ]
        ]
      ];

      final result = PolygonSimplifier.simplifyCoordinates('MultiPolygon', multiPoly);
      expect(result.length, 1);
      final poly = result.first as List;
      final ring = poly.first as List;
      expect(ring.length, 5);
    });
  });
}
