import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intvl/features/leaderboard/presentation/providers/season_provider.dart';

void main() {
  group('Competitive Season Integration Tests', () {
    test('Correctly reports lifetime competition status and documents missing backend seasons', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final season = container.read(seasonInfoProvider);

      expect(season.isSupported, isFalse);
      expect(season.title, 'Lifetime Competition');
      expect(season.subtitle, 'All-Time Rankings Active');
      expect(season.backendStatusNote, contains('not currently supported by the backend API'));
    });
  });
}
