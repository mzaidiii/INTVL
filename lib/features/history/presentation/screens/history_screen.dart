import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_error_widget.dart';
import '../../../../shared/widgets/app_loading_indicator.dart';
import '../providers/history_provider.dart';
import '../widgets/history_card.dart';

enum HistoryFilter {
  all('All'),
  captured('Captured'),
  paths('Paths'),
  abandoned('Abandoned');

  final String label;
  const HistoryFilter(this.label);
}

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final ScrollController _scrollController = ScrollController();
  HistoryFilter _selectedFilter = HistoryFilter.all;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(historyProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final historyState = ref.watch(historyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
            tooltip: 'Refresh',
            onPressed: () {
              ref.read(historyProvider.notifier).refresh();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Builder(
          builder: (context) {
            if (historyState.isLoading && historyState.items.isEmpty) {
              return const Center(
                child: AppLoadingIndicator(
                  message: 'Loading activities...',
                ),
              );
            }

            if (historyState.errorMessage != null && historyState.items.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: AppErrorWidget(
                    message: historyState.errorMessage!,
                    onRetry: () => ref.read(historyProvider.notifier).fetchInitial(),
                  ),
                ),
              );
            }

            if (historyState.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.directions_run_rounded,
                          size: 36,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'No Activities Yet',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Complete a walk or run and close a loop to capture territories and record your activity history.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 24),
                      AppButton(
                        label: 'Start an Activity',
                        icon: Icons.play_arrow_rounded,
                        variant: AppButtonVariant.primary,
                        onPressed: () => context.go(AppRoutes.home),
                      ),
                    ],
                  ),
                ),
              );
            }

            // Calculate aggregate metrics across all loaded items
            final totalDistanceM = historyState.items
                .where((i) => i.isFinished)
                .fold<double>(0, (sum, i) => sum + i.distanceM);
            final totalAreaClaimedM2 = historyState.items
                .where((i) => i.isFinished)
                .fold<double>(0, (sum, i) => sum + i.areaClaimedM2);

            final formattedTotalDist = totalDistanceM >= 1000
                ? '${(totalDistanceM / 1000).toStringAsFixed(2)} km total'
                : '${totalDistanceM.toStringAsFixed(0)} m total';
            final formattedTotalArea = totalAreaClaimedM2 >= 10000
                ? '${(totalAreaClaimedM2 / 10000).toStringAsFixed(2)} ha total'
                : '${totalAreaClaimedM2.toStringAsFixed(0)} m² total';

            // Filter items according to user selection
            final filteredItems = historyState.items.where((item) {
              switch (_selectedFilter) {
                case HistoryFilter.all:
                  return true;
                case HistoryFilter.captured:
                  return item.isValidatedCapture;
                case HistoryFilter.paths:
                  return item.isPathRecorded;
                case HistoryFilter.abandoned:
                  return item.isAbandoned;
              }
            }).toList();

            return RefreshIndicator(
              color: AppColors.primaryGreen,
              onRefresh: () => ref.read(historyProvider.notifier).refresh(),
              child: ListView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                children: [
                  // Aggregate Performance Header Card
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'HISTORY OVERVIEW',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildStatCol('ACTIVITIES', '${historyState.items.length}', isDark),
                            _buildStatCol('TOTAL DISTANCE', formattedTotalDist, isDark),
                            _buildStatCol('LAND CLAIMED', formattedTotalArea, isDark),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: HistoryFilter.values.map((filter) {
                        final isSelected = filter == _selectedFilter;
                        int count = 0;
                        switch (filter) {
                          case HistoryFilter.all:
                            count = historyState.items.length;
                            break;
                          case HistoryFilter.captured:
                            count = historyState.items.where((i) => i.isValidatedCapture).length;
                            break;
                          case HistoryFilter.paths:
                            count = historyState.items.where((i) => i.isPathRecorded).length;
                            break;
                          case HistoryFilter.abandoned:
                            count = historyState.items.where((i) => i.isAbandoned).length;
                            break;
                        }

                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ChoiceChip(
                            label: Text('${filter.label} ($count)'),
                            selected: isSelected,
                            onSelected: (selected) {
                              if (selected) {
                                setState(() {
                                  _selectedFilter = filter;
                                });
                              }
                            },
                            selectedColor: AppColors.primaryGreen,
                            backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                            labelStyle: TextStyle(
                              fontSize: 11.5,
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : (isDark ? AppColors.mutedTextDark : AppColors.secondaryText),
                            ),
                            side: BorderSide(
                              color: isSelected
                                  ? AppColors.primaryGreen
                                  : (isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder),
                              width: 0.8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Activity Items List
                  if (filteredItems.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40.0),
                      child: Center(
                        child: Text(
                          'No ${_selectedFilter.label.toLowerCase()} activities recorded.',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                          ),
                        ),
                      ),
                    )
                  else
                    ...filteredItems.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 10.0),
                        child: HistoryCard(item: item),
                      ),
                    ),

                  if (historyState.isLoadingMore)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildStatCol(String label, String value, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}
