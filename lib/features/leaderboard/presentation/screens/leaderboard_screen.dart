import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_error_widget.dart';
import '../../../../shared/widgets/app_loading_indicator.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../profile/presentation/widgets/public_profile_bottom_sheet.dart';
import '../../domain/entities/leaderboard_entry.dart';
import '../providers/leaderboard_provider.dart';
import '../providers/season_provider.dart';
import '../widgets/leaderboard_entry_tile.dart';
import '../widgets/personal_standing_card.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final leaderboardState = ref.watch(leaderboardNotifierProvider);
    final selectedMetric = leaderboardState.selectedMetric;
    final seasonInfo = ref.watch(seasonInfoProvider);
    final profile = ref.watch(profileProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Territory Leaderboards'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
            tooltip: 'Refresh',
            onPressed: () {
              ref.read(leaderboardNotifierProvider.notifier).refreshCurrent();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Season / Lifetime Status Banner
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder,
                    width: 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.military_tech_rounded,
                        size: 16,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                seasonInfo.title.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryGreen.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'CONTINUOUS',
                                  style: TextStyle(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryGreen,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 1),
                          Text(
                            seasonInfo.subtitle,
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                      ),
                      tooltip: 'Season Info',
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Row(
                              children: [
                                const Icon(Icons.info_rounded, color: AppColors.primaryGreen),
                                const SizedBox(width: 8),
                                Text(seasonInfo.title),
                              ],
                            ),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  seasonInfo.description,
                                  style: const TextStyle(fontSize: 13),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder,
                                    ),
                                  ),
                                  child: Text(
                                    seasonInfo.backendStatusNote,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontStyle: FontStyle.italic,
                                      color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(ctx).pop(),
                                child: const Text('Got it'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // Metric Tab Selector Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkInputFill : AppColors.lightInputFill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder,
                    width: 0.8,
                  ),
                ),
                child: Row(
                  children: LeaderboardMetric.values.map((metric) {
                    final isSelected = metric == selectedMetric;
                    return Expanded(
                      child: InkWell(
                        onTap: () {
                          ref.read(leaderboardNotifierProvider.notifier).setMetric(metric);
                          ref.read(selectedLeaderboardMetricProvider.notifier).state = metric;
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primaryGreen : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                metric.icon,
                                size: 14,
                                color: isSelected
                                    ? Colors.white
                                    : (isDark
                                        ? AppColors.mutedTextDark
                                        : AppColors.secondaryText),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                metric.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight:
                                      isSelected ? FontWeight.w800 : FontWeight.w600,
                                  color: isSelected
                                      ? Colors.white
                                      : (isDark
                                          ? AppColors.mutedTextDark
                                          : AppColors.secondaryText),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            // Content Area (Personal Card + Rankings List)
            Expanded(
              child: Builder(
                builder: (context) {
                  final data = leaderboardState.currentData;
                  final isLoading = leaderboardState.isCurrentLoading && data == null;
                  final errorMessage = leaderboardState.errorMessage;

                  if (isLoading) {
                    return const Center(
                      child: AppLoadingIndicator(
                        message: 'Loading leaderboard...',
                      ),
                    );
                  }

                  if (errorMessage != null && data == null) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: AppErrorWidget(
                          message: errorMessage,
                          onRetry: () => ref
                              .read(leaderboardNotifierProvider.notifier)
                              .fetchMetric(selectedMetric),
                        ),
                      ),
                    );
                  }

                  if (data == null) {
                    return const Center(
                      child: AppLoadingIndicator(
                        message: 'Loading leaderboard...',
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primaryGreen,
                    onRefresh: () async {
                      await ref
                          .read(leaderboardNotifierProvider.notifier)
                          .refreshCurrent();
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 8.0,
                      ),
                      children: [
                        // Personal Standing Card
                        PersonalStandingCard(
                          personalRank: data.me,
                          metric: selectedMetric,
                          playerName: profile?.displayName ?? 'You',
                        ),
                        const SizedBox(height: 16),

                        // Section Title
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'GLOBAL RANKINGS',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: isDark
                                    ? AppColors.mutedTextDark
                                    : AppColors.secondaryText,
                              ),
                            ),
                            Text(
                              '${data.entries.length} Competitors',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.mutedTextDark
                                    : AppColors.secondaryText,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Competitor List
                        if (data.entries.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 48.0),
                            child: Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.emoji_events_outlined,
                                    size: 48,
                                    color: isDark
                                        ? AppColors.mutedTextDark
                                        : AppColors.secondaryText,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No rankings recorded for this metric yet.',
                                    style: TextStyle(
                                      color: isDark
                                          ? AppColors.mutedTextDark
                                          : AppColors.secondaryText,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          ...data.entries.map((entry) {
                            final isMe = profile != null &&
                                (entry.playerId == profile.playerId ||
                                    entry.playerName.toLowerCase() ==
                                        profile.displayName.toLowerCase());

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: LeaderboardEntryTile(
                                entry: entry,
                                metric: selectedMetric,
                                isCurrentUser: isMe,
                                onTap: entry.playerId.isNotEmpty
                                    ? () => PublicProfileBottomSheet.show(
                                          context,
                                          playerId: entry.playerId,
                                          fallbackName: entry.playerName,
                                        )
                                    : null,
                              ),
                            );
                          }),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
