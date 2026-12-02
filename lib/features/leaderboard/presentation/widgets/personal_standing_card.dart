import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../domain/entities/leaderboard_entry.dart';

class PersonalStandingCard extends StatelessWidget {
  final LeaderboardPersonalRank? personalRank;
  final LeaderboardMetric metric;
  final String playerName;

  const PersonalStandingCard({
    super.key,
    required this.personalRank,
    required this.metric,
    required this.playerName,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final rank = personalRank?.rank;
    final value = personalRank?.value;

    return AppCard(
      child: Row(
        children: [
          // Standing Trophy Avatar
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryGreen.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryGreen, width: 1.5),
            ),
            child: const Icon(
              Icons.military_tech_rounded,
              color: AppColors.primaryGreen,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),

          // Standing info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'YOUR STANDING',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  playerName.isNotEmpty ? playerName : 'Player',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Rank & Value Column
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                rank != null ? '#$rank' : 'Unranked',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: AppColors.primaryGreen,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value != null ? metric.formatValue(value) : '0',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
