import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_constants.dart';
import '../features/history/presentation/providers/history_provider.dart';
import '../features/leaderboard/presentation/providers/leaderboard_provider.dart';
import '../features/profile/presentation/providers/player_stats_provider.dart';
import '../features/profile/presentation/providers/profile_provider.dart';
import '../features/settings/presentation/providers/theme_provider.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class IntvlApp extends ConsumerStatefulWidget {
  const IntvlApp({super.key});

  @override
  ConsumerState<IntvlApp> createState() => _IntvlAppState();
}

class _IntvlAppState extends ConsumerState<IntvlApp> {
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onResume: _onAppResume,
    );
  }

  void _onAppResume() {
    // When returning to foreground, synchronize athlete profile, statistics, history, and leaderboards
    ref.read(profileProvider.notifier).fetchProfile();
    ref.read(playerStatsProvider.notifier).fetchStats();
    ref.read(historyProvider.notifier).refresh();
    ref.read(leaderboardNotifierProvider.notifier).refreshCurrent();
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
