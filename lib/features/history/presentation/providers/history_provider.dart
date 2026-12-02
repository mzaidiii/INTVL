import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../providers/app_providers.dart';
import '../../data/datasources/history_remote_datasource.dart';
import '../../data/repositories/history_repository_impl.dart';
import '../../domain/entities/activity_history_item.dart';
import '../../domain/repositories/history_repository.dart';

final historyRemoteDataSourceProvider = Provider<HistoryRemoteDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return HistoryRemoteDataSourceImpl(apiClient);
});

final historyRepositoryProvider = Provider<HistoryRepository>((ref) {
  final remote = ref.watch(historyRemoteDataSourceProvider);
  return HistoryRepositoryImpl(remote);
});

class HistoryState {
  final bool isLoading;
  final bool isRefreshing;
  final bool isLoadingMore;
  final List<ActivityHistoryItem> items;
  final String? nextCursor;
  final String? errorMessage;

  const HistoryState({
    this.isLoading = false,
    this.isRefreshing = false,
    this.isLoadingMore = false,
    this.items = const [],
    this.nextCursor,
    this.errorMessage,
  });

  bool get hasMore => nextCursor != null && nextCursor!.isNotEmpty;
  bool get isEmpty => !isLoading && items.isEmpty && errorMessage == null;

  HistoryState copyWith({
    bool? isLoading,
    bool? isRefreshing,
    bool? isLoadingMore,
    List<ActivityHistoryItem>? items,
    String? nextCursor,
    bool clearCursor = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return HistoryState(
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      items: items ?? this.items,
      nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class HistoryNotifier extends StateNotifier<HistoryState> {
  final HistoryRepository _repository;

  HistoryNotifier(this._repository) : super(const HistoryState()) {
    fetchInitial();
  }

  Future<void> fetchInitial() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final response = await _repository.getActivities(limit: 20);
      state = state.copyWith(
        isLoading: false,
        items: response.items,
        nextCursor: response.nextCursor,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('AppException: ', ''),
      );
    }
  }

  Future<void> resetAndFetch() async {
    state = const HistoryState(isLoading: true);
    await fetchInitial();
  }

  Future<void> refresh() async {
    state = state.copyWith(isRefreshing: true, clearError: true);
    try {
      final response = await _repository.getActivities(limit: 20);
      state = state.copyWith(
        isRefreshing: false,
        items: response.items,
        nextCursor: response.nextCursor,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        isRefreshing: false,
        errorMessage: e.toString().replaceFirst('AppException: ', ''),
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;

    state = state.copyWith(isLoadingMore: true);
    try {
      final response = await _repository.getActivities(
        limit: 20,
        cursor: state.nextCursor,
      );

      final combined = List<ActivityHistoryItem>.from(state.items)
        ..addAll(response.items);

      state = state.copyWith(
        isLoadingMore: false,
        items: combined,
        nextCursor: response.nextCursor,
        clearCursor: response.nextCursor == null,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false);
    }
  }
}

final historyProvider =
    StateNotifierProvider<HistoryNotifier, HistoryState>((ref) {
  final repo = ref.watch(historyRepositoryProvider);
  return HistoryNotifier(repo);
});
