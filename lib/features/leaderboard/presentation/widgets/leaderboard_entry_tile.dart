import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../domain/entities/leaderboard_entry.dart';

class LeaderboardEntryTile extends StatelessWidget {
  final LeaderboardEntry entry;
  final LeaderboardMetric metric;
  final bool isCurrentUser;
  final VoidCallback? onTap;

  const LeaderboardEntryTile({
    super.key,
    required this.entry,
    required this.metric,
    this.isCurrentUser = false,
    this.onTap,
  });

  Color _rankBadgeColor() {
    switch (entry.rank) {
      case 1:
        return const Color(0xFFEAB308); // Gold
      case 2:
        return const Color(0xFF94A3B8); // Silver
      case 3:
        return const Color(0xFFD97706); // Bronze
      default:
        return Colors.transparent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isTop3 = entry.isTopThree;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? (isDark ? AppColors.darkGreenSurface : AppColors.lightGreenSurface)
                .withValues(alpha: 0.45)
            : (isDark ? AppColors.darkSurface : AppColors.white),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCurrentUser
              ? AppColors.primaryGreen
              : (isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder),
          width: isCurrentUser ? 1.5 : 0.8,
        ),
      ),
      child: Row(
        children: [
          // Rank Badge
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: isTop3
                  ? _rankBadgeColor().withValues(alpha: 0.18)
                  : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
              shape: BoxShape.circle,
              border: isTop3
                  ? Border.all(color: _rankBadgeColor(), width: 1.5)
                  : null,
            ),
            child: Center(
              child: isTop3
                  ? Icon(
                      Icons.emoji_events_rounded,
                      size: 18,
                      color: _rankBadgeColor(),
                    )
                  : Text(
                      '${entry.rank}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),

          // Player Name & You Badge
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    entry.playerName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: isCurrentUser ? FontWeight.w900 : FontWeight.w700,
                      color: isCurrentUser
                          ? (isDark ? AppColors.secondaryGreen : AppColors.primaryGreen)
                          : null,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isCurrentUser) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'YOU',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Score / Metric Value
          Text(
            metric.formatValue(entry.value),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: isTop3
                  ? (isDark ? AppColors.secondaryGreen : AppColors.primaryGreen)
                  : null,
            ),
          ),
        ],
      ),
        ),
      ),
    );
  }
}
