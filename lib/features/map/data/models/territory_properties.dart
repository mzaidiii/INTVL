/// Properties of a territory GeoJSON feature.
class TerritoryProperties {
  final String territoryId;
  final String ownerId;
  final String ownerName;
  final double areaM2;
  final int version;

  const TerritoryProperties({
    required this.territoryId,
    required this.ownerId,
    required this.ownerName,
    required this.areaM2,
    required this.version,
  });

  factory TerritoryProperties.fromJson(Map<String, dynamic> json) {
    return TerritoryProperties(
      territoryId: (json['territory_id'] ?? '').toString(),
      ownerId: (json['owner_id'] ?? '').toString(),
      ownerName: (json['owner_name'] ?? 'Unknown').toString(),
      areaM2: (json['area_m2'] as num?)?.toDouble() ?? 0.0,
      version: (json['version'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'territory_id': territoryId,
      'owner_id': ownerId,
      'owner_name': ownerName,
      'area_m2': areaM2,
      'version': version,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TerritoryProperties &&
        other.territoryId == territoryId &&
        other.ownerId == ownerId &&
        other.ownerName == ownerName &&
        other.areaM2 == areaM2 &&
        other.version == version;
  }

  @override
  int get hashCode => Object.hash(territoryId, ownerId, ownerName, areaM2, version);
}
