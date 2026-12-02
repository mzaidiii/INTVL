import 'package:flutter/material.dart';

enum LeaderboardMetric {
  areaOwned('area-owned', 'Area Owned', Icons.shield_rounded),
  areaCovered('area-covered', 'Covered', Icons.radar_rounded),
  distance('distance', 'Distance', Icons.directions_run_rounded);

  final String slug;
  final String label;
  final IconData icon;

  const LeaderboardMetric(this.slug, this.label, this.icon);

  String formatValue(double value) {
    switch (this) {
      case LeaderboardMetric.areaOwned:
      case LeaderboardMetric.areaCovered:
        if (value >= 1000000) {
          return '${(value / 1000000).toStringAsFixed(2)} km²';
        } else if (value >= 10000) {
          return '${(value / 10000).toStringAsFixed(2)} ha';
        }
        return '${value.toStringAsFixed(0)} m²';
      case LeaderboardMetric.distance:
        if (value >= 1000) {
          return '${(value / 1000).toStringAsFixed(2)} km';
        }
        return '${value.toStringAsFixed(0)} m';
    }
  }
}

class LeaderboardEntry {
  final int rank;
  final String playerId;
  final String playerName;
  final double value;

  const LeaderboardEntry({
    required this.rank,
    required this.playerId,
    required this.playerName,
    required this.value,
  });

  bool get isTopThree => rank <= 3;
}

class LeaderboardPersonalRank {
  final int? rank;
  final double? value;

  const LeaderboardPersonalRank({
    this.rank,
    this.value,
  });
}

class LeaderboardData {
  final String metric;
  final String unit;
  final List<LeaderboardEntry> entries;
  final LeaderboardPersonalRank? me;

  const LeaderboardData({
    required this.metric,
    required this.unit,
    required this.entries,
    this.me,
  });
}
