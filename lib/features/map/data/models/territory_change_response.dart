import 'territory_collection.dart';

/// Response model for incremental map changes (`GET /v1/territories/changes?since={version}`).
class TerritoryChangeResponse {
  final int version;
  final TerritoryCollection changed;
  final List<String> removed;

  const TerritoryChangeResponse({
    required this.version,
    required this.changed,
    required this.removed,
  });

  factory TerritoryChangeResponse.fromJson(Map<String, dynamic> json) {
    return TerritoryChangeResponse(
      version: (json['version'] as num?)?.toInt() ?? 0,
      changed: TerritoryCollection.fromJson(
        (json['changed'] as Map<String, dynamic>?) ?? {},
      ),
      removed: ((json['removed'] as List<dynamic>?) ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'version': version,
      'changed': changed.toJson(),
      'removed': removed,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TerritoryChangeResponse &&
        other.version == version &&
        other.changed == changed &&
        other.removed.length == removed.length;
  }

  @override
  int get hashCode => Object.hash(version, changed, removed.length);
}
