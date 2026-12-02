import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_error_widget.dart';
import '../../../../shared/widgets/app_loading_indicator.dart';
import '../../../history/presentation/providers/history_provider.dart';
import '../providers/activity_progress_provider.dart';
import '../providers/player_stats_provider.dart';
import '../providers/profile_provider.dart';
import '../widgets/edit_profile_dialog.dart';
import '../widgets/performance_stats_grid.dart';
import '../widgets/progress_visualization_card.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  String _formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final profileState = ref.watch(profileProvider);
    final statsState = ref.watch(playerStatsProvider);
    final progressSummary = ref.watch(activityProgressProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Athlete Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primaryGreen,
        onRefresh: () async {
          await Future.wait([
            ref.read(profileProvider.notifier).fetchProfile(),
            ref.read(playerStatsProvider.notifier).fetchStats(),
            ref.read(historyProvider.notifier).refresh(),
          ]);
        },
        child: profileState.when(
          data: (player) {
            final hasAvatar =
                player.avatarUrl != null && player.avatarUrl!.isNotEmpty;
            final initials = player.displayName.isNotEmpty
                ? player.displayName.substring(0, 1).toUpperCase()
                : 'P';
            final stats = statsState.valueOrNull;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Identity & Avatar Section
                  Center(
                    child: Stack(
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isDark
                                ? AppColors.darkGreenSurface
                                : AppColors.lightGreenSurface,
                            border: Border.all(
                              color: AppColors.primaryGreen,
                              width: 2.5,
                            ),
                          ),
                          child: ClipOval(
                            child: hasAvatar
                                ? Image.network(
                                    player.avatarUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Center(
                                      child: Text(
                                        initials,
                                        style: const TextStyle(
                                          fontSize: 34,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primaryGreen,
                                        ),
                                      ),
                                    ),
                                  )
                                : Center(
                                    child: Text(
                                      initials,
                                      style: const TextStyle(
                                        fontSize: 34,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primaryGreen,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Display Name
                  Center(
                    child: Text(
                      player.displayName,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Player ID Chip (Copyable)
                  Center(
                    child: GestureDetector(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: player.playerId));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Player ID copied to clipboard!'),
                            duration: Duration(seconds: 2),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1E293B)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkCardBorder
                                : AppColors.lightCardBorder,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.copy_rounded,
                              size: 12,
                              color: isDark
                                  ? AppColors.mutedTextDark
                                  : AppColors.secondaryText,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              player.playerId.length > 18
                                  ? '${player.playerId.substring(0, 8)}...${player.playerId.substring(player.playerId.length - 6)}'
                                  : player.playerId,
                              style: TextStyle(
                                fontSize: 11,
                                fontFamily: 'monospace',
                                color: isDark
                                    ? AppColors.mutedTextDark
                                    : AppColors.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Edit Profile Button
                  AppButton(
                    label: 'Edit Profile',
                    icon: Icons.edit_outlined,
                    onPressed: () {
                      EditProfileDialog.show(
                        context,
                        currentDisplayName: player.displayName,
                        currentAvatarUrl: player.avatarUrl,
                      );
                    },
                    variant: AppButtonVariant.primary,
                  ),
                  const SizedBox(height: 24),

                  // 2. Lifetime Performance Stats Grid
                  PerformanceStatsGrid(
                    stats: stats,
                    progressSummary: progressSummary,
                    isLoading: statsState.isLoading,
                  ),
                  const SizedBox(height: 20),

                  // 3. Progress Visualization & Trends
                  ProgressVisualizationCard(
                    progressSummary: progressSummary,
                  ),
                  const SizedBox(height: 20),

                  // 4. Activity Progress Breakdown Card
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ACTIVITY HISTORY OVERVIEW',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: isDark
                                ? AppColors.mutedTextDark
                                : AppColors.secondaryText,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildSummaryCol(
                              label: 'COMPLETED',
                              value: '${progressSummary.completedCount}',
                              color: AppColors.primaryGreen,
                              isDark: isDark,
                            ),
                            _buildSummaryCol(
                              label: 'CAPTURED',
                              value: '${progressSummary.captureCount}',
                              color: const Color(0xFF38BDF8),
                              isDark: isDark,
                            ),
                            _buildSummaryCol(
                              label: 'PATH ONLY',
                              value: '${progressSummary.pathOnlyCount}',
                              color: const Color(0xFFF59E0B),
                              isDark: isDark,
                            ),
                            _buildSummaryCol(
                              label: 'ABANDONED',
                              value: '${progressSummary.abandonedCount}',
                              color: isDark
                                  ? AppColors.mutedTextDark
                                  : AppColors.secondaryText,
                              isDark: isDark,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 5. Account Details Card
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Account Information',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildInfoRow(
                          context,
                          'Member Since',
                          _formatDate(player.createdAt),
                          Icons.calendar_today_outlined,
                        ),
                        const Divider(height: 20),
                        _buildInfoRow(
                          context,
                          'Status',
                          'Active Athlete',
                          Icons.verified_user_outlined,
                          valueColor: AppColors.primaryGreen,
                        ),
                        const Divider(height: 20),
                        _buildInfoRow(
                          context,
                          'Auth Mode',
                          'Development Header',
                          Icons.developer_mode_outlined,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 6. App Settings Entry Tile
                  AppCard(
                    onTap: () => context.push(AppRoutes.settings),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1E293B)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.tune_rounded,
                            size: 18,
                            color: isDark
                                ? AppColors.secondaryGreen
                                : AppColors.primaryGreen,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'App Settings',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Theme, connection details & dev player',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.secondaryText,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
          loading: () => const Center(
            child: AppLoadingIndicator(message: 'Loading athlete profile...'),
          ),
          error: (error, _) => Center(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: AppErrorWidget(
                title: 'Failed to load profile',
                message: error.toString().replaceFirst('AppException: ', ''),
                onRetry: () =>
                    ref.read(profileProvider.notifier).fetchProfile(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCol({
    required String label,
    required String value,
    required Color color,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    String label,
    String value,
    IconData icon, {
    Color? valueColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: valueColor ??
                (isDark ? AppColors.white : AppColors.primaryBlack),
          ),
        ),
      ],
    );
  }
}
