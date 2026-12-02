import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../history/presentation/providers/history_provider.dart';
import '../../../map/presentation/providers/map_provider.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../domain/entities/activity.dart';
import '../providers/activity_tracking_provider.dart';

class ActivityResultScreen extends ConsumerWidget {
  const ActivityResultScreen({super.key});

  String _formatArea(double areaM2) {
    if (areaM2 >= 10000) {
      return '${(areaM2 / 10000).toStringAsFixed(2)} ha';
    }
    return '${areaM2.toStringAsFixed(0)} m²';
  }

  String _formatDistance(double distanceM) {
    if (distanceM >= 1000) {
      return '${(distanceM / 1000).toStringAsFixed(2)} km';
    }
    return '${distanceM.toStringAsFixed(0)} m';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final state = ref.watch(activityTrackingProvider);
    final result = state.lastResult;
    final activityType = state.activity?.activityType ?? ActivityType.walk;

    final isValidated = result?.isValidated ?? false;
    final isRejected = result?.isRejected ?? false;

    // Result Header color & icon
    final Color headerColor = isValidated
        ? AppColors.primaryGreen
        : (isRejected ? const Color(0xFFF59E0B) : const Color(0xFFEF4444));

    final IconData headerIcon = isValidated
        ? Icons.emoji_events_rounded
        : (isRejected ? Icons.loop_rounded : Icons.flag_rounded);

    final String title = isValidated
        ? 'Territory Captured!'
        : (isRejected ? 'Territory Capture Rejected' : 'Claim Flagged for Review');

    final String message = isValidated
        ? 'Your closed loop was successfully verified on the server and added to your land holdings!'
        : (isRejected
            ? (result?.humanReadableRejectReason ??
                'No valid closed loop was detected. Your distance was still credited to your player stats.')
            : 'Activity was flagged for device integrity or anti-cheat check and is pending moderation.');

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),

              // Hero Outcome Badge & Icon
              Center(
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: headerColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: headerColor, width: 2),
                  ),
                  child: Icon(
                    headerIcon,
                    size: 38,
                    color: headerColor,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title
              Text(
                title,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: headerColor,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              // Friendly explanation
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  message,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),

              // Primary Stat Highlight (Area Claimed)
              if (isValidated)
                AppCard(
                  child: Column(
                    children: [
                      Text(
                        'NEW LAND CONQUERED',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatArea(result?.areaClaimedM2 ?? 0),
                        style: theme.textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ],
                  ),
                ),
              if (isValidated) const SizedBox(height: 12),

              // Land Captured From Rivals Card (if any)
              if (isValidated &&
                  result != null &&
                  result.territoriesAffected.isNotEmpty) ...[
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.shield_outlined,
                            size: 16,
                            color: Color(0xFF3B82F6),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'LAND CAPTURED FROM RIVALS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: isDark
                                  ? AppColors.mutedTextDark
                                  : AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...result.territoriesAffected.map(
                        (a) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2.0),
                          child: Text(
                            'Conquered ${_formatArea(a.areaLostM2)} from rival player',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Backend Warnings Card (dwell_collapsed, gap_break)
              if (result != null && result.warnings.isNotEmpty) ...[
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            size: 16,
                            color: Color(0xFFF59E0B),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'ROUTE NOTICES',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: isDark
                                  ? AppColors.mutedTextDark
                                  : AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...result.humanReadableWarnings.map(
                        (msg) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• ', style: TextStyle(fontSize: 13)),
                              Expanded(
                                child: Text(
                                  msg,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Rejection Reason Detail Card (if rejected)
              if (isRejected && result != null) ...[
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: Color(0xFFF59E0B),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'REJECTION REASON',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: isDark
                                  ? AppColors.mutedTextDark
                                  : AppColors.secondaryText,
                            ),
                          ),
                          const Spacer(),
                          if (result.rejectReason != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B)
                                    .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                result.rejectReason!,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'monospace',
                                  color: Color(0xFFF59E0B),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        result.humanReadableRejectReason,
                        style: const TextStyle(fontSize: 13, height: 1.4),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'No territory was granted or modified on the map. Your exercise stats were still preserved.',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark
                              ? AppColors.mutedTextDark
                              : AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Key Metrics Grid
              Row(
                children: [
                  Expanded(
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.straighten_rounded,
                                size: 16,
                                color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'DISTANCE',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                  color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _formatDistance(result?.distanceM ?? state.distanceM),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.timer_outlined,
                                size: 16,
                                color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'DURATION',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                  color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            state.formattedDuration,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.layers_outlined,
                                size: 16,
                                color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'GROUND COVERED',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                  color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _formatArea(result?.coveredAreaM2 ?? 0),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                activityType == ActivityType.walk
                                    ? Icons.directions_walk_rounded
                                    : Icons.directions_run_rounded,
                                size: 16,
                                color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'TYPE',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                  color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            activityType.displayName,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Action Buttons: View on Map if claimed or Return to Map
              if (isValidated && result?.capturedBounds != null) ...[
                AppButton(
                  label: 'View Captured Land on Map',
                  icon: Icons.travel_explore_rounded,
                  variant: AppButtonVariant.primary,
                  onPressed: () {
                    final bounds = result!.capturedBounds!;
                    ref.read(mapProvider.notifier).requestCameraFocus(bounds);
                    ref.read(activityTrackingProvider.notifier).resetToIdle();
                    ref.read(profileProvider.notifier).fetchProfile();
                    ref.read(historyProvider.notifier).refresh();
                    context.go(AppRoutes.home);
                  },
                ),
                const SizedBox(height: 10),
                AppButton(
                  label: 'Done',
                  variant: AppButtonVariant.secondary,
                  onPressed: () {
                    ref.read(activityTrackingProvider.notifier).resetToIdle();
                    ref.read(profileProvider.notifier).fetchProfile();
                    ref.read(historyProvider.notifier).refresh();
                    context.go(AppRoutes.home);
                  },
                ),
              ] else
                AppButton(
                  label: 'Back to Territory Map',
                  icon: Icons.map_rounded,
                  variant: AppButtonVariant.primary,
                  onPressed: () {
                    ref.read(activityTrackingProvider.notifier).resetToIdle();
                    ref.read(profileProvider.notifier).fetchProfile();
                    ref.read(historyProvider.notifier).refresh();
                    final bounds = ref.read(mapProvider).currentBounds;
                    if (bounds != null) {
                      ref.read(mapProvider.notifier).fetchViewportTerritories(
                            bounds,
                            14.0,
                            force: true,
                          );
                    }
                    context.go(AppRoutes.home);
                  },
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
