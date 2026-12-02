import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../activity/domain/entities/activity.dart';
import '../../domain/entities/activity_history_item.dart';

class HistoryCard extends StatelessWidget {
  final ActivityHistoryItem item;

  const HistoryCard({super.key, required this.item});

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final month = months[local.month - 1];
    final day = local.day;
    final hour = local.hour > 12 ? local.hour - 12 : (local.hour == 0 ? 12 : local.hour);
    final minute = local.minute.toString().padLeft(2, '0');
    final ampm = local.hour >= 12 ? 'PM' : 'AM';

    return '$day $month ${local.year}, $hour:$minute $ampm';
  }

  void _showDetailSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${item.activityType.displayName} Details',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    _buildStatusPill(),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _formatDate(item.startedAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),

                _buildSheetRow('Distance', item.formattedDistance, isDark),
                _buildSheetRow('Duration', item.formattedDuration, isDark),
                _buildSheetRow('Territory Claimed', item.hasClaimedArea ? item.formattedAreaClaimed : 'None (No closed loop)', isDark),
                _buildSheetRow('Ground Covered', item.formattedCoveredArea, isDark),
                _buildSheetRow('Average Speed', item.formattedSpeed, isDark),
                _buildSheetRow('Average Pace', item.formattedPace, isDark),
                _buildSheetRow('Activity ID', item.activityId.length > 12 ? '${item.activityId.substring(0, 8)}...' : item.activityId, isDark),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSheetRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPill() {
    if (item.isAbandoned) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Text(
          'Abandoned',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.error,
          ),
        ),
      );
    } else if (item.hasClaimedArea) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primaryGreen.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_rounded,
              size: 11,
              color: AppColors.primaryGreen,
            ),
            SizedBox(width: 4),
            Text(
              'Captured',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryGreen,
              ),
            ),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF38BDF8).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.route_rounded,
              size: 11,
              color: Color(0xFF38BDF8),
            ),
            SizedBox(width: 4),
            Text(
              'Path Recorded',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Color(0xFF38BDF8),
              ),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isRun = item.activityType == ActivityType.run;

    final typeColor = isRun ? const Color(0xFFF97316) : AppColors.primaryGreen;
    final typeIcon = isRun ? Icons.directions_run_rounded : Icons.directions_walk_rounded;

    return AppCard(
      onTap: () => _showDetailSheet(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Type icon, name, date, and status pill
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  typeIcon,
                  size: 20,
                  color: typeColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.activityType.displayName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatDate(item.startedAt),
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              _buildStatusPill(),
            ],
          ),
          const SizedBox(height: 14),

          // Divider
          Divider(
            color: isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder,
            height: 1,
          ),
          const SizedBox(height: 14),

          // Metrics Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Distance
              _buildMetric(
                label: 'DISTANCE',
                value: item.formattedDistance,
                icon: Icons.straighten_rounded,
                isDark: isDark,
              ),

              // Duration
              _buildMetric(
                label: 'DURATION',
                value: item.formattedDuration,
                icon: Icons.timer_outlined,
                isDark: isDark,
              ),

              // Land Claimed
              _buildMetric(
                label: 'LAND CLAIMED',
                value: item.hasClaimedArea ? item.formattedAreaClaimed : '0 m²',
                icon: Icons.crop_square_rounded,
                valueColor: item.hasClaimedArea ? AppColors.primaryGreen : null,
                isDark: isDark,
              ),

              // Speed / Pace
              _buildMetric(
                label: 'PACE',
                value: item.formattedPace,
                icon: Icons.speed_rounded,
                isDark: isDark,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetric({
    required String label,
    required String value,
    required IconData icon,
    Color? valueColor,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 11,
              color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
            ),
            const SizedBox(width: 3),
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
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: valueColor ?? (isDark ? AppColors.white : AppColors.primaryBlack),
          ),
        ),
      ],
    );
  }
}
