import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:intvl/core/constants/api_constants.dart';
import 'package:intvl/core/network/api_client.dart';
import 'package:intvl/core/storage/preferences_service.dart';
import 'package:intvl/core/storage/secure_storage_service.dart';
import 'package:intvl/features/activity/data/datasources/activity_remote_datasource.dart';
import 'package:intvl/features/activity/data/models/activity_point_model.dart';
import 'package:intvl/features/activity/data/repositories/activity_repository_impl.dart';
import 'package:intvl/features/activity/domain/entities/activity.dart';

class MockDioAdapter implements HttpClientAdapter {
  late ResponseBody Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('ActivityRepositoryImpl & Backend API Tests', () {
    late Dio dio;
    late MockDioAdapter mockAdapter;
    late ApiClient apiClient;
    late ActivityRemoteDataSourceImpl remoteDataSource;
    late ActivityRepositoryImpl repository;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));
      mockAdapter = MockDioAdapter();
      dio.httpClientAdapter = mockAdapter;

      apiClient = ApiClient(
        preferencesService: FakePreferencesService(),
        secureStorageService: FakeSecureStorageService(),
        dio: dio,
      );

      remoteDataSource = ActivityRemoteDataSourceImpl(apiClient);
      repository = ActivityRepositoryImpl(remoteDataSource);
    });

    test('getActiveActivity returns parsed session on HTTP 200', () async {
      mockAdapter.handler = (options) {
        expect(options.path, ApiConstants.activitiesActive);
        expect(options.method, 'GET');
        return ResponseBody.fromString(
          '{"activity_id": "act-123", "activity_type": "run", "status": "active", "started_at": "2026-11-12T19:00:00.000Z", "last_seq": 50}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      };

      final active = await repository.getActiveActivity();
      expect(active, isNotNull);
      expect(active!.activityId, 'act-123');
      expect(active.activityType, 'run');
      expect(active.lastSeq, 50);
    });

    test('getActiveActivity returns null on HTTP 204 No Content', () async {
      mockAdapter.handler = (options) {
        return ResponseBody.fromString('', 204);
      };

      final active = await repository.getActiveActivity();
      expect(active, isNull);
    });

    test('startActivity sends Idempotency-Key header and activity_type body', () async {
      const idempotencyKey = 'unique-key-456';

      mockAdapter.handler = (options) {
        expect(options.path, ApiConstants.activitiesStart);
        expect(options.method, 'POST');
        expect(options.headers[ApiConstants.headerIdempotencyKey], idempotencyKey);
        final data = options.data as Map<String, dynamic>;
        expect(data['activity_type'], 'walk');

        return ResponseBody.fromString(
          '{"activity_id": "new-act-789", "status": "active", "integrity_nonce": "nonce-abc", "started_at": "2026-11-12T19:00:00.000Z"}',
          201,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      };

      final response = await repository.startActivity(
        ActivityType.walk,
        idempotencyKey,
      );

      expect(response.activityId, 'new-act-789');
      expect(response.integrityNonce, 'nonce-abc');
      expect(response.status, 'active');
    });

    test('uploadPoints sends formatted GPS batch and receives contiguous watermark', () async {
      const activityId = 'act-points-test';
      final points = [
        ActivityPointModel(
          seq: 1,
          lat: 12.9716,
          lng: 77.5946,
          ts: DateTime.utc(2026, 11, 12, 19, 0, 1),
          accuracyM: 4.5,
        ),
      ];

      mockAdapter.handler = (options) {
        expect(options.path, ApiConstants.activityPoints(activityId));
        expect(options.method, 'POST');
        final data = options.data as Map<String, dynamic>;
        expect(data['points'], isA<List>());
        expect((data['points'] as List).length, 1);

        return ResponseBody.fromString(
          '{"accepted": 1, "last_seq": 1}',
          202,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      };

      final res = await repository.uploadPoints(activityId, points);
      expect(res.accepted, 1);
      expect(res.lastSeq, 1);
    });

    test('finishActivity returns validated claim result with territory delta', () async {
      const activityId = 'act-finish-test';
      const key = 'finish-key-1';

      mockAdapter.handler = (options) {
        expect(options.path, ApiConstants.activityFinish(activityId));
        expect(options.headers[ApiConstants.headerIdempotencyKey], key);

        return ResponseBody.fromString(
          '{"activity_id": "$activityId", "status": "finished", "result": "validated", "area_claimed_m2": 8500.0, "distance_m": 450.0, "covered_area_m2": 6750.0, "claims": []}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      };

      final result = await repository.finishActivity(
        activityId,
        expectedLastSeq: 10,
        idempotencyKey: key,
      );

      expect(result.isValidated, isTrue);
      expect(result.areaClaimedM2, 8500.0);
    });

    test('abandonActivity calls abandon endpoint with idempotency key', () async {
      const activityId = 'act-abandon-test';
      const key = 'abandon-key-1';

      mockAdapter.handler = (options) {
        expect(options.path, ApiConstants.activityAbandon(activityId));
        expect(options.headers[ApiConstants.headerIdempotencyKey], key);
        return ResponseBody.fromString(
          '{"activity_id": "$activityId", "status": "abandoned"}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      };

      final success = await repository.abandonActivity(activityId, key);
      expect(success, isTrue);
    });
  });
}

class FakePreferencesService implements PreferencesService {
  @override
  String getDevPlayerName() => 'test_runner';
  @override
  Future<bool> setDevPlayerName(String name) async => true;
  @override
  String getDevSecret() => 'test_secret';
  @override
  Future<bool> setDevSecret(String secret) async => true;
  @override
  ThemeMode getThemeMode() => ThemeMode.system;
  @override
  Future<bool> setThemeMode(ThemeMode mode) async => true;
  @override
  Future<bool> clear() async => true;
}

class FakeSecureStorageService implements SecureStorageService {
  @override
  Future<void> writeToken(String token) async {}
  @override
  Future<String?> readToken() async => null;
  @override
  Future<void> deleteToken() async {}
  @override
  Future<void> clearAll() async {}
}
