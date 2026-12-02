import 'dart:convert';
import 'territory_feature.dart';

/// GeoJSON FeatureCollection of territories.
class TerritoryCollection {
  final String type;
  final List<TerritoryFeature> features;

  const TerritoryCollection({
    this.type = 'FeatureCollection',
    required this.features,
  });

  factory TerritoryCollection.empty() {
    return const TerritoryCollection(features: []);
  }

  factory TerritoryCollection.fromJson(Map<String, dynamic> json) {
    final rawFeatures = (json['features'] as List<dynamic>?) ?? [];
    final features = rawFeatures
        .map((f) => TerritoryFeature.fromJson(f as Map<String, dynamic>))
        .toList();

    return TerritoryCollection(
      type: (json['type'] ?? 'FeatureCollection').toString(),
      features: features,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'features': features.map((f) => f.toJson()).toList(),
    };
  }

  /// Converts this collection to an enriched GeoJSON Map ready for Mapbox sources.
  Map<String, dynamic> toGeoJsonMap({
    String? currentUserId,
    String? currentUserName,
  }) {
    return {
      'type': 'FeatureCollection',
      'features': features
          .map((f) => f.toGeoJsonMap(
                currentUserId: currentUserId,
                currentUserName: currentUserName,
              ))
          .toList(),
    };
  }

  /// Serializes the enriched FeatureCollection into a valid GeoJSON string for Mapbox.
  String toGeoJsonString({
    String? currentUserId,
    String? currentUserName,
  }) {
    return jsonEncode(toGeoJsonMap(
      currentUserId: currentUserId,
      currentUserName: currentUserName,
    ));
  }

  bool get isEmpty => features.isEmpty;
  bool get isNotEmpty => features.isNotEmpty;
  int get length => features.length;

  /// Finds a feature matching the given territory ID.
  TerritoryFeature? findFeatureById(String id) {
    for (final feature in features) {
      if (feature.properties.territoryId == id) {
        return feature;
      }
    }
    return null;
  }

  /// Returns a new collection with the given features upserted.
  TerritoryCollection upsertFeatures(List<TerritoryFeature> newFeatures) {
    final featureMap = <String, TerritoryFeature>{
      for (final f in features) f.properties.territoryId: f,
    };

    for (final newFeature in newFeatures) {
      featureMap[newFeature.properties.territoryId] = newFeature;
    }

    return TerritoryCollection(
      type: type,
      features: featureMap.values.toList(),
    );
  }

  /// Returns a new collection with the specified territory IDs removed.
  TerritoryCollection removeFeatureIds(List<String> idsToRemove) {
    if (idsToRemove.isEmpty) return this;
    final toRemove = idsToRemove.toSet();
    final remaining = features
        .where((f) => !toRemove.contains(f.properties.territoryId))
        .toList();

    return TerritoryCollection(
      type: type,
      features: remaining,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TerritoryCollection &&
        other.type == type &&
        other.features.length == features.length;
  }

  @override
  int get hashCode => Object.hash(type, features.length);
}
