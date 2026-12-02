import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' hide Size;
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/config/mapbox_config.dart';
import '../../../../core/utils/logger.dart';
import '../../../map/presentation/providers/location_provider.dart';
import '../../../map/presentation/providers/map_provider.dart';
import '../../../map/presentation/providers/map_theme_provider.dart';
import '../../../map/presentation/widgets/territory_layer_manager.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../domain/entities/activity.dart';
import '../providers/activity_tracking_provider.dart';
import '../providers/activity_tracking_state.dart';
import '../widgets/activity_controls.dart';
import '../widgets/activity_route_overlay.dart';
import '../widgets/activity_stats_card.dart';
import '../widgets/activity_status_indicator.dart';

class ActiveActivityScreen extends ConsumerStatefulWidget {
  const ActiveActivityScreen({super.key});

  @override
  ConsumerState<ActiveActivityScreen> createState() => _ActiveActivityScreenState();
}

class _ActiveActivityScreenState extends ConsumerState<ActiveActivityScreen> {
  MapboxMap? _mapboxMap;
  bool _initialCentered = false;

  @override
  void dispose() {
    _mapboxMap?.dispose();
    super.dispose();
  }

  Future<void> _onMapCreated(MapboxMap mapboxMap) async {
    _mapboxMap = mapboxMap;

    try {
      await mapboxMap.location.updateSettings(
        LocationComponentSettings(
          enabled: true,
          pulsingEnabled: true,
          showAccuracyRing: true,
        ),
      );
      await mapboxMap.scaleBar.updateSettings(
        ScaleBarSettings(enabled: false),
      );
      await mapboxMap.compass.updateSettings(
        CompassSettings(enabled: false),
      );
    } catch (e) {
      appLogger.w('Failed to configure Mapbox settings on active screen: $e');
    }
  }

  Future<void> _onStyleLoaded(StyleLoadedEventData event) async {
    if (_mapboxMap == null) return;

    // 1. Setup Territory Layers
    await TerritoryLayerManager.setupLayers(_mapboxMap!);
    final player = ref.read(profileProvider).value;
    final territories = ref.read(mapProvider).territories;
    if (territories.isNotEmpty) {
      await TerritoryLayerManager.updateSourceData(
        _mapboxMap!,
        territories,
        currentUserId: player?.playerId,
        currentUserName: player?.displayName,
      );
    }

    // 2. Setup Activity Live Route Layers
    await ActivityRouteLayerManager.setupLayers(_mapboxMap!);
    final currentRoute = ref.read(activityTrackingProvider).routePoints;
    if (currentRoute.isNotEmpty) {
      await ActivityRouteLayerManager.updateRouteData(_mapboxMap!, currentRoute);
    }
  }

