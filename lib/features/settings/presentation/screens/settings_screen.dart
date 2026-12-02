import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_loading_indicator.dart';
import '../../../dev/presentation/widgets/dev_tools_sheet.dart';
import '../../../health/presentation/providers/health_provider.dart';
import '../../../history/presentation/providers/history_provider.dart';
import '../../../leaderboard/presentation/providers/leaderboard_provider.dart';
import '../../../map/presentation/providers/map_provider.dart';
import '../../../profile/presentation/providers/player_stats_provider.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../providers/theme_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final currentThemeMode = ref.watch(themeProvider);
    final healthState = ref.watch(healthProvider);
    final currentDevPlayer = ref.watch(devPlayerProvider);
    final currentDevSecret = ref.watch(devSecretProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Appearance Section
            _buildSectionHeader('APPEARANCE'),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Theme Mode',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Choose how INTVL appears on your device.',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? AppColors.mutedTextDark
                          : AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildThemeOption(
                    context,
                    title: 'System Default',
                    subtitle: 'Follows operating system appearance',
                    mode: ThemeMode.system,
                    groupValue: currentThemeMode,
                    icon: Icons.brightness_auto_rounded,
                    onChanged: (mode) =>
                        ref.read(themeProvider.notifier).setThemeMode(mode),
                  ),
                  const Divider(height: 16),
                  _buildThemeOption(
                    context,
                    title: 'Light Theme',
                    subtitle: 'Bright and crisp outdoor aesthetic',
                    mode: ThemeMode.light,
                    groupValue: currentThemeMode,
                    icon: Icons.light_mode_rounded,
                    onChanged: (mode) =>
                        ref.read(themeProvider.notifier).setThemeMode(mode),
                  ),
                  const Divider(height: 16),
                  _buildThemeOption(
                    context,
                    title: 'Dark Theme',
                    subtitle: 'High contrast night & battery saver aesthetic',
                    mode: ThemeMode.dark,
                    groupValue: currentThemeMode,
                    icon: Icons.dark_mode_rounded,
                    onChanged: (mode) =>
                        ref.read(themeProvider.notifier).setThemeMode(mode),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Backend Connection Status Section
            _buildSectionHeader('BACKEND CONNECTION'),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Server & PostGIS Health',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        tooltip: 'Check Server Health',
                        onPressed: () =>
                            ref.read(healthProvider.notifier).checkHealth(),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  healthState.when(
                    data: (health) => Column(
                      children: [
                        _buildStatusRow(
                          'API Endpoint Status',
                          health.status.toUpperCase(),
                          health.status.toLowerCase() == 'ok'
                              ? AppColors.primaryGreen
                              : AppColors.error,
                        ),
                        const Divider(height: 16),
                        _buildStatusRow(
                          'Database Connection',
                          health.database.toUpperCase(),
                          health.database.toLowerCase() == 'connected'
                              ? AppColors.primaryGreen
                              : AppColors.error,
                        ),
                        const Divider(height: 16),
                        _buildStatusRow(
                          'PostGIS Engine',
                          'v${health.postgisVersion}',
                          isDark ? AppColors.white : AppColors.primaryBlack,
                        ),
                      ],
                    ),
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8.0),
                      child: AppLoadingIndicator(
                        size: 20,
                        message: 'Pinging backend server...',
                      ),
                    ),
                    error: (error, _) => Row(
                      children: [
                        const Icon(
                          Icons.cloud_off_rounded,
                          color: AppColors.error,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Server unreachable: ${error.toString().replaceFirst("AppException: ", "")}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 20),
                  _buildStatusRow(
                    'Environment Host',
                    'territory-backend-jl8h.onrender.com',
                    AppColors.secondaryText,
                    monospace: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Development Auth Configuration
            _buildSectionHeader('DEVELOPMENT AUTHENTICATION'),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Active Dev Player',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Configures the X-Dev-Player header sent on API requests.',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? AppColors.mutedTextDark
                          : AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1E293B)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.darkCardBorder
                                  : AppColors.lightCardBorder,
                            ),
                          ),
                          child: Text(
                            currentDevPlayer,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      AppButton(
                        label: 'Switch',
                        isFullWidth: false,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        onPressed: () => _showSwitchDevPlayerDialog(
                          context,
                          ref,
                          currentDevPlayer,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Seeded Test Accounts',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: AppConstants.seededTestPlayers.map((player) {
                      final isSelected = currentDevPlayer.toLowerCase() ==
                          player.name.toLowerCase();
                      return ChoiceChip(
                        label: Text(
                          player.displayName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? AppColors.white : null,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppColors.primaryGreen,
                        onSelected: (_) {
                          if (!isSelected) {
                            _applyDevPlayerSwitch(
                              context,
                              ref,
                              player.name,
                            );
                          }
                        },
                      );
                    }).toList(),
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Dev Secret (X-Dev-Secret)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              currentDevSecret.isNotEmpty
                                  ? 'Configured (${currentDevSecret.length} chars)'
                                  : 'Not set',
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
                      TextButton(
                        onPressed: () => _showEditDevSecretDialog(
                          context,
                          ref,
                          currentDevSecret,
                        ),
                        child: const Text('Configure'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Open Dev Simulation Tools',
                    icon: Icons.science_rounded,
                    variant: AppButtonVariant.outline,
                    onPressed: () => DevToolsSheet.show(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Application Version Info
            _buildSectionHeader('ABOUT INTVL'),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                children: [
                  _buildStatusRow(
                    'App Name',
                    AppConstants.appName,
                    isDark ? AppColors.white : AppColors.primaryBlack,
                  ),
                  const Divider(height: 16),
                  _buildStatusRow(
                    'App Version',
                    ApiConstants.appVersion,
                    isDark ? AppColors.white : AppColors.primaryBlack,
                  ),
                  const Divider(height: 16),
                  _buildStatusRow(
                    'Architecture Phase',
                    'Phase 1: Foundation',
                    AppColors.primaryGreen,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
        color: AppColors.secondaryText,
      ),
    );
  }

  Widget _buildThemeOption(
    BuildContext context, {
    required String title,
    required String subtitle,
    required ThemeMode mode,
    required ThemeMode groupValue,
    required IconData icon,
    required ValueChanged<ThemeMode> onChanged,
  }) {
    final isSelected = mode == groupValue;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: () => onChanged(mode),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected
                    ? (isDark
                        ? AppColors.darkGreenSurface
                        : AppColors.lightGreenSurface)
                    : (isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFF1F5F9)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 18,
                color: isSelected
                    ? (isDark
                        ? AppColors.secondaryGreen
                        : AppColors.primaryGreen)
                    : AppColors.secondaryText,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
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
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? AppColors.primaryGreen
                      : (isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder),
                  width: isSelected ? 5.5 : 2,
                ),
                color: isSelected ? AppColors.primaryGreen : Colors.transparent,
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.white,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusRow(
    String label,
    String value,
    Color valueColor, {
    bool monospace = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.secondaryText,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: valueColor,
            fontFamily: monospace ? 'monospace' : null,
          ),
        ),
      ],
    );
  }

  Future<void> _showSwitchDevPlayerDialog(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final controller = TextEditingController(text: current);

    final newPlayer = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Switch Development Player'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter a nickname or select a seeded test account:',
                style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  hintText: 'e.g. alice, bob, carol',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: AppConstants.seededTestPlayers.map((p) {
                  return ActionChip(
                    label: Text(p.displayName),
                    onPressed: () => controller.text = p.name,
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (newPlayer != null && newPlayer.isNotEmpty && newPlayer != current) {
      if (context.mounted) {
        await _applyDevPlayerSwitch(context, ref, newPlayer);
      }
    }
  }

  Future<void> _applyDevPlayerSwitch(
    BuildContext context,
    WidgetRef ref,
    String newPlayer,
  ) async {
    await ref.read(devPlayerProvider.notifier).setDevPlayerName(newPlayer);
    ref.read(playerStatsProvider.notifier).reset();
    await ref.read(profileProvider.notifier).fetchProfile();
    ref.read(playerStatsProvider.notifier).fetchStats(forceRefresh: true);
    ref.read(historyProvider.notifier).resetAndFetch();
    ref.read(leaderboardNotifierProvider.notifier).invalidateAndRefreshAll();
    final bounds = ref.read(mapProvider).currentBounds;
    if (bounds != null) {
      ref.read(mapProvider.notifier).fetchViewportTerritories(
            bounds,
            ref.read(mapProvider).currentZoom,
            force: true,
          );
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Switched dev player to "$newPlayer"'),
          backgroundColor: AppColors.primaryGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _showEditDevSecretDialog(
    BuildContext context,
    WidgetRef ref,
    String currentSecret,
  ) async {
    final controller = TextEditingController(text: currentSecret);

    final newSecret = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Configure Dev Secret'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter the X-Dev-Secret used for staging bypass and /dev/* simulation endpoints:',
                style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  hintText: 'DEV_TOOLS_SECRET',
                  prefixIcon: Icon(Icons.vpn_key_outlined),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (newSecret != null && newSecret.isNotEmpty && newSecret != currentSecret) {
      await ref.read(devSecretProvider.notifier).setDevSecret(newSecret);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Updated X-Dev-Secret'),
            backgroundColor: AppColors.primaryGreen,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}
