import 'package:flutter/foundation.dart';

@immutable
class PlayerModel {
  final String playerId;
  final String displayName;
  final String? avatarUrl;
  final DateTime createdAt;

  const PlayerModel({
    required this.playerId,
    required this.displayName,
    this.avatarUrl,
    required this.createdAt,
  });

  factory PlayerModel.fromJson(Map<String, dynamic> json) {
    return PlayerModel(
      playerId: json['player_id'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'player_id': playerId,
      'display_name': displayName,
      'avatar_url': avatarUrl,
      'created_at': createdAt.toIso8601String(),
    };
  }

  PlayerModel copyWith({
    String? playerId,
    String? displayName,
    String? avatarUrl,
    DateTime? createdAt,
  }) {
    return PlayerModel(
      playerId: playerId ?? this.playerId,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlayerModel &&
          runtimeType == other.runtimeType &&
          playerId == other.playerId &&
          displayName == other.displayName &&
          avatarUrl == other.avatarUrl &&
          createdAt == other.createdAt;

  @override
  int get hashCode =>
      playerId.hashCode ^
      displayName.hashCode ^
      avatarUrl.hashCode ^
      createdAt.hashCode;

  @override
  String toString() =>
      'PlayerModel(playerId: $playerId, displayName: $displayName, avatarUrl: $avatarUrl, createdAt: $createdAt)';
}
