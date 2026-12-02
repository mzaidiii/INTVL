import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../providers/location_provider.dart';

/// Non-blocking floating banner displayed when location services or foreground
/// permissions need user attention. Allows manual map exploration even when dismissed.
class LocationPermissionView extends ConsumerStatefulWidget {
  const LocationPermissionView({super.key});

  @override
  ConsumerState<LocationPermissionView> createState() =>
      _LocationPermissionViewState();
}

class _LocationPermissionViewState extends ConsumerState<LocationPermissionView> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();

    final locationState = ref.watch(locationProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final permissionState = locationState.permissionState;
    if (permissionState == LocationPermissionState.available ||
        permissionState == LocationPermissionState.initial ||
        permissionState == LocationPermissionState.checking) {
      return const SizedBox.shrink();
    }

    String message;
    String actionLabel;
    VoidCallback onAction;

    if (permissionState == LocationPermissionState.serviceDisabled) {
      message = 'GPS location services are turned off on your device.';
      actionLabel = 'Turn On GPS';
      onAction = () => ref.read(locationProvider.notifier).openLocationSettings();
    } else if (permissionState == LocationPermissionState.permanentlyDenied) {
      message =
          'Location access is permanently disabled. Enable foreground location in App Settings.';
      actionLabel = 'Open Settings';
      onAction = () => ref.read(locationProvider.notifier).openAppSettings();
    } else {
      message =
          'Foreground location permission is required to center on your position.';
      actionLabel = 'Grant Access';
      onAction = () => ref.read(locationProvider.notifier).requestPermission();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: (isDark ? AppColors.darkSurface : AppColors.white)
            .withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFF59E0B).withValues(alpha: 0.8), // Warning amber
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.1),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.location_off_rounded,
            color: Color(0xFFF59E0B),
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Location Inactive',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.white : AppColors.primaryBlack,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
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
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              backgroundColor:
                  const Color(0xFFF59E0B).withValues(alpha: 0.15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              actionLabel,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFFD97706),
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 16),
            onPressed: () => setState(() => _dismissed = true),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            visualDensity: VisualDensity.compact,
            tooltip: 'Dismiss banner',
          ),
        ],
      ),
    );
  }
}
