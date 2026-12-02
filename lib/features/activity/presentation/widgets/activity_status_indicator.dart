import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../services/activity_sync_service.dart';
import '../../services/gps_tracking_service.dart';

class ActivityStatusIndicator extends StatelessWidget {
  final GpsAccuracyStatus gpsStatus;
  final SyncStatus syncStatus;

  const ActivityStatusIndicator({
    super.key,
    required this.gpsStatus,
    required this.syncStatus,
  });

  Color _getGpsColor() {
    switch (gpsStatus) {
      case GpsAccuracyStatus.good:
        return AppColors.primaryGreen;
      case GpsAccuracyStatus.fair:
        return const Color(0xFFF59E0B); // Amber
      case GpsAccuracyStatus.poor:
      case GpsAccuracyStatus.searching:
        return const Color(0xFFEF4444); // Red
    }
  }

  Color _getSyncColor() {
    switch (syncStatus) {
      case SyncStatus.synced:
        return AppColors.primaryGreen;
      case SyncStatus.syncing:
        return const Color(0xFF3B82F6); // Blue
      case SyncStatus.error:
        return const Color(0xFFF59E0B);
      case SyncStatus.offline:
        return const Color(0xFF6B7280);
      case SyncStatus.idle:
        return AppColors.primaryGreen;
    }
  }

  IconData _getSyncIcon() {
    switch (syncStatus) {
      case SyncStatus.synced:
        return Icons.cloud_done_rounded;
      case SyncStatus.syncing:
        return Icons.cloud_upload_rounded;
      case SyncStatus.error:
        return Icons.cloud_sync_rounded;
      case SyncStatus.offline:
        return Icons.cloud_off_rounded;
      case SyncStatus.idle:
        return Icons.cloud_queue_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // GPS Accuracy Pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: (isDark ? const Color(0xFF1E293B) : Colors.white).withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder,
              width: 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: _getGpsColor(),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                gpsStatus.displayName,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.white : AppColors.primaryBlack,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),

        // Cloud Sync Status Pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: (isDark ? const Color(0xFF1E293B) : Colors.white).withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder,
              width: 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _getSyncIcon(),
                size: 11,
                color: _getSyncColor(),
              ),
              const SizedBox(width: 4),
              Text(
                syncStatus.displayName,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.white : AppColors.primaryBlack,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
