import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/activity/data/models/activity_result_model.dart';
import 'package:intvl/features/activity/presentation/providers/territory_claim_provider.dart';
import 'package:intvl/features/map/data/models/territory_collection.dart';
import 'package:intvl/features/map/data/models/territory_feature.dart';
import 'package:intvl/features/map/presentation/utils/territory_color_utils.dart';
import 'package:intvl/features/profile/data/models/player_stats_model.dart';

void main() {
  group('Phase 4: Territory Gameplay & Claim Management Tests', () {
    // ── Scenario 1: Successful Capture ─────────────────────────────────
    test('Successful capture parses territory_delta and calculates camera bounds', () {
      final json = {
        'activity_id': 'act-success-101',
        'status': 'finished',
        'result': 'validated',
        'area_claimed_m2': 14250.0,
        'claims': [
          {
            'claim_id': 'claim-1',
            'loop_index': 0,
            'status': 'validated',
            'area_m2': 14250.0,
          }
        ],
        'territory_delta': {
          'type': 'FeatureCollection',
          'features': [
            {
              'type': 'Feature',
              'properties': {
                'territory_id': 'terr-poly-101',
                'owner_id': 'player-alex-uuid',
                'owner_name': 'alex',
                'area_m2': 14250.0,
                'version': 42,
              },
              'geometry': {
                'type': 'Polygon',
                'coordinates': [
                  [
                    [77.5940, 12.9710],
                    [77.5940, 12.9730],
                    [77.5960, 12.9730],
                    [77.5960, 12.9710],
                    [77.5940, 12.9710],
                  ]
                ],
              },
            }
          ],
        },
        'territories_affected': [
          {
            'owner_id': 'player-rival-sam',
            'area_lost_m2': 1200.0,
          }
        ],
        'distance_m': 650.0,
        'covered_area_m2': 18000.0,
      };

      final result = ActivityResultModel.fromJson(json);

      expect(result.isValidated, isTrue);
      expect(result.isRejected, isFalse);
      expect(result.areaClaimedM2, 14250.0);
      expect(result.claims.length, 1);
      expect(result.claims.first.status, 'validated');
      expect(result.deltaFeatures.length, 1);

      // Verify rival land captured
      expect(result.territoriesAffected.length, 1);
      expect(result.territoriesAffected.first.ownerId, 'player-rival-sam');
      expect(result.territoriesAffected.first.areaLostM2, 1200.0);

      // Verify captured bounds calculation for camera focus
      final bounds = result.capturedBounds;
      expect(bounds, isNotNull);
      expect(bounds!.minLng, lessThan(77.5940));
      expect(bounds.maxLng, greaterThan(77.5960));
      expect(bounds.minLat, lessThan(12.9710));
      expect(bounds.maxLat, greaterThan(12.9730));

      // Verify owner styling rules: current player alex gets primary green
      final fillColor = TerritoryColorUtils.getFillColorHex(
        ownerId: 'player-alex-uuid',
        ownerName: 'alex',
        currentUserId: 'player-alex-uuid',
        currentUserName: 'alex',
      );
      expect(fillColor, TerritoryColorUtils.currentUserFillHex);
    });

    // ── Scenario 2: Rejected Capture ───────────────────────────────────
    test('Rejected capture extracts specific backend reason and assigns no land', () {
      final json = {
        'activity_id': 'act-reject-202',
        'status': 'finished',
        'result': 'rejected',
        'reject_reason': 'not_closed_loop',
        'area_claimed_m2': 0,
        'claims': [
          {
            'claim_id': 'claim-rej-1',
            'loop_index': 0,
            'status': 'rejected',
            'reject_reason': 'not_closed_loop',
          }
        ],
        'territory_delta': {
          'type': 'FeatureCollection',
          'features': [],
        },
        'territories_affected': [],
        'distance_m': 1100.0,
        'covered_area_m2': 16500.0,
      };

      final result = ActivityResultModel.fromJson(json);

      expect(result.isRejected, isTrue);
      expect(result.isValidated, isFalse);
      expect(result.areaClaimedM2, 0.0);
      expect(result.deltaFeatures, isEmpty);
      expect(result.capturedBounds, isNull);

      // Verify friendly UI message mapped from reject_reason
      expect(
        result.humanReadableRejectReason,
        contains("return within 25 metres"),
      );

      // Exercise stats were still credited to player stats
      expect(result.distanceM, 1100.0);
      expect(result.coveredAreaM2, 16500.0);
    });

    // ── Scenario 3: Asynchronous Processing ────────────────────────────
    test('Asynchronous processing response (HTTP 202) is detected and handled', () {
      final json = {
        'activity_id': 'act-async-303',
        'status': 'processing',
      };

      final result = ActivityResultModel.fromJson(json);

      expect(result.isProcessing, isTrue);
      expect(result.isFinished, isFalse);
      expect(result.isValidated, isFalse);
      expect(result.isRejected, isFalse);
    });

    // ── Scenario 4: Multiple Players & Styling Isolation ───────────────
    test('Multiple players receive isolated, deterministic ownership styling', () {
      const playerAlexId = 'alex-id-111';
      const playerAlexName = 'alex';

      const playerSamId = 'sam-id-222';
      const playerSamName = 'sam';

      // 1. From Alex perspective:
      final alexAsSelfFill = TerritoryColorUtils.getFillColorHex(
        ownerId: playerAlexId,
        ownerName: playerAlexName,
        currentUserId: playerAlexId,
        currentUserName: playerAlexName,
      );
      final samAsRivalFill = TerritoryColorUtils.getFillColorHex(
        ownerId: playerSamId,
        ownerName: playerSamName,
        currentUserId: playerAlexId,
        currentUserName: playerAlexName,
      );

      expect(alexAsSelfFill, TerritoryColorUtils.currentUserFillHex);
      expect(samAsRivalFill, isNot(TerritoryColorUtils.currentUserFillHex));

      // 2. From Sam perspective:
      final samAsSelfFill = TerritoryColorUtils.getFillColorHex(
        ownerId: playerSamId,
        ownerName: playerSamName,
        currentUserId: playerSamId,
        currentUserName: playerSamName,
      );
      final alexAsRivalFill = TerritoryColorUtils.getFillColorHex(
        ownerId: playerAlexId,
        ownerName: playerAlexName,
        currentUserId: playerSamId,
        currentUserName: playerSamName,
      );

      expect(samAsSelfFill, TerritoryColorUtils.currentUserFillHex);
      expect(alexAsRivalFill, isNot(TerritoryColorUtils.currentUserFillHex));
    });

    // ── Scenario 5: Multi-Player Territory Overlap & Delta Upsert ───────
    test('Delta upsert replaces captured land and updates territory collection', () {
      final initialCollection = TerritoryCollection(
        features: [
          TerritoryFeature.fromJson({
            'type': 'Feature',
            'properties': {
              'territory_id': 'terr-1',
              'owner_id': 'sam-id-222',
              'owner_name': 'sam',
              'area_m2': 10000.0,
            },
            'geometry': {
              'type': 'Polygon',
              'coordinates': [
                [
                  [77.0, 12.0],
                  [77.0, 12.1],
                  [77.1, 12.1],
                  [77.1, 12.0],
                  [77.0, 12.0],
                ]
              ],
            },
          }),
        ],
      );

      expect(initialCollection.length, 1);
      expect(initialCollection.features.first.properties.ownerName, 'sam');

      // Alex captures territory and backend returns updated terr-1 with alex as owner
      final updatedCollection = initialCollection.upsertFeatures([
        TerritoryFeature.fromJson({
          'type': 'Feature',
          'properties': {
            'territory_id': 'terr-1',
            'owner_id': 'alex-id-111',
            'owner_name': 'alex',
            'area_m2': 10000.0,
          },
          'geometry': {
            'type': 'Polygon',
            'coordinates': [
              [
                [77.0, 12.0],
                [77.0, 12.1],
                [77.1, 12.1],
                [77.1, 12.0],
                [77.0, 12.0],
              ]
            ],
          },
        }),
      ]);

      expect(updatedCollection.length, 1);
      expect(updatedCollection.features.first.properties.ownerName, 'alex');
      expect(updatedCollection.features.first.properties.ownerId, 'alex-id-111');
    });

    // ── Scenario 6: Player Stats Model & Formatting ────────────────────
    test('PlayerStatsModel deserializes and formats square meters and hectares', () {
      final json = {
        'player_id': 'player-alex-uuid',
        'owned_area_m2': 25400.0,
        'covered_area_m2': 58000.0,
        'distance_m': 14250.0,
        'territory_count': 4,
      };

      final stats = PlayerStatsModel.fromJson(json);

      expect(stats.playerId, 'player-alex-uuid');
      expect(stats.ownedAreaM2, 25400.0);
      expect(stats.coveredAreaM2, 58000.0);
      expect(stats.distanceM, 14250.0);
      expect(stats.territoryCount, 4);

      // Formatted units
      expect(stats.formattedOwnedArea, '2.54 ha');
      expect(stats.formattedCoveredArea, '5.80 ha');
      expect(stats.formattedDistance, '14.25 km');
    });

    // ── Scenario 7: Territory Claim Provider State Machine ──────────────
    test('TerritoryClaimNotifier transitions through claim lifecycle states', () {
      final notifier = TerritoryClaimNotifier();

      expect(notifier.state.status, TerritoryClaimStatus.idle);
      expect(notifier.state.isClaimActive, isFalse);

      // Submitting
      notifier.setSubmitting('act-lifecycle-1');
      expect(notifier.state.status, TerritoryClaimStatus.submitting);
      expect(notifier.state.isClaimActive, isTrue);

      // Processing (Async 202)
      notifier.setProcessing(activityId: 'act-lifecycle-1', pollAttempts: 2);
      expect(notifier.state.status, TerritoryClaimStatus.processing);
      expect(notifier.state.pollAttempts, 2);
      expect(notifier.state.isClaimActive, isTrue);

      // Validated
      notifier.setClaimResult(const ActivityResultModel(
        activityId: 'act-lifecycle-1',
        status: 'finished',
        result: 'validated',
        areaClaimedM2: 5000.0,
      ));
      expect(notifier.state.status, TerritoryClaimStatus.validated);
      expect(notifier.state.status.isTerminal, isTrue);
      expect(notifier.state.isClaimActive, isFalse);

      // Reset
      notifier.reset();
      expect(notifier.state.status, TerritoryClaimStatus.idle);
    });
  });
}
