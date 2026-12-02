import 'package:flutter/foundation.dart';

@immutable
class PlayerStatsModel {
  final String playerId;
  final double ownedAreaM2;
  final double coveredAreaM2;
  final double distanceM;
  final int territoryCount;

  const PlayerStatsModel({
    required this.playerId,
    this.ownedAreaM2 = 0.0,
    this.coveredAreaM2 = 0.0,
    this.distanceM = 0.0,
    this.territoryCount = 0,
  });

  factory PlayerStatsModel.fromJson(Map<String, dynamic> json) {
    return PlayerStatsModel(
      playerId: json['player_id'] as String? ?? '',
      ownedAreaM2: (json['owned_area_m2'] as num?)?.toDouble() ?? 0.0,
      coveredAreaM2: (json['covered_area_m2'] as num?)?.toDouble() ?? 0.0,
      distanceM: (json['distance_m'] as num?)?.toDouble() ?? 0.0,
      territoryCount: (json['territory_count'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'player_id': playerId,
      'owned_area_m2': ownedAreaM2,
      'covered_area_m2': coveredAreaM2,
      'distance_m': distanceM,
      'territory_count': territoryCount,
    };
  }

  String get formattedOwnedArea {
    if (ownedAreaM2 >= 1000000) {
      return '${(ownedAreaM2 / 1000000).toStringAsFixed(2)} km²';
    } else if (ownedAreaM2 >= 10000) {
      return '${(ownedAreaM2 / 10000).toStringAsFixed(2)} ha';
    }
    return '${ownedAreaM2.toStringAsFixed(0)} m²';
  }

  String get formattedCoveredArea {
    if (coveredAreaM2 >= 1000000) {
      return '${(coveredAreaM2 / 1000000).toStringAsFixed(2)} km²';
    } else if (coveredAreaM2 >= 10000) {
      return '${(coveredAreaM2 / 10000).toStringAsFixed(2)} ha';
    }
    return '${coveredAreaM2.toStringAsFixed(0)} m²';
  }

  String get formattedDistance {
    if (distanceM >= 1000) {
      return '${(distanceM / 1000).toStringAsFixed(2)} km';
    }
    return '${distanceM.toStringAsFixed(0)} m';
  }

  bool get hasTerritories => territoryCount > 0;
  double get distanceKm => distanceM / 1000.0;
  double get ownedAreaHa => ownedAreaM2 / 10000.0;
  double get coveredAreaHa => coveredAreaM2 / 10000.0;
  double get ownedAreaKm2 => ownedAreaM2 / 1000000.0;

  PlayerStatsModel copyWith({
    String? playerId,
    double? ownedAreaM2,
    double? coveredAreaM2,
    double? distanceM,
    int? territoryCount,
  }) {
    return PlayerStatsModel(
      playerId: playerId ?? this.playerId,
      ownedAreaM2: ownedAreaM2 ?? this.ownedAreaM2,
      coveredAreaM2: coveredAreaM2 ?? this.coveredAreaM2,
      distanceM: distanceM ?? this.distanceM,
      territoryCount: territoryCount ?? this.territoryCount,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlayerStatsModel &&
          runtimeType == other.runtimeType &&
          playerId == other.playerId &&
          ownedAreaM2 == other.ownedAreaM2 &&
          coveredAreaM2 == other.coveredAreaM2 &&
          distanceM == other.distanceM &&
          territoryCount == other.territoryCount;

  @override
  int get hashCode =>
      playerId.hashCode ^
      ownedAreaM2.hashCode ^
      coveredAreaM2.hashCode ^
      distanceM.hashCode ^
      territoryCount.hashCode;
}
