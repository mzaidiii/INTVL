import 'dart:async';
import 'package:dio/dio.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/logger.dart';
import '../../domain/entities/activity.dart';
import '../models/active_activity_response.dart';
import '../models/activity_pause_response.dart';
import '../models/activity_point_model.dart';
import '../models/activity_points_response.dart';
import '../models/activity_result_model.dart';
import '../models/activity_start_response.dart';

abstract class ActivityRemoteDataSource {
  Future<ActiveActivityResponse?> getActiveActivity();

  Future<ActivityStartResponse> startActivity({
    required ActivityType type,
    required String idempotencyKey,
  });

  Future<ActivityPointsResponse> uploadPoints({
    required String activityId,
    required List<ActivityPointModel> points,
  });

  Future<ActivityPauseResponse> pauseActivity({
    required String activityId,
    required int lastSeq,
    required String idempotencyKey,
  });

  Future<bool> resumeActivity({
    required String activityId,
    required String idempotencyKey,
  });

  Future<ActivityResultModel> finishActivity({
    required String activityId,
    required int expectedLastSeq,
    required String idempotencyKey,
    String? integrityToken,
    Map<String, dynamic>? deviceMeta,
  });

  Future<ActivityResultModel> getActivityDetails(String activityId);

  Future<bool> abandonActivity({
    required String activityId,
    required String idempotencyKey,
  });
}

class ActivityRemoteDataSourceImpl implements ActivityRemoteDataSource {
  final ApiClient _apiClient;

  ActivityRemoteDataSourceImpl(this._apiClient);

  @override
  Future<ActiveActivityResponse?> getActiveActivity() async {
    try {
      final response = await _apiClient.get(ApiConstants.activitiesActive);
      if (response.statusCode == 204 || response.data == null) {
        return null;
      }
      return ActiveActivityResponse.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on NotFoundException {
      return null;
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(message: 'Failed to check active activity: $e');
    }
  }

  @override
  Future<ActivityStartResponse> startActivity({
    required ActivityType type,
    required String idempotencyKey,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.activitiesStart,
        data: {
          'activity_type': type.toJson(),
        },
        options: Options(
          headers: {
            ApiConstants.headerIdempotencyKey: idempotencyKey,
          },
        ),
      );

      return ActivityStartResponse.fromJson(
        response.data as Map<String, dynamic>,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(message: 'Failed to start activity: $e');
    }
  }

  @override
  Future<ActivityPointsResponse> uploadPoints({
    required String activityId,
    required List<ActivityPointModel> points,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.activityPoints(activityId),
        data: {
          'points': points.map((p) => p.toJson()).toList(),
        },
      );

      return ActivityPointsResponse.fromJson(
        response.data as Map<String, dynamic>,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(message: 'Failed to upload GPS points: $e');
    }
  }

  @override
  Future<ActivityPauseResponse> pauseActivity({
    required String activityId,
    required int lastSeq,
    required String idempotencyKey,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.activityPause(activityId),
        data: {'last_seq': lastSeq},
        options: Options(
          headers: {
            ApiConstants.headerIdempotencyKey: idempotencyKey,
          },
        ),
      );
      return ActivityPauseResponse.fromJson(
        response.data as Map<String, dynamic>,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(message: 'Failed to pause activity: $e');
    }
  }

  @override
  Future<bool> resumeActivity({
    required String activityId,
    required String idempotencyKey,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.activityResume(activityId),
        options: Options(
          headers: {
            ApiConstants.headerIdempotencyKey: idempotencyKey,
          },
        ),
      );
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(message: 'Failed to resume activity: $e');
    }
  }

  @override
  Future<ActivityResultModel> finishActivity({
    required String activityId,
    required int expectedLastSeq,
    required String idempotencyKey,
    String? integrityToken,
    Map<String, dynamic>? deviceMeta,
  }) async {
    int attempts = 0;
    while (attempts < 3) {
      attempts++;
      try {
        final response = await _apiClient.post(
          ApiConstants.activityFinish(activityId),
          data: {
            'expected_last_seq': expectedLastSeq,
            'device_integrity_token': integrityToken ?? 'valid_token',
            // ignore: use_null_aware_elements
            if (deviceMeta != null) 'device_meta': deviceMeta,
          },
          options: Options(
            headers: {
              ApiConstants.headerIdempotencyKey: idempotencyKey,
            },
          ),
        );

        return ActivityResultModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      } on ServiceUnavailableException {
        // HTTP 503 Busy / Lock Contention -> Retry with same idempotency key
        if (attempts < 3) {
          final delayMs = 300 * attempts + (100 * (attempts % 2));
          appLogger.w('Finish activity encountered 503 Busy. Retrying in ${delayMs}ms (attempt $attempts)...');
          await Future.delayed(Duration(milliseconds: delayMs));
          continue;
        }
        rethrow;
      } catch (e) {
        if (e is AppException) rethrow;
        throw AppException(message: 'Failed to finish activity: $e');
      }
    }
    throw const ServiceUnavailableException(
      message: 'Service is temporarily busy. Please retry.',
    );
  }

  @override
  Future<ActivityResultModel> getActivityDetails(String activityId) async {
    try {
      final response = await _apiClient.get(
        ApiConstants.activityDetails(activityId),
      );
      return ActivityResultModel.fromJson(
        response.data as Map<String, dynamic>,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(message: 'Failed to fetch activity details: $e');
    }
  }

  @override
  Future<bool> abandonActivity({
    required String activityId,
    required String idempotencyKey,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.activityAbandon(activityId),
        options: Options(
          headers: {
            ApiConstants.headerIdempotencyKey: idempotencyKey,
          },
        ),
      );
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(message: 'Failed to abandon activity: $e');
    }
  }
}
