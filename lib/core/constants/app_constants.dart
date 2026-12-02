class SeededTestPlayer {
  final String name;
  final String uuid;
  final String displayName;

  const SeededTestPlayer({
    required this.name,
    required this.uuid,
    required this.displayName,
  });
}

class AppConstants {
  AppConstants._();

  static const String appName = 'INTVL';
  static const String appTagline = 'Territory Conquest Fitness';

  // SharedPreferences Keys
  static const String keyThemeMode = 'intvl_theme_mode';
  static const String keyDevPlayerName = 'intvl_dev_player_name';
  static const String keyDevSecret = 'intvl_dev_secret';

  // Secure Storage Keys
  static const String keyAuthToken = 'intvl_auth_token';
  static const String keyRefreshToken = 'intvl_refresh_token';

  // Profile Constraints
  static const int minDisplayNameLength = 1;
  static const int maxDisplayNameLength = 40;

  // Authoritative Seeded Test Players (from Integration Manual Section 3A)
  static const List<SeededTestPlayer> seededTestPlayers = [
    SeededTestPlayer(
      name: 'alice',
      uuid: '00000000-0000-4000-8000-000000000001',
      displayName: 'Alice',
    ),
    SeededTestPlayer(
      name: 'bob',
      uuid: '00000000-0000-4000-8000-000000000002',
      displayName: 'Bob',
    ),
    SeededTestPlayer(
      name: 'carol',
      uuid: '00000000-0000-4000-8000-000000000003',
      displayName: 'Carol',
    ),
    SeededTestPlayer(
      name: 'dave',
      uuid: '00000000-0000-4000-8000-000000000004',
      displayName: 'Dave',
    ),
    SeededTestPlayer(
      name: 'erin',
      uuid: '00000000-0000-4000-8000-000000000005',
      displayName: 'Erin',
    ),
  ];
}
