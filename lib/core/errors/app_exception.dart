class AppException implements Exception {
  final String message;
  final String? code;
  final int? statusCode;
  final dynamic details;

  const AppException({
    required this.message,
    this.code,
    this.statusCode,
    this.details,
  });

  @override
  String toString() =>
      'AppException(statusCode: $statusCode, code: $code, message: $message)';
}

class NetworkException extends AppException {
  const NetworkException({
    super.message = 'Unable to connect to INTVL servers. Please check your internet connection.',
    super.code = 'network_error',
    super.statusCode,
    super.details,
  });
}

class TimeoutException extends AppException {
  const TimeoutException({
    super.message = 'Connection timed out while reaching the server. Please try again.',
    super.code = 'timeout_error',
    super.statusCode,
    super.details,
  });
}

class ValidationException extends AppException {
  const ValidationException({
    required super.message,
    super.code = 'validation_error',
    super.statusCode = 400,
    super.details,
  });
}

class UnauthorizedException extends AppException {
  const UnauthorizedException({
    super.message = 'Session expired or unauthorized. Please re-authenticate.',
    super.code = 'unauthorized',
    super.statusCode = 401,
    super.details,
  });
}

class ForbiddenException extends AppException {
  const ForbiddenException({
    super.message = 'Access forbidden. You do not have permission for this action.',
    super.code = 'forbidden',
    super.statusCode = 403,
    super.details,
  });
}

class NotFoundException extends AppException {
  const NotFoundException({
    super.message = 'The requested resource was not found.',
    super.code = 'not_found',
    super.statusCode = 404,
    super.details,
  });
}

class ConflictException extends AppException {
  const ConflictException({
    required super.message,
    super.code = 'conflict',
    super.statusCode = 409,
    super.details,
  });
}

class UpgradeRequiredException extends AppException {
  const UpgradeRequiredException({
    super.message = 'A newer version of INTVL is required to continue. Please update your app.',
    super.code = 'upgrade_required',
    super.statusCode = 426,
    super.details,
  });
}

class RateLimitedException extends AppException {
  const RateLimitedException({
    super.message = 'Too many requests. Please slow down and try again shortly.',
    super.code = 'rate_limited',
    super.statusCode = 429,
    super.details,
  });
}

class ServerException extends AppException {
  const ServerException({
    super.message = 'A server error occurred. Our team has been notified.',
    super.code = 'internal_error',
    super.statusCode = 500,
    super.details,
  });
}

class ServiceUnavailableException extends AppException {
  const ServiceUnavailableException({
    super.message = 'The service is temporarily busy. Please retry in a moment.',
    super.code = 'service_unavailable',
    super.statusCode = 503,
    super.details,
  });
}
