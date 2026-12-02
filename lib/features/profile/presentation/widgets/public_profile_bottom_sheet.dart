import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_error_widget.dart';
import '../../../../shared/widgets/app_loading_indicator.dart';
import '../../../map/presentation/utils/territory_color_utils.dart';
import '../providers/public_profile_provider.dart';

class PublicProfileBottomSheet extends ConsumerWidget {
  final String playerId;
  final String? fallbackName;

  const PublicProfileBottomSheet({
    super.key,
    required this.playerId,
    this.fallbackName,
  });

  static Future<void> show(
    BuildContext context, {
    required String playerId,
    String? fallbackName,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PublicProfileBottomSheet(
        playerId: playerId,
        fallbackName: fallbackName,
      ),
    );
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final asyncData = ref.watch(publicProfileProvider(playerId));
    final maxSheetHeight = MediaQuery.of(context).size.height * 0.82;

    return Container(
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag Handle
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkCardBorder
                      : AppColors.lightCardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),

              asyncData.when(
                data: (data) {
                  final player = data.profile;
                  final stats = data.stats;
                  final color = TerritoryColorUtils.getColorForOwner(
                    ownerId: player.playerId,
                    ownerName: player.displayName,
                  );
                  final hasAvatar = player.avatarUrl != null &&
                      player.avatarUrl!.isNotEmpty;
                  final initials = player.displayName.isNotEmpty
                      ? player.displayName.substring(0, 1).toUpperCase()
                      : '?';

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header: Avatar + Name + Member Since
                      Row(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: color.withValues(alpha: 0.15),
                              border: Border.all(color: color, width: 2.2),
                            ),
                            child: ClipOval(
                              child: hasAvatar
                                  ? Image.network(
                                      player.avatarUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Center(
                                        child: Text(
                                          initials,
                                          style: TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.w800,
                                            color: color,
                                          ),
                                        ),
                                      ),
                                    )
                                  : Center(
                                      child: Text(
                                        initials,
                                        style: TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.w800,
                                          color: color,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  player.displayName,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Member since ${_formatDate(player.createdAt)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? AppColors.mutedTextDark
                                        : AppColors.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close_rounded),
                            tooltip: 'Close',
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Stats Grid (Responsive 2x2)
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final cardWidth = (constraints.maxWidth - 10) / 2;
                          return Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              _buildStatCard(
                                isDark: isDark,
                                width: cardWidth,
                                label: 'Land Owned',
                                value: stats.formattedOwnedArea,
                                icon: Icons.terrain_rounded,
                                color: AppColors.primaryGreen,
                              ),
                              _buildStatCard(
                                isDark: isDark,
                                width: cardWidth,
                                label: 'Territories',
                                value: '${stats.territoryCount}',
                                icon: Icons.grid_view_rounded,
                                color: const Color(0xFF3B82F6),
                              ),
                              _buildStatCard(
                                isDark: isDark,
                                width: cardWidth,
                                label: 'Ground Covered',
                                value: stats.formattedCoveredArea,
                                icon: Icons.explore_rounded,
                                color: const Color(0xFF8B5CF6),
                              ),
                              _buildStatCard(
                                isDark: isDark,
                                width: cardWidth,
                                label: 'Total Distance',
                                value: stats.formattedDistance,
                                icon: Icons.directions_run_rounded,
                                color: const Color(0xFFF59E0B),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  );
                },
                loading: () => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: AppLoadingIndicator(
                    message: fallbackName != null
                        ? 'Loading $fallbackName\'s profile...'
                        : 'Loading athlete profile...',
                  ),
                ),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: AppErrorWidget(
                    title: 'Unable to load profile',
                    message: err.toString().replaceFirst('AppException: ', ''),
                    onRetry: () =>
                        ref.invalidate(publicProfileProvider(playerId)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required bool isDark,
    required double width,
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder,
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.mutedTextDark
                        : AppColors.secondaryText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
