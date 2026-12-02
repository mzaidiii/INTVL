import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/core/errors/app_exception.dart';
import 'package:intvl/core/network/api_exception.dart';

void main() {
  group('ApiExceptionHandler', () {
    test('maps connection timeout to TimeoutException', () {
      final dioError = DioException(
        requestOptions: RequestOptions(path: '/health'),
        type: DioExceptionType.connectionTimeout,
      );

      final exception = ApiExceptionHandler.fromDioException(dioError);
      expect(exception, isA<TimeoutException>());
    });

    test('maps connection error to NetworkException', () {
      final dioError = DioException(
        requestOptions: RequestOptions(path: '/health'),
        type: DioExceptionType.connectionError,
      );

      final exception = ApiExceptionHandler.fromDioException(dioError);
      expect(exception, isA<NetworkException>());
    });

    test('maps 400 with backend schema to ValidationException', () {
      final dioError = DioException(
        requestOptions: RequestOptions(path: '/v1/players/me'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/v1/players/me'),
          statusCode: 400,
          data: {
            'error': {
              'code': 'validation_error',
              'message': 'display_name must be at least 1 character',
              'details': {'field': 'display_name'},
            },
          },
        ),
      );

      final exception = ApiExceptionHandler.fromDioException(dioError);
      expect(exception, isA<ValidationException>());
      expect(exception.message, 'display_name must be at least 1 character');
      expect(exception.code, 'validation_error');
    });

    test('maps 401 to UnauthorizedException', () {
      final dioError = DioException(
        requestOptions: RequestOptions(path: '/v1/players/me'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/v1/players/me'),
          statusCode: 401,
          data: {
            'error': {
              'code': 'unauthorized',
              'message': 'Missing authorization',
            },
          },
        ),
      );

      final exception = ApiExceptionHandler.fromDioException(dioError);
      expect(exception, isA<UnauthorizedException>());
    });

    test('maps 404 to NotFoundException', () {
      final dioError = DioException(
        requestOptions: RequestOptions(path: '/v1/unknown'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/v1/unknown'),
          statusCode: 404,
        ),
      );

      final exception = ApiExceptionHandler.fromDioException(dioError);
      expect(exception, isA<NotFoundException>());
    });

    test('maps 409 to ConflictException', () {
      final dioError = DioException(
        requestOptions: RequestOptions(path: '/v1/activities/start'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/v1/activities/start'),
          statusCode: 409,
          data: {
            'error': {
              'code': 'activity_already_active',
              'message': 'Active activity already in progress',
            },
          },
        ),
      );

      final exception = ApiExceptionHandler.fromDioException(dioError);
      expect(exception, isA<ConflictException>());
    });

    test('maps 503 to ServiceUnavailableException', () {
      final dioError = DioException(
        requestOptions: RequestOptions(path: '/v1/activities/finish'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/v1/activities/finish'),
          statusCode: 503,
          data: {
            'error': {
              'code': 'busy',
              'message': 'Service temporarily busy',
            },
          },
        ),
      );

      final exception = ApiExceptionHandler.fromDioException(dioError);
      expect(exception, isA<ServiceUnavailableException>());
    });
  });
}