  void _recenterOnUser() {
    final location = ref.read(locationProvider).currentPosition;
    if (location != null && _mapboxMap != null) {
      _mapboxMap!.setCamera(
        CameraOptions(
          center: Point(
            coordinates: Position(location.longitude, location.latitude),
          ),
          zoom: 16.5,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final trackingState = ref.watch(activityTrackingProvider);
    final styleUri = ref.watch(mapThemeProvider);
    final locationState = ref.watch(locationProvider);

    // Listen for state transitions (completion, error, abandonment)
    ref.listen<ActivityTrackingState>(activityTrackingProvider, (prev, next) {
      if (next.status == ActivityStatus.completed && next.lastResult != null) {
        context.go(AppRoutes.activityResult);
      } else if (next.status == ActivityStatus.abandoned) {
        context.go(AppRoutes.home);
      } else if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.errorMessage!),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Dismiss',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
      }
    });

    // Listen for live route points updates to push to Mapbox layer
    ref.listen(activityTrackingProvider.select((s) => s.routePoints), (prev, next) {
      if (_mapboxMap != null && next.isNotEmpty) {
        ActivityRouteLayerManager.updateRouteData(_mapboxMap!, next);
      }
    });

    // Auto-center camera on first position fix
    ref.listen(locationProvider.select((s) => s.currentPosition), (prev, next) {
      if (!_initialCentered && next != null && _mapboxMap != null) {
        _initialCentered = true;
        _recenterOnUser();
      }
    });

    final isProcessing = trackingState.status == ActivityStatus.finishing ||
        trackingState.status == ActivityStatus.processing;

    return Scaffold(
      body: Stack(
        children: [
          // 1. Full Screen Interactive Mapbox Map
          Positioned.fill(
            child: MapWidget(
              key: const ValueKey('active_activity_mapbox_map'),
              styleUri: styleUri,
              viewport: CameraViewportState(
                center: Point(
                  coordinates: Position(
                    locationState.currentPosition?.longitude ??
                        MapboxConfig.defaultLongitude,
                    locationState.currentPosition?.latitude ??
                        MapboxConfig.defaultLatitude,
                  ),
                ),
                zoom: 16.0,
              ),
              onMapCreated: _onMapCreated,
              onStyleLoadedListener: _onStyleLoaded,
            ),
          ),

          // 2. Top Header Bar (Safe Area Compliant)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Minimize / Back button
                    InkWell(
                      onTap: () => context.go(AppRoutes.home),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: (isDark ? AppColors.darkSurface : AppColors.white)
                              .withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder,
                            width: 0.8,
                          ),
                        ),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          size: 20,
                          color: isDark ? AppColors.white : AppColors.primaryBlack,
                        ),
                      ),
                    ),

                    // Center live status indicator
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: ActivityStatusIndicator(
                          gpsStatus: trackingState.gpsAccuracy,
                          syncStatus: trackingState.syncStatus,
                        ),
                      ),
                    ),

                    // Recenter button
                    InkWell(
                      onTap: _recenterOnUser,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: (isDark ? AppColors.darkSurface : AppColors.white)
                              .withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder,
                            width: 0.8,
                          ),
                        ),
                        child: const Icon(
                          Icons.my_location_rounded,
                          size: 20,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 3. Bottom HUD Overlay: Banners, Stats Card & Controls
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Dwell / Inactivity Countdown Warning Banner
                    if (trackingState.autoEndInS != null &&
                        !trackingState.isPaused &&
                        !trackingState.isStale) ...[
                      _buildBanner(
                        isDark: isDark,
                        color: const Color(0xFFF59E0B),
                        icon: Icons.timer_outlined,
                        title: 'Still there?',
                        subtitle:
                            'Session will end in ${trackingState.formattedAutoEndCountdown} due to inactivity.',
                      ),
                      const SizedBox(height: 10),
                    ],

                    // Paused Session Banner
                    if (trackingState.isPaused) ...[
                      _buildBanner(
                        isDark: isDark,
                        color: const Color(0xFF3B82F6),
                        icon: Icons.pause_circle_outline_rounded,
                        title: 'Activity Paused',
                        subtitle:
                            'GPS recording is on hold. Max pause duration is 30 minutes.',
                      ),
                      const SizedBox(height: 10),
                    ],

                    // Live Loop Closure Indicator Pill
                    if (trackingState.distanceToStartM != null &&
                        !trackingState.isStale) ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: (isDark
                                    ? AppColors.darkSurface
                                    : AppColors.white)
                                .withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: trackingState.canCloseLoop
                                  ? AppColors.primaryGreen
                                  : (isDark
                                      ? AppColors.darkCardBorder
                                      : AppColors.lightCardBorder),
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                trackingState.canCloseLoop
                                    ? Icons.check_circle_rounded
                                    : Icons.trip_origin_rounded,
                                size: 14,
                                color: trackingState.canCloseLoop
                                    ? AppColors.primaryGreen
                                    : const Color(0xFFF59E0B),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                trackingState.canCloseLoop
                                    ? 'In 25m Close Zone (${trackingState.distanceToStartM!.toStringAsFixed(0)}m)'
                                    : '${trackingState.distanceToStartM!.toStringAsFixed(0)}m to Start (need ≤25m)',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: trackingState.canCloseLoop
                                      ? AppColors.primaryGreen
                                      : (isDark
                                          ? AppColors.white
                                          : AppColors.primaryBlack),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],

                    // Stats Card
                    ActivityStatsCard(state: trackingState),
                    const SizedBox(height: 12),

                    // Pause / Resume / Finish / Abandon Action Buttons
                    ActivityControls(
                      isLoading: isProcessing,
                      isPaused: trackingState.isPaused,
                      activityTypeLabel:
                          trackingState.activity?.activityType.displayName ??
                              'Run',
                      onPause: () {
                        ref
                            .read(activityTrackingProvider.notifier)
                            .pauseActivity();
                      },
                      onResume: () {
                        ref
                            .read(activityTrackingProvider.notifier)
                            .resumeActivity();
                      },
                      onFinish: () {
                        ref
                            .read(activityTrackingProvider.notifier)
                            .finishActivity();
                      },
                      onAbandon: () {
                        ref
                            .read(activityTrackingProvider.notifier)
                            .abandonActivity();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 4. Stale Session Timeout Overlay (Finish & Claim or Discard)
          if (trackingState.isStale && !isProcessing)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.65),
                child: SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSurface
                              : AppColors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B)
                                    .withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.hourglass_disabled_rounded,
                                color: Color(0xFFF59E0B),
                                size: 32,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Session Ended Due to Inactivity',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              trackingState.endReason == 'pause_timeout'
                                  ? 'Your session was paused for over 30 minutes and timed out.'
                                  : 'No movement was detected for over 20 minutes. You can still finish to claim any completed loops or discard this session.',
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark
                                    ? AppColors.mutedTextDark
                                    : AppColors.secondaryText,
                                height: 1.4,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () {
                                      ref
                                          .read(
                                              activityTrackingProvider.notifier)
                                          .abandonActivity();
                                    },
                                    child: const Text('Discard'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primaryGreen,
                                      foregroundColor: AppColors.white,
                                    ),
                                    onPressed: () {
                                      ref
                                          .read(
                                              activityTrackingProvider.notifier)
                                          .finishActivity();
                                    },
                                    child: const Text('Finish & Claim'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // 5. Full-screen Loading / Processing Overlay
          if (isProcessing)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.65),
                child: Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 32),
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurface : AppColors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 44,
                          height: 44,
                          child: CircularProgressIndicator(
                            color: AppColors.primaryGreen,
                            strokeWidth: 3.5,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          trackingState.status == ActivityStatus.processing
                              ? 'Evaluating Territory Claim...'
                              : 'Concluding Activity...',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Validating closed loop geometry and calculating captured land on the server.',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
                            height: 1.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBanner({
    required bool isDark,
    required Color color,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: (isDark ? AppColors.darkSurface : AppColors.white)
            .withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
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
        ],
      ),
    );
  }
}
