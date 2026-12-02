import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/core/network/api_client.dart';
import 'package:intvl/core/storage/preferences_service.dart';
import 'package:intvl/core/storage/secure_storage_service.dart';
import 'package:intvl/features/leaderboard/data/datasources/leaderboard_remote_datasource.dart';
import 'package:intvl/features/leaderboard/data/repositories/leaderboard_repository_impl.dart';
import 'package:intvl/features/leaderboard/domain/entities/leaderboard_entry.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late PreferencesService prefsService;
  late SecureStorageService secureStorageService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    prefsService = PreferencesService(prefs);
    secureStorageService = SecureStorageService();
  });

  group('Leaderboard Feature Tests', () {
    test('LeaderboardRepositoryImpl fetches and maps entries correctly', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'metric': 'area-owned',
                  'unit': 'm2',
                  'entries': [
                    {
                      'rank': 1,
                      'player_id': 'p-1',
                      'player_name': 'Champion Runner',
                      'value': 250000.0,
                    },
                    {
                      'rank': 2,
                      'player_id': 'p-2',
                      'player_name': 'Speedster',
                      'value': 120000.0,
                    },
                  ],
                  'me': {
                    'rank': 2,
                    'value': 120000.0,
                  },
                },
              ),
            );
          },
        ),
      );

      final apiClient = ApiClient(
        preferencesService: prefsService,
        secureStorageService: secureStorageService,
        dio: dio,
      );

      final dataSource = LeaderboardRemoteDataSourceImpl(apiClient);
      final repository = LeaderboardRepositoryImpl(dataSource);

      final data = await repository.getLeaderboard(LeaderboardMetric.areaOwned);

      expect(data.metric, 'area-owned');
      expect(data.unit, 'm2');
      expect(data.entries.length, 2);
      expect(data.entries.first.playerName, 'Champion Runner');
      expect(data.entries.first.isTopThree, isTrue);
      expect(data.me?.rank, 2);
      expect(data.me?.value, 120000.0);
    });

    test('LeaderboardMetric value formatting works accurately', () {
      expect(LeaderboardMetric.areaOwned.formatValue(500), '500 m²');
      expect(LeaderboardMetric.areaOwned.formatValue(25000), '2.50 ha');
      expect(LeaderboardMetric.areaOwned.formatValue(1500000), '1.50 km²');

      expect(LeaderboardMetric.distance.formatValue(850), '850 m');
      expect(LeaderboardMetric.distance.formatValue(4200), '4.20 km');
    });
  });
}
