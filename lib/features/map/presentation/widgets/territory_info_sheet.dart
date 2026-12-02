import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../profile/presentation/widgets/public_profile_bottom_sheet.dart';
import '../../data/models/territory_feature.dart';
import '../utils/territory_color_utils.dart';

/// Floating details card shown when a territory polygon is tapped.
class TerritoryInfoSheet extends StatelessWidget {
  final TerritoryFeature territory;
  final String? currentUserId;
  final String? currentUserName;
  final VoidCallback onClose;

  const TerritoryInfoSheet({
    super.key,
    required this.territory,
    this.currentUserId,
    this.currentUserName,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isOwned = territory.isOwnedBy(
      currentUserId: currentUserId,
      currentUserName: currentUserName,
    );
    final ownerColor = TerritoryColorUtils.getColorForOwner(
      ownerId: territory.properties.ownerId,
      ownerName: territory.properties.ownerName,
      currentUserId: currentUserId,
      currentUserName: currentUserName,
    );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isOwned
              ? AppColors.primaryGreen.withValues(alpha: 0.6)
              : (isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder),
          width: isOwned ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.12),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row with Title and Close Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: ownerColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Territory Details',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: onClose,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                visualDensity: VisualDensity.compact,
                tooltip: 'Close',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Owner and Ownership Badge Row
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: territory.properties.ownerId.isNotEmpty
                      ? () => PublicProfileBottomSheet.show(
                            context,
                            playerId: territory.properties.ownerId,
                            fallbackName: territory.properties.ownerName,
                          )
                      : null,
                  borderRadius: BorderRadius.circular(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Owner',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? AppColors.mutedTextDark
                              : AppColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              territory.properties.ownerName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (territory.properties.ownerId.isNotEmpty) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.open_in_new_rounded,
                              size: 13,
                              color: isDark
                                  ? AppColors.mutedTextDark
                                  : AppColors.secondaryText,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isOwned
                      ? (isDark
                          ? AppColors.darkGreenSurface
                          : AppColors.lightGreenSurface)
                      : (isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFF1F5F9)),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isOwned
                        ? AppColors.primaryGreen
                        : (isDark
                            ? AppColors.darkCardBorder
                            : AppColors.lightCardBorder),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isOwned
                          ? Icons.verified_user_rounded
                          : Icons.person_outline_rounded,
                      size: 14,
                      color: isOwned
                          ? AppColors.primaryGreen
                          : (isDark
                              ? AppColors.mutedTextDark
                              : AppColors.secondaryText),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isOwned ? 'Your Territory' : 'Other Player',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isOwned
                            ? (isDark
                                ? AppColors.secondaryGreen
                                : AppColors.primaryGreen)
                            : (isDark
                                ? AppColors.mutedTextDark
                                : AppColors.secondaryText),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Area and ID details
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF0F172A)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.aspect_ratio_rounded,
                      size: 15,
                      color: isDark
                          ? AppColors.mutedTextDark
                          : AppColors.secondaryText,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Area: ${territory.formattedArea}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(
                      text: territory.properties.territoryId,
                    ));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Territory ID copied to clipboard'),
                        duration: Duration(seconds: 1),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      Text(
                        'ID: ${territory.properties.territoryId.substring(0, 8)}...',
                        style: TextStyle(
                          fontSize: 11,
                          fontFamily: 'monospace',
                          color: isDark
                              ? AppColors.mutedTextDark
                              : AppColors.secondaryText,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.copy_rounded,
                        size: 12,
                        color: isDark
                            ? AppColors.mutedTextDark
                            : AppColors.secondaryText,
                      ),
                    ],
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
