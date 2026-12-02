import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../constants/api_constants.dart';
import '../storage/preferences_service.dart';
import '../storage/secure_storage_service.dart';
import '../utils/logger.dart';
import 'api_exception.dart';

class AuthInterceptor extends Interceptor {
  final PreferencesService _preferencesService;
  final SecureStorageService _secureStorageService;

  AuthInterceptor(this._preferencesService, this._secureStorageService);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Standard application headers
    options.headers[ApiConstants.headerContentType] = 'application/json';
    options.headers[ApiConstants.headerAppVersion] = ApiConstants.appVersion;

    // Production Bearer token support (ready for Firebase)
    final token = await _secureStorageService.readToken();
    if (token != null && token.isNotEmpty) {
      options.headers[ApiConstants.headerAuthorization] = 'Bearer $token';
    } else {
      // In development mode, supply X-Dev-Player and X-Dev-Secret headers
      final devPlayer = _preferencesService.getDevPlayerName();
      if (devPlayer.isNotEmpty) {
        options.headers[ApiConstants.headerDevPlayer] = devPlayer;
      }
      final devSecret = _preferencesService.getDevSecret();
      if (devSecret.isNotEmpty) {
        options.headers[ApiConstants.headerDevSecret] = devSecret;
      }
    }

    return handler.next(options);
  }
}

class AppLoggingInterceptor extends Interceptor {
  final Stopwatch _stopwatch = Stopwatch();

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _stopwatch.reset();
    _stopwatch.start();

    if (kDebugMode) {
      final sanitizedHeaders = Map<String, dynamic>.from(options.headers);
      if (sanitizedHeaders.containsKey(ApiConstants.headerAuthorization)) {
        sanitizedHeaders[ApiConstants.headerAuthorization] = 'Bearer [REDACTED]';
      }
      if (sanitizedHeaders.containsKey(ApiConstants.headerDevSecret)) {
        sanitizedHeaders[ApiConstants.headerDevSecret] = '[REDACTED]';
      }

      appLogger.d(
        '--> ${options.method.toUpperCase()} ${options.uri}\n'
        'Headers: $sanitizedHeaders\n'
        'Data: ${options.data}',
      );
    }
    return handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    _stopwatch.stop();
    if (kDebugMode) {
      appLogger.d(
        '<-- ${response.statusCode} ${response.requestOptions.uri} (${_stopwatch.elapsedMilliseconds}ms)\n'
        'Response: ${response.data}',
      );
    }
    return handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _stopwatch.stop();
    if (kDebugMode) {
      appLogger.e(
        '<-- ERROR ${err.response?.statusCode} ${err.requestOptions.uri} (${_stopwatch.elapsedMilliseconds}ms)\n'
        'Message: ${err.message}\n'
        'Response: ${err.response?.data}',
      );
    }
    return handler.next(err);
  }
}

class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final appException = ApiExceptionHandler.fromDioException(err);
    final enrichedError = err.copyWith(
      error: appException,
      message: appException.message,
    );
    return handler.next(enrichedError);
  }
}
