import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/network/api_client.dart';
import '../core/storage/preferences_service.dart';
import '../core/storage/secure_storage_service.dart';
import '../features/health/data/datasources/health_remote_datasource.dart';
import '../features/health/data/repositories/health_repository_impl.dart';
import '../features/health/domain/repositories/health_repository.dart';
import '../features/map/data/datasources/territory_remote_datasource.dart';
import '../features/map/data/repositories/map_repository_impl.dart';
import '../features/map/domain/repositories/map_repository.dart';
import '../features/profile/data/datasources/profile_remote_datasource.dart';
import '../features/profile/data/repositories/profile_repository_impl.dart';
import '../features/profile/domain/repositories/profile_repository.dart';

/// SharedPreferences instance provider (must be overridden in main)
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

/// Preferences service provider
final preferencesServiceProvider = Provider<PreferencesService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return PreferencesService(prefs);
});

/// Secure storage service provider
final secureStorageServiceProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

/// API Client provider with injected dependencies
final apiClientProvider = Provider<ApiClient>((ref) {
  final preferencesService = ref.watch(preferencesServiceProvider);
  final secureStorageService = ref.watch(secureStorageServiceProvider);
  return ApiClient(
    preferencesService: preferencesService,
    secureStorageService: secureStorageService,
  );
});

/// Health Remote DataSource provider
final healthRemoteDataSourceProvider = Provider<HealthRemoteDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return HealthRemoteDataSourceImpl(apiClient);
});

/// Health Repository provider
final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  final dataSource = ref.watch(healthRemoteDataSourceProvider);
  return HealthRepositoryImpl(dataSource);
});

/// Profile Remote DataSource provider
final profileRemoteDataSourceProvider =
    Provider<ProfileRemoteDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ProfileRemoteDataSourceImpl(apiClient);
});

/// Profile Repository provider
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final dataSource = ref.watch(profileRemoteDataSourceProvider);
  return ProfileRepositoryImpl(dataSource);
});

/// Territory Remote DataSource provider
final territoryRemoteDataSourceProvider =
    Provider<TerritoryRemoteDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return TerritoryRemoteDataSourceImpl(apiClient);
});

/// Map Repository provider
final mapRepositoryProvider = Provider<MapRepository>((ref) {
  final dataSource = ref.watch(territoryRemoteDataSourceProvider);
  return MapRepositoryImpl(dataSource);
});
