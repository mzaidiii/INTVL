import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';

/// Floating zoom controls and recenter button on the Mapbox viewport.
class MapControls extends StatelessWidget {
  final VoidCallback onRecenter;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final bool isLocationAvailable;

  const MapControls({
    super.key,
    required this.onRecenter,
    required this.onZoomIn,
    required this.onZoomOut,
    this.isLocationAvailable = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Recenter to Current Location Button
        _buildButton(
          context: context,
          icon: isLocationAvailable
              ? Icons.my_location_rounded
              : Icons.location_searching_rounded,
          iconColor: isLocationAvailable
              ? (isDark ? AppColors.secondaryGreen : AppColors.primaryGreen)
              : (isDark ? AppColors.mutedTextDark : AppColors.secondaryText),
          onPressed: onRecenter,
          tooltip: 'Recenter to your location',
          isDark: isDark,
        ),
        const SizedBox(height: 10),

        // Zoom Controls Card
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder,
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildControlItem(
                icon: Icons.add_rounded,
                onPressed: onZoomIn,
                tooltip: 'Zoom in',
                isDark: isDark,
              ),
              Divider(
                height: 1,
                thickness: 0.8,
                color: isDark
                    ? AppColors.darkCardBorder
                    : AppColors.lightCardBorder,
              ),
              _buildControlItem(
                icon: Icons.remove_rounded,
                onPressed: onZoomOut,
                tooltip: 'Zoom out',
                isDark: isDark,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildButton({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onPressed,
    required String tooltip,
    required bool isDark,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder,
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Tooltip(
            message: tooltip,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Icon(icon, size: 22, color: iconColor),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControlItem({
    required IconData icon,
    required VoidCallback onPressed,
    required String tooltip,
    required bool isDark,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: Tooltip(
          message: tooltip,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(
              icon,
              size: 20,
              color: isDark ? AppColors.white : AppColors.primaryBlack,
            ),
          ),
        ),
      ),
    );
  }
}
