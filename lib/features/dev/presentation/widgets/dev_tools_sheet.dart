import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../history/presentation/providers/history_provider.dart';
import '../../../leaderboard/presentation/providers/leaderboard_provider.dart';
import '../../../map/presentation/providers/map_provider.dart';
import '../../../profile/presentation/providers/player_stats_provider.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../settings/presentation/providers/theme_provider.dart';
import '../providers/dev_tools_provider.dart';

class DevToolsSheet extends ConsumerStatefulWidget {
  const DevToolsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const DevToolsSheet(),
    );
  }

  @override
  ConsumerState<DevToolsSheet> createState() => _DevToolsSheetState();
}

class _DevToolsSheetState extends ConsumerState<DevToolsSheet> {
  String _selectedPlayer = 'bob';
  String _selectedShape = 'circle';
  double _selectedSizeM = 100;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(devToolsProvider.notifier).loadTestUsers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final devState = ref.watch(devToolsProvider);
    final activePlayer = ref.watch(devPlayerProvider);
    final maxSheetHeight = MediaQuery.of(context).size.height * 0.85;

    final userNames = devState.testUsers.isNotEmpty
        ? devState.testUsers.map((u) => u.name).toList()
        : AppConstants.seededTestPlayers.map((p) => p.name).toList();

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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkCardBorder
                        : AppColors.lightCardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.science_rounded,
                      color: AppColors.primaryGreen,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Developer Simulation Tools',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Active player: $activePlayer',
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
                  if (devState.isLoading)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.primaryGreen,
                      ),
                    )
                  else
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                ],
              ),

              if (devState.lastActionMessage != null) ...[
                const SizedBox(height: 12),
                _buildNotice(
                  color: AppColors.primaryGreen,
                  icon: Icons.check_circle_outline_rounded,
                  text: devState.lastActionMessage!,
                ),
              ],
              if (devState.errorMessage != null) ...[
                const SizedBox(height: 12),
                _buildNotice(
                  color: AppColors.error,
                  icon: Icons.error_outline_rounded,
                  text: devState.errorMessage!,
                ),
              ],

              const SizedBox(height: 18),
              _buildSectionTitle('SWITCH ACTIVE ACCOUNT'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: userNames.map((name) {
                  final isCurrent =
                      activePlayer.toLowerCase() == name.toLowerCase();
                  return ChoiceChip(
                    label: Text(
                      name,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isCurrent ? AppColors.white : null,
                      ),
                    ),
                    selected: isCurrent,
                    selectedColor: AppColors.primaryGreen,
                    onSelected: devState.isLoading
                        ? null
                        : (_) async {
                            await ref
                                .read(devPlayerProvider.notifier)
                                .setDevPlayerName(name);
                            ref.read(playerStatsProvider.notifier).reset();
                            await ref
                                .read(profileProvider.notifier)
                                .fetchProfile();
                            ref
                                .read(playerStatsProvider.notifier)
                                .fetchStats(forceRefresh: true);
                            ref.read(historyProvider.notifier).resetAndFetch();
                            ref
                                .read(leaderboardNotifierProvider.notifier)
                                .invalidateAndRefreshAll();
                            final bounds = ref.read(mapProvider).currentBounds;
                            if (bounds != null) {
                              ref
                                  .read(mapProvider.notifier)
                                  .fetchViewportTerritories(
                                    bounds,
                                    ref.read(mapProvider).currentZoom,
                                    force: true,
                                  );
                            }
                          },
                  );
                }).toList(),
              ),

              const SizedBox(height: 20),
              _buildSectionTitle('INSTANT SHAPE CLAIM (/dev/claim-shape)'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DropdownButton<String>(
                    value: userNames.contains(_selectedPlayer)
                        ? _selectedPlayer
                        : userNames.first,
                    items: userNames
                        .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedPlayer = val);
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Circle'),
                    selected: _selectedShape == 'circle',
                    onSelected: (_) =>
                        setState(() => _selectedShape = 'circle'),
                  ),
                  ChoiceChip(
                    label: const Text('Square'),
                    selected: _selectedShape == 'square',
                    onSelected: (_) =>
                        setState(() => _selectedShape = 'square'),
                  ),
                  DropdownButton<double>(
                    value: _selectedSizeM,
                    items: const [
                      DropdownMenuItem(value: 50, child: Text('50 m')),
                      DropdownMenuItem(value: 100, child: Text('100 m')),
                      DropdownMenuItem(value: 200, child: Text('200 m')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedSizeM = val);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              AppButton(
                label: 'Claim Synthetic $_selectedShape for $_selectedPlayer',
                icon: Icons.add_location_alt_outlined,
                variant: AppButtonVariant.secondary,
                isLoading: devState.isLoading,
                onPressed: devState.isLoading
                    ? null
                    : () => ref.read(devToolsProvider.notifier).claimShape(
                          player: _selectedPlayer,
                          shape: _selectedShape,
                          sizeM: _selectedSizeM,
                        ),
              ),

              const SizedBox(height: 20),
              _buildSectionTitle('BATTLE SCENARIOS (/dev/scenarios)'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _scenarioChip('overlap', 'Overlap Capture'),
                  _scenarioChip('split', 'Split Polygon'),
                  _scenarioChip('triple', 'Triple Capture'),
                  _scenarioChip('pause-far', 'Pause Far Gap'),
                ],
              ),

              const SizedBox(height: 20),
              _buildSectionTitle('MAP RESET (/dev/reset)'),
              const SizedBox(height: 8),
              AppButton(
                label: 'Reset All Map Territories',
                icon: Icons.delete_sweep_outlined,
                variant: AppButtonVariant.outline,
                isLoading: devState.isLoading,
                onPressed: devState.isLoading
                    ? null
                    : () => ref.read(devToolsProvider.notifier).resetMap(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scenarioChip(String scenarioKey, String label) {
    final isLoading = ref.watch(devToolsProvider).isLoading;
    return ActionChip(
      avatar: const Icon(Icons.flash_on_rounded, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      onPressed: isLoading
          ? null
          : () => ref.read(devToolsProvider.notifier).runScenario(scenarioKey),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.8,
        color: AppColors.secondaryText,
      ),
    );
  }

  Widget _buildNotice({
    required Color color,
    required IconData icon,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
