import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../map/presentation/providers/location_provider.dart';
import '../../domain/entities/activity.dart';
import '../providers/activity_tracking_provider.dart';

class ActivityStartModal extends ConsumerStatefulWidget {
  final VoidCallback onActivityStarted;

  const ActivityStartModal({
    super.key,
    required this.onActivityStarted,
  });

  static Future<void> show(BuildContext context, {required VoidCallback onActivityStarted}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ActivityStartModal(onActivityStarted: onActivityStarted),
    );
  }

  @override
  ConsumerState<ActivityStartModal> createState() => _ActivityStartModalState();
}

class _ActivityStartModalState extends ConsumerState<ActivityStartModal> {
  ActivityType _selectedType = ActivityType.walk;
  bool _isStarting = false;
  String? _error;

  Future<void> _handleStart() async {
    final locationState = ref.read(locationProvider);
    if (!locationState.isLocationAvailable) {
      await ref.read(locationProvider.notifier).requestPermission();
      final updated = ref.read(locationProvider);
      if (!updated.isLocationAvailable) {
        setState(() {
          _error = 'Location access is required before starting an activity.';
        });
        return;
      }
    }

    setState(() {
      _isStarting = true;
      _error = null;
    });

    final success = await ref
        .read(activityTrackingProvider.notifier)
        .startActivity(_selectedType);

    if (!mounted) return;

    setState(() {
      _isStarting = false;
    });

    if (success) {
      Navigator.of(context).pop();
      widget.onActivityStarted();
    } else {
      final state = ref.read(activityTrackingProvider);
      setState(() {
        _error = state.errorMessage ?? 'Failed to start activity. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final locationState = ref.watch(locationProvider);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 12,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.of(context).padding.bottom +
            20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[700] : Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Title & Subtitle
          Text(
            'Start New Activity',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Enclose a loop on foot to capture real-world territories and compete for land ownership.',
            style: TextStyle(
              fontSize: 13,
              color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 20),

          // Activity Type Selector (Walk vs Run)
          Row(
            children: [
              Expanded(
                child: _buildTypeOption(
                  type: ActivityType.walk,
                  title: 'Walking',
                  speedInfo: 'Up to 20 km/h',
                  icon: Icons.directions_walk_rounded,
                  isSelected: _selectedType == ActivityType.walk,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTypeOption(
                  type: ActivityType.run,
                  title: 'Running',
                  speedInfo: 'Up to 30 km/h',
                  icon: Icons.directions_run_rounded,
                  isSelected: _selectedType == ActivityType.run,
                  isDark: isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Permission warning banner if permission is not available
          if (!locationState.isLocationAvailable)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_searching_rounded,
                    color: Color(0xFFF59E0B),
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      locationState.errorMessage ?? 'GPS location required for territory tracking.',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      if (locationState.permissionState ==
                          LocationPermissionState.permanentlyDenied) {
                        ref.read(locationProvider.notifier).openAppSettings();
                      } else {
                        ref.read(locationProvider.notifier).requestPermission();
                      }
                    },
                    child: const Text('Enable', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),

          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error!,
                style: const TextStyle(
                  color: Color(0xFFEF4444),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ),

          // Primary Start Button
          AppButton(
            label: 'Start ${_selectedType.displayName}',
            icon: Icons.play_arrow_rounded,
            variant: AppButtonVariant.primary,
            isLoading: _isStarting,
            onPressed: _isStarting ? null : _handleStart,
          ),
        ],
      ),
    );
  }

  Widget _buildTypeOption({
    required ActivityType type,
    required String title,
    required String speedInfo,
    required IconData icon,
    required bool isSelected,
    required bool isDark,
  }) {
    final borderColor = isSelected
        ? AppColors.primaryGreen
        : (isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder);
    final bgColor = isSelected
        ? AppColors.primaryGreen.withValues(alpha: 0.1)
        : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC));

    return InkWell(
      onTap: () => setState(() => _selectedType = type),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: borderColor,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
              color: isSelected ? AppColors.primaryGreen : Colors.grey[500],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: isSelected ? AppColors.primaryGreen : null,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              speedInfo,
              style: TextStyle(
                fontSize: 11,
                color: isDark ? AppColors.mutedTextDark : AppColors.secondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
