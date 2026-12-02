class ActivityPointModel {
  final int seq;
  final double lat;
  final double lng;
  final DateTime ts;
  final double? accuracyM;

  const ActivityPointModel({
    required this.seq,
    required this.lat,
    required this.lng,
    required this.ts,
    this.accuracyM,
  });

  Map<String, dynamic> toJson() {
    return {
      'seq': seq,
      'lat': lat,
      'lng': lng,
      'ts': ts.toUtc().toIso8601String(),
      if (accuracyM != null) 'accuracy_m': accuracyM,
    };
  }

  factory ActivityPointModel.fromJson(Map<String, dynamic> json) {
    return ActivityPointModel(
      seq: (json['seq'] as num).toInt(),
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      ts: DateTime.parse(json['ts'] as String),
      accuracyM: (json['accuracy_m'] as num?)?.toDouble(),
    );
  }

  ActivityPointModel copyWith({
    int? seq,
    double? lat,
    double? lng,
    DateTime? ts,
    double? accuracyM,
  }) {
    return ActivityPointModel(
      seq: seq ?? this.seq,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      ts: ts ?? this.ts,
      accuracyM: accuracyM ?? this.accuracyM,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ActivityPointModel &&
          runtimeType == other.runtimeType &&
          seq == other.seq &&
          lat == other.lat &&
          lng == other.lng &&
          ts == other.ts;

  @override
  int get hashCode => seq.hashCode ^ lat.hashCode ^ lng.hashCode ^ ts.hashCode;
}
