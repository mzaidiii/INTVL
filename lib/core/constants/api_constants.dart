class ApiConstants {
  ApiConstants._();

  /// Backend Base URL
  static const String baseUrl = 'https://territory-backend-jl8h.onrender.com';

  /// Client App Version
  static const String appVersion = '1.0.0';

  /// Header names
  static const String headerDevPlayer = 'X-Dev-Player';
  static const String headerDevSecret = 'X-Dev-Secret';
  static const String headerAppVersion = 'X-App-Version';
  static const String headerContentType = 'Content-Type';
  static const String headerAuthorization = 'Authorization';
  static const String headerRequestId = 'X-Request-Id';
  static const String headerIfNoneMatch = 'If-None-Match';
  static const String headerETag = 'ETag';
  static const String headerIdempotencyKey = 'Idempotency-Key';

  /// Default development player nickname and secret
  static const String defaultDevPlayer = 'alice';
  static const String defaultDevSecret =
      'cb6763e992df8bb5eec17e92e815766702a72535449d472a8a55736b85f83363';

  /// Endpoints
  static const String health = '/health';
  static const String playerMe = '/v1/players/me';
  static const String territories = '/v1/territories';
  static const String territoryChanges = '/v1/territories/changes';
  static const String activitiesActive = '/v1/activities/active';
  static const String activitiesStart = '/v1/activities/start';

  static String activityPoints(String id) => '/v1/activities/$id/points';
  static String activityPause(String id) => '/v1/activities/$id/pause';
  static String activityResume(String id) => '/v1/activities/$id/resume';
  static String activityFinish(String id) => '/v1/activities/$id/finish';
  static String activityDetails(String id) => '/v1/activities/$id';
  static String activityAbandon(String id) => '/v1/activities/$id/abandon';
  static const String playerActivities = '/v1/players/me/activities';
  static String playerProfile(String id) => '/v1/players/$id';
  static String playerStats(String id) => '/v1/players/$id/stats';
  static String leaderboard(String metric) => '/v1/leaderboards/$metric';

  /// Dev & Simulation Endpoints
  static const String devTestUsers = '/dev/test-users';
  static const String devClaimShape = '/dev/claim-shape';
  static String devScenario(String name) => '/dev/scenarios/$name';
  static const String devReset = '/dev/reset';

  /// Timeouts
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);
  static const Duration sendTimeout = Duration(seconds: 15);
}
