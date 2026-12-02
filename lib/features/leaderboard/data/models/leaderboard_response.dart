import '../../domain/entities/leaderboard_entry.dart';

class LeaderboardResponseModel {
  final String metric;
  final String unit;
  final List<LeaderboardEntry> entries;
  final LeaderboardPersonalRank? me;

  const LeaderboardResponseModel({
    required this.metric,
    required this.unit,
    required this.entries,
    this.me,
  });

  factory LeaderboardResponseModel.fromJson(Map<String, dynamic> json) {
    final rawEntries = (json['entries'] as List<dynamic>?) ?? [];
    final entries = rawEntries.map((e) {
      final map = e as Map<String, dynamic>;
      return LeaderboardEntry(
        rank: (map['rank'] as num?)?.toInt() ?? 0,
        playerId: map['player_id'] as String? ?? '',
        playerName: map['player_name'] as String? ?? 'Anonymous',
        value: (map['value'] as num?)?.toDouble() ?? 0.0,
      );
    }).toList();

    LeaderboardPersonalRank? me;
    if (json['me'] is Map<String, dynamic>) {
      final meMap = json['me'] as Map<String, dynamic>;
      me = LeaderboardPersonalRank(
        rank: (meMap['rank'] as num?)?.toInt(),
        value: (meMap['value'] as num?)?.toDouble(),
      );
    }

    return LeaderboardResponseModel(
      metric: json['metric'] as String? ?? '',
      unit: json['unit'] as String? ?? '',
      entries: entries,
      me: me,
    );
  }

  LeaderboardData toEntity() {
    return LeaderboardData(
      metric: metric,
      unit: unit,
      entries: entries,
      me: me,
    );
  }
}
