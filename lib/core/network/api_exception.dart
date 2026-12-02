import 'package:dio/dio.dart';
import '../errors/app_exception.dart';

class ApiExceptionHandler {
  ApiExceptionHandler._();

  static AppException fromDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
        return const TimeoutException(
          message: 'Connection timed out while reaching INTVL servers.',
        );
      case DioExceptionType.receiveTimeout:
        return const TimeoutException(
          message: 'The server took too long to respond. Please try again.',
        );
      case DioExceptionType.connectionError:
        return const NetworkException(
          message: 'Cannot reach INTVL server. Please check your network connection.',
        );
      case DioExceptionType.badResponse:
        return _fromResponse(error.response);
      case DioExceptionType.cancel:
        return const AppException(
          message: 'The request was cancelled.',
          code: 'request_cancelled',
        );
      case DioExceptionType.badCertificate:
        return const NetworkException(
          message: 'Security certificate verification failed.',
          code: 'bad_certificate',
        );
      case DioExceptionType.unknown:
      default:
        return AppException(
          message: error.message ?? 'An unexpected network error occurred.',
          code: 'unknown_error',
        );
    }
  }

  static AppException _fromResponse(Response? response) {
    final int? statusCode = response?.statusCode;
    final dynamic data = response?.data;

    String? serverCode;
    String? serverMessage;
    dynamic serverDetails;

    if (data is Map<String, dynamic>) {
      if (data.containsKey('error') && data['error'] is Map<String, dynamic>) {
        final errorMap = data['error'] as Map<String, dynamic>;
        serverCode = errorMap['code']?.toString();
        serverMessage = errorMap['message']?.toString();
        serverDetails = errorMap['details'];
      } else {
        serverMessage = data['message']?.toString();
        serverCode = data['code']?.toString();
      }
    }

    switch (statusCode) {
      case 400:
        return ValidationException(
          message: serverMessage ?? 'Invalid request data provided.',
          code: serverCode ?? 'validation_error',
          details: serverDetails,
        );
      case 401:
        return UnauthorizedException(
          message: serverMessage ?? 'Authentication required.',
          code: serverCode ?? 'unauthorized',
          details: serverDetails,
        );
      case 403:
        return ForbiddenException(
          message: serverMessage ?? 'Access forbidden.',
          code: serverCode ?? 'forbidden',
          details: serverDetails,
        );
      case 404:
        return NotFoundException(
          message: serverMessage ?? 'Resource not found.',
          code: serverCode ?? 'not_found',
          details: serverDetails,
        );
      case 409:
        return ConflictException(
          message: serverMessage ?? 'State conflict occurred.',
          code: serverCode ?? 'conflict',
          details: serverDetails,
        );
      case 426:
        return UpgradeRequiredException(
          message: serverMessage ?? 'App upgrade required to continue.',
          code: serverCode ?? 'upgrade_required',
          details: serverDetails,
        );
      case 429:
        return RateLimitedException(
          message: serverMessage ?? 'Rate limit exceeded. Please wait a moment.',
          code: serverCode ?? 'rate_limited',
          details: serverDetails,
        );
      case 503:
        return ServiceUnavailableException(
          message: serverMessage ?? 'Server is currently busy or undergoing maintenance.',
          code: serverCode ?? 'service_unavailable',
          details: serverDetails,
        );
      case 500:
      default:
        return ServerException(
          message: serverMessage ?? 'An internal server error occurred.',
          code: serverCode ?? 'internal_error',
          statusCode: statusCode ?? 500,
          details: serverDetails,
        );
    }
  }
}
