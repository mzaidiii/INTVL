import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_button.dart';

class ActivityControls extends StatelessWidget {
  final bool isLoading;
  final bool isPaused;
  final String activityTypeLabel;
  final VoidCallback onFinish;
  final VoidCallback onAbandon;
  final VoidCallback? onPause;
  final VoidCallback? onResume;

  const ActivityControls({
    super.key,
    required this.isLoading,
    this.isPaused = false,
    this.activityTypeLabel = 'Run',
    required this.onFinish,
    required this.onAbandon,
    this.onPause,
    this.onResume,
  });

  Future<void> _confirmAbandon(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          backgroundColor: isDark ? AppColors.darkSurface : AppColors.white,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFEF4444),
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              const Text('Abandon Walk?'),
            ],
          ),
          content: const Text(
            'Abandoning this activity will discard your path and will NOT claim or capture any geographical territory.',
            style: TextStyle(fontSize: 14, height: 1.4),
          ),
          actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Keep Going'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Abandon'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      onAbandon();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 360;
        final gap = isCompact ? 8.0 : 10.0;

        return Row(
          children: [
            // Abandon Button (compact icon+text or icon on very narrow screens)
            Expanded(
              flex: isCompact ? 2 : 2,
              child: AppButton(
                label: isCompact ? 'Drop' : 'Abandon',
                icon: Icons.close_rounded,
                variant: AppButtonVariant.outline,
                isLoading: isLoading,
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 8 : 12,
                  vertical: 14,
                ),
                onPressed: isLoading ? null : () => _confirmAbandon(context),
              ),
            ),
            SizedBox(width: gap),

            // Pause / Resume Button
            if (isPaused && onResume != null) ...[
              Expanded(
                flex: 3,
                child: AppButton(
                  label: 'Resume',
                  icon: Icons.play_arrow_rounded,
                  variant: AppButtonVariant.primary,
                  isLoading: isLoading,
                  padding: EdgeInsets.symmetric(
                    horizontal: isCompact ? 8 : 12,
                    vertical: 14,
                  ),
                  onPressed: isLoading ? null : onResume,
                ),
              ),
              SizedBox(width: gap),
            ] else if (!isPaused && onPause != null) ...[
              Expanded(
                flex: 2,
                child: AppButton(
                  label: 'Pause',
                  icon: Icons.pause_rounded,
                  variant: AppButtonVariant.secondary,
                  isLoading: isLoading,
                  padding: EdgeInsets.symmetric(
                    horizontal: isCompact ? 8 : 12,
                    vertical: 14,
                  ),
                  onPressed: isLoading ? null : onPause,
                ),
              ),
              SizedBox(width: gap),
            ],

            // Finish Button
            Expanded(
              flex: isPaused ? 2 : 3,
              child: AppButton(
                label: isPaused ? 'Finish' : 'Finish $activityTypeLabel',
                icon: Icons.flag_rounded,
                variant: isPaused
                    ? AppButtonVariant.outline
                    : AppButtonVariant.primary,
                isLoading: isLoading,
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 8 : 12,
                  vertical: 14,
                ),
                onPressed: isLoading ? null : onFinish,
              ),
            ),
          ],
        );
      },
    );
  }
}
