import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/activity/data/models/active_activity_response.dart';
import 'package:intvl/features/activity/data/models/activity_point_model.dart';
import 'package:intvl/features/activity/data/models/activity_points_response.dart';
import 'package:intvl/features/activity/data/models/activity_result_model.dart';
import 'package:intvl/features/activity/data/models/activity_start_response.dart';
import 'package:intvl/features/activity/domain/entities/activity.dart';

void main() {
  group('Activity Models Serialization & Geometry Tests', () {
    test('ActivityPointModel serializes to JSON with UTC ISO 8601 timestamp', () {
      final now = DateTime.utc(2026, 11, 12, 19, 0, 1);
      final point = ActivityPointModel(
        seq: 1,
        lat: 12.9716,
        lng: 77.5946,
        ts: now,
        accuracyM: 4.5,
      );

      final json = point.toJson();
      expect(json['seq'], 1);
      expect(json['lat'], 12.9716);
      expect(json['lng'], 77.5946);
      expect(json['ts'], '2026-11-12T19:00:01.000Z');
      expect(json['accuracy_m'], 4.5);

      final deserialized = ActivityPointModel.fromJson(json);
      expect(deserialized.seq, 1);
      expect(deserialized.lat, 12.9716);
      expect(deserialized.lng, 77.5946);
      expect(deserialized.accuracyM, 4.5);
    });

    test('ActivityStartResponse deserializes correctly from backend JSON', () {
      final json = {
        'activity_id': 'd3b07384-d113-494b-9c8e-09a5c8893b11',
        'status': 'active',
        'integrity_nonce': 'a8f3b4c1e92d05f7',
        'started_at': '2026-11-12T19:00:00.000Z',
      };

      final response = ActivityStartResponse.fromJson(json);
      expect(response.activityId, 'd3b07384-d113-494b-9c8e-09a5c8893b11');
      expect(response.status, 'active');
      expect(response.integrityNonce, 'a8f3b4c1e92d05f7');
      expect(response.startedAt, DateTime.utc(2026, 11, 12, 19, 0, 0));
    });

    test('ActiveActivityResponse handles active session and parses last_seq', () {
      final json = {
        'activity_id': 'd3b07384-d113-494b-9c8e-09a5c8893b11',
        'activity_type': 'walk',
        'status': 'active',
        'started_at': '2026-11-12T19:00:00.000Z',
        'last_point_at': '2026-11-12T19:14:20.000Z',
        'last_seq': 85,
      };

      final response = ActiveActivityResponse.fromJson(json);
      expect(response.activityId, 'd3b07384-d113-494b-9c8e-09a5c8893b11');
      expect(response.activityType, 'walk');
      expect(response.lastSeq, 85);
      expect(response.lastPointAt, DateTime.utc(2026, 11, 12, 19, 14, 20));
    });

    test('ActivityPointsResponse deserializes accepted count and watermark', () {
      final json = {'accepted': 20, 'last_seq': 45};
      final response = ActivityPointsResponse.fromJson(json);
      expect(response.accepted, 20);
      expect(response.lastSeq, 45);
    });

    test('ActivityResultModel parses validated claim result and territory delta', () {
      final json = {
        'activity_id': 'd3b07384-d113-494b-9c8e-09a5c8893b11',
        'status': 'finished',
        'result': 'validated',
        'area_claimed_m2': 10245.5,
        'claims': [
          {
            'claim_id': 'fa803d52-5a21-4f9e-a0a3-a9d0738d8101',
            'loop_index': 0,
            'status': 'validated',
            'area_m2': 10245.5,
          }
        ],
        'distance_m': 420.8,
        'covered_area_m2': 6310.2,
      };

      final result = ActivityResultModel.fromJson(json);
      expect(result.isValidated, isTrue);
      expect(result.isFinished, isTrue);
      expect(result.areaClaimedM2, 10245.5);
      expect(result.distanceM, 420.8);
      expect(result.coveredAreaM2, 6310.2);
      expect(result.claims.length, 1);
      expect(result.claims.first.claimId, 'fa803d52-5a21-4f9e-a0a3-a9d0738d8101');
    });

    test('ActivityResultModel translates reject reasons to user-friendly messages', () {
      final json = {
        'activity_id': 'd3b07384-d113-494b-9c8e-09a5c8893b11',
        'status': 'finished',
        'result': 'rejected',
        'reject_reason': 'not_closed_loop',
        'area_claimed_m2': 0,
        'distance_m': 850.5,
        'covered_area_m2': 12750.0,
      };

      final result = ActivityResultModel.fromJson(json);
      expect(result.isRejected, isTrue);
      expect(result.isValidated, isFalse);
      expect(
        result.humanReadableRejectReason,
        contains("Your path didn't close"),
      );

      final thinResult = ActivityResultModel(
        activityId: 'test',
        status: 'finished',
        result: 'rejected',
        rejectReason: 'loop_too_thin',
      );
      expect(thinResult.humanReadableRejectReason, contains('too narrow'));

      final smallResult = ActivityResultModel(
        activityId: 'test',
        status: 'finished',
        result: 'rejected',
        rejectReason: 'area_too_small',
      );
      expect(smallResult.humanReadableRejectReason, contains('150 m²'));
    });

    test('ActivityType enum supports walk and run mapping', () {
      expect(ActivityType.fromString('walk'), ActivityType.walk);
      expect(ActivityType.fromString('run'), ActivityType.run);
      expect(ActivityType.fromString('RUN'), ActivityType.run);
      expect(ActivityType.walk.displayName, 'Walk');
      expect(ActivityType.run.displayName, 'Run');
      expect(ActivityType.walk.toJson(), 'walk');
      expect(ActivityType.run.toJson(), 'run');
    });
  });
}
