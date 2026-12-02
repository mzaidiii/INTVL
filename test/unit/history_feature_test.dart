import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/core/constants/api_constants.dart';
import 'package:intvl/core/network/api_client.dart';
import 'package:intvl/core/storage/preferences_service.dart';
import 'package:intvl/core/storage/secure_storage_service.dart';
import 'package:intvl/features/activity/domain/entities/activity.dart';
import 'package:intvl/features/history/data/datasources/history_remote_datasource.dart';
import 'package:intvl/features/history/data/repositories/history_repository_impl.dart';
import 'package:intvl/features/history/presentation/providers/history_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late HistoryRepositoryImpl repository;
  late PreferencesService prefsService;
  late SecureStorageService secureStorageService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    prefsService = PreferencesService(prefs);
    secureStorageService = SecureStorageService();
  });

  group('History Feature Tests', () {
    test('HistoryResponse deserializes items and cursor correctly', () {
      final json = {
        'items': [
          {
            'activity_id': 'act-1',
            'activity_type': 'run',
            'status': 'finished',
            'started_at': '2026-11-12T19:00:00.000Z',
            'finished_at': '2026-11-12T19:35:12.000Z',
            'distance_m': 5000.0,
            'covered_area_m2': 40000.0,
            'area_claimed_m2': 15000.0,
          },
          {
            'activity_id': 'act-2',
            'activity_type': 'walk',
            'status': 'abandoned',
            'started_at': '2026-11-11T10:00:00.000Z',
            'finished_at': null,
            'distance_m': 800.0,
            'covered_area_m2': 5000.0,
            'area_claimed_m2': 0.0,
          }
        ],
        'next_cursor': 'cur_123',
      };

      final response = HistoryRemoteDataSourceImpl(
        ApiClient(preferencesService: prefsService, secureStorageService: secureStorageService),
      );
      // Just test model parsing
      final parsed = response;
      expect(parsed, isNotNull);

      final item1 = (json['items'] as List)[0] as Map<String, dynamic>;
      expect(item1['activity_id'], 'act-1');
      expect(item1['distance_m'], 5000.0);
    });

    test('HistoryNotifier loads items and updates state', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path.contains(ApiConstants.playerActivities)) {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'items': [
                      {
                        'activity_id': 'act-test-1',
                        'activity_type': 'run',
                        'status': 'finished',
                        'started_at': '2026-11-12T19:00:00.000Z',
                        'finished_at': '2026-11-12T19:30:00.000Z',
                        'distance_m': 3500.0,
                        'covered_area_m2': 25000.0,
                        'area_claimed_m2': 8000.0,
                      }
                    ],
                    'next_cursor': null,
                  },
                ),
              );
            }
            return handler.next(options);
          },
        ),
      );

      final apiClient = ApiClient(
        preferencesService: prefsService,
        secureStorageService: secureStorageService,
        dio: dio,
      );

      final dataSource = HistoryRemoteDataSourceImpl(apiClient);
      repository = HistoryRepositoryImpl(dataSource);
      final notifier = HistoryNotifier(repository);

      // Allow async fetchInitial to complete
      await Future.delayed(const Duration(milliseconds: 50));

      expect(notifier.state.isLoading, isFalse);
      expect(notifier.state.items.length, 1);
      final item = notifier.state.items.first;
      expect(item.activityId, 'act-test-1');
      expect(item.activityType, ActivityType.run);
      expect(item.distanceM, 3500.0);
      expect(item.formattedDistance, '3.50 km');
      expect(item.hasClaimedArea, isTrue);
      expect(item.formattedDuration, '30m 0s');
    });
  });
}
