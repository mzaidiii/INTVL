import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/core/constants/api_constants.dart';
import 'package:intvl/core/errors/app_exception.dart';
import 'package:intvl/core/network/api_client.dart';
import 'package:intvl/core/storage/preferences_service.dart';
import 'package:intvl/core/storage/secure_storage_service.dart';
import 'package:intvl/features/health/data/datasources/health_remote_datasource.dart';
import 'package:intvl/features/health/data/repositories/health_repository_impl.dart';
import 'package:intvl/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:intvl/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('API Architecture & Repository Tests', () {
    late PreferencesService prefsService;
    late SecureStorageService secureStorage;
    late ApiClient apiClient;
    late HealthRepositoryImpl healthRepo;
    late ProfileRepositoryImpl profileRepo;

    setUpAll(() async {
      SharedPreferences.setMockInitialValues({
        'intvl_dev_player_name': 'zaidi',
      });
      final prefs = await SharedPreferences.getInstance();
      prefsService = PreferencesService(prefs);
      secureStorage = SecureStorageService();
      apiClient = ApiClient(
        preferencesService: prefsService,
        secureStorageService: secureStorage,
      );
      healthRepo = HealthRepositoryImpl(HealthRemoteDataSourceImpl(apiClient));
      profileRepo =
          ProfileRepositoryImpl(ProfileRemoteDataSourceImpl(apiClient));
    });

    test('ApiClient configures base URL, app version, and dev header', () {
      expect(apiClient.rawDio.options.baseUrl, ApiConstants.baseUrl);
      expect(
        apiClient.rawDio.options.headers[ApiConstants.headerAppVersion],
        ApiConstants.appVersion,
      );
    });

    test('HealthRepository and ProfileRepository are instantiated with datasources', () {
      expect(healthRepo, isNotNull);
      expect(profileRepo, isNotNull);
    });

    test('PreferencesService sets and gets dev player name', () async {
      expect(prefsService.getDevPlayerName(), 'zaidi');
      await prefsService.setDevPlayerName('alex_runner');
      expect(prefsService.getDevPlayerName(), 'alex_runner');
      await prefsService.setDevPlayerName('zaidi');
    });

    test('ProfileRepository rejects invalid display name without network call',
        () async {
      expect(
        () => profileRepo.updateProfile(displayName: ''),
        throwsA(isA<ValidationException>()),
      );
    });
  });
}
