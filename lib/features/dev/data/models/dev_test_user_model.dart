class DevTestUserModel {
  final String name;
  final String playerId;
  final String displayName;

  const DevTestUserModel({
    required this.name,
    required this.playerId,
    required this.displayName,
  });

  factory DevTestUserModel.fromJson(Map<String, dynamic> json) {
    return DevTestUserModel(
      name: json['name'] as String? ?? '',
      playerId: json['player_id'] as String? ?? '',
      displayName: json['display_name'] as String? ?? json['name'] as String? ?? '',
    );
  }
}
