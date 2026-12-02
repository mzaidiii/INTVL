import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../data/models/player_stats_model.dart';
import '../../domain/entities/activity_progress_summary.dart';

class PerformanceStatsGrid extends StatelessWidget {
  final PlayerStatsModel? stats;
  final ActivityProgressSummary progressSummary;
  final bool isLoading;

  const PerformanceStatsGrid({
    super.key,
    required this.stats,
    required this.progressSummary,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final ownedAreaText = stats != null ? stats!.formattedOwnedArea : '0 m²';
    final coveredAreaText = stats != null ? stats!.formattedCoveredArea : '0 m²';
    final distanceText = stats != null ? stats!.formattedDistance : '0 m';
    final territoryCount = stats?.territoryCount ?? 0;

    final successRate = progressSummary.completedCount > 0
        ? '${progressSummary.captureSuccessRate.toStringAsFixed(0)}%'
        : '0%';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'LIFETIME PERFORMANCE',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
              ),
            ),
            if (territoryCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primaryGreen.withValues(alpha: 0.3),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.shield_rounded,
                      size: 11,
                      color: AppColors.primaryGreen,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$territoryCount ${territoryCount == 1 ? 'Zone' : 'Zones'} Controlled',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // 2x2 Grid of Performance Cards
        Row(
          children: [
            Expanded(
              child: _buildStatTile(
                context: context,
                isDark: isDark,
                icon: Icons.shield_rounded,
                iconColor: AppColors.primaryGreen,
                title: 'TERRITORY OWNED',
                value: ownedAreaText,
                subtitle: '$territoryCount active ${territoryCount == 1 ? 'polygon' : 'polygons'}',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildStatTile(
                context: context,
                isDark: isDark,
                icon: Icons.radar_rounded,
                iconColor: const Color(0xFF38BDF8), // Sky blue
                title: 'GROUND SWEPT',
                value: coveredAreaText,
                subtitle: 'Unique terrain surveyed',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildStatTile(
                context: context,
                isDark: isDark,
                icon: Icons.straighten_rounded,
                iconColor: const Color(0xFFF59E0B), // Amber
                title: 'TOTAL DISTANCE',
                value: distanceText,
                subtitle: '${progressSummary.completedCount} activities finished',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildStatTile(
                context: context,
                isDark: isDark,
                icon: Icons.emoji_events_rounded,
                iconColor: const Color(0xFFA855F7), // Purple
                title: 'CONQUEST RATE',
                value: successRate,
                subtitle: '${progressSummary.captureCount} loops validated',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatTile({
    required BuildContext context,
    required bool isDark,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required String subtitle,
  }) {
    final theme = Theme.of(context);

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
