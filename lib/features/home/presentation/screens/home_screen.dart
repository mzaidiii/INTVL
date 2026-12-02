import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_error_widget.dart';
import '../../../../shared/widgets/app_loading_indicator.dart';
import '../../../activity/domain/entities/activity.dart';
import '../../../activity/presentation/providers/activity_tracking_provider.dart';
import '../../../activity/presentation/providers/activity_tracking_state.dart';
import '../../../activity/presentation/screens/activity_start_modal.dart';
import '../../../dev/presentation/widgets/dev_tools_sheet.dart';
import '../../../health/presentation/providers/health_provider.dart';
import '../../../map/presentation/widgets/territory_map.dart';
import '../../../profile/presentation/providers/player_stats_provider.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../widgets/backend_status_pill.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(activityTrackingProvider.notifier).checkStartupRecovery();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final profileState = ref.watch(profileProvider);
    final trackingState = ref.watch(activityTrackingProvider);
    final statsState = ref.watch(playerStatsProvider);

    // Navigate to result screen when background or recovery claim evaluation completes
    ref.listen<ActivityTrackingState>(activityTrackingProvider, (prev, next) {
      if (next.status == ActivityStatus.completed && next.lastResult != null) {
        context.push(AppRoutes.activityResult);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.directions_run_rounded,
                color: AppColors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            RichText(
              text: TextSpan(
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
                children: [
                  TextSpan(
                    text: 'INTVL',
                    style: TextStyle(
                      color: isDark ? AppColors.white : AppColors.primaryBlack,
                    ),
                  ),
                  const TextSpan(
                    text: '.',
                    style: TextStyle(color: AppColors.primaryGreen),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (kDebugMode)
            IconButton(
              icon: const Icon(Icons.science_outlined, size: 20),
              tooltip: 'Dev Simulation Tools',
              onPressed: () => DevToolsSheet.show(context),
            ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
            tooltip: 'Refresh data',
            onPressed: () {
              ref.read(profileProvider.notifier).fetchProfile();
              ref.read(healthProvider.notifier).checkHealth();
            },
          ),
          const Padding(
            padding: EdgeInsets.only(right: 16.0),
            child: BackendStatusPill(),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: profileState.when(
          data: (player) {
            final displayName = player.displayName.isNotEmpty
                ? player.displayName
                : 'Explorer';

            final initials = displayName.substring(0, 1).toUpperCase();

            return Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 6.0, 16.0, 10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Compact Unified Player & Territory Header Card
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurface : AppColors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkCardBorder
                            : AppColors.lightCardBorder,
                        width: 0.9,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isDark
                                ? AppColors.darkGreenSurface
                                : AppColors.lightGreenSurface,
                            border: Border.all(
                              color: AppColors.primaryGreen,
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              initials,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                displayName,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (statsState.hasValue &&
                                  statsState.value != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    '${statsState.value!.formattedOwnedArea} Owned • ${statsState.value!.territoryCount} Zones • ${statsState.value!.formattedCoveredArea} Explored',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? AppColors.secondaryGreen
                                          : AppColors.primaryGreen,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                )
                              else
                                Text(
                                  'Ready to claim territory',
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
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: (isDark
                                    ? const Color(0xFF1E293B)
                                    : const Color(0xFFF1F5F9))
                                .withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.darkCardBorder
                                  : AppColors.lightCardBorder,
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.radar_rounded,
                                size: 12,
                                color: isDark
                                    ? AppColors.secondaryGreen
                                    : AppColors.primaryGreen,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'TERRITORY VIEWPORT',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                  color: isDark
                                      ? AppColors.mutedTextDark
                                      : AppColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Processing Banner if claim is currently being calculated
                  if (trackingState.status == ActivityStatus.processing) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E293B)
                            : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF3B82F6),
                          width: 1.2,
                        ),
                      ),
                      child: const Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Color(0xFF3B82F6),
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Evaluating Territory Claim...',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  'Verifying closed loop geometry on the server.',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppColors.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),

                  // Interactive Map Section (Occupies most screen space)
                  const Expanded(
                    child: TerritoryMap(),
                  ),
                  const SizedBox(height: 12),

                  // Bottom Action: Start Run / Walk or Resume Active/Paused/Stale
                  if (trackingState.isTracking)
                    AppButton(
                      label: trackingState.isStale
                          ? 'Session Timed Out • Review ${trackingState.activity?.activityType.displayName ?? "Activity"}'
                          : trackingState.isPaused
                              ? 'Paused ${trackingState.activity?.activityType.displayName ?? "Run"} (${trackingState.formattedDistance}) • Tap to Open'
                              : 'Resume ${trackingState.activity?.activityType.displayName ?? "Run"} (${trackingState.formattedDuration} • ${trackingState.formattedDistance})',
                      icon: trackingState.isStale
                          ? Icons.warning_amber_rounded
                          : trackingState.isPaused
                              ? Icons.pause_circle_outline_rounded
                              : Icons.play_arrow_rounded,
                      variant: AppButtonVariant.primary,
                      onPressed: () {
                        context.push(AppRoutes.activeActivity);
                      },
                    )
                  else
                    AppButton(
                      label: 'Start Run / Walk',
                      icon: Icons.play_arrow_rounded,
                      variant: AppButtonVariant.primary,
                      onPressed: () {
                        ActivityStartModal.show(
                          context,
                          onActivityStarted: () {
                            context.push(AppRoutes.activeActivity);
                          },
                        );
                      },
                    ),
                  const SizedBox(height: 4),
                ],
              ),
            );
          },
          loading: () => const Center(
            child: AppLoadingIndicator(
              message: 'Loading player profile...',
            ),
          ),
          error: (error, _) => Center(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: AppErrorWidget(
                title: 'Unable to load profile',
                message: error.toString().replaceFirst('AppException: ', ''),
                onRetry: () {
                  ref.read(profileProvider.notifier).fetchProfile();
                  ref.read(healthProvider.notifier).checkHealth();
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
