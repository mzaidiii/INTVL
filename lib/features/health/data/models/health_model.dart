import 'package:flutter/foundation.dart';

@immutable
class HealthModel {
  final String status;
  final String database;
  final String postgisVersion;

  const HealthModel({
    required this.status,
    required this.database,
    required this.postgisVersion,
  });

  factory HealthModel.fromJson(Map<String, dynamic> json) {
    return HealthModel(
      status: json['status'] as String? ?? 'unknown',
      database: json['database'] as String? ?? 'unknown',
      postgisVersion: json['postgis_version'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'database': database,
      'postgis_version': postgisVersion,
    };
  }

  HealthModel copyWith({
    String? status,
    String? database,
    String? postgisVersion,
  }) {
    return HealthModel(
      status: status ?? this.status,
      database: database ?? this.database,
      postgisVersion: postgisVersion ?? this.postgisVersion,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HealthModel &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          database == other.database &&
          postgisVersion == other.postgisVersion;

  @override
  int get hashCode =>
      status.hashCode ^ database.hashCode ^ postgisVersion.hashCode;

  @override
  String toString() =>
      'HealthModel(status: $status, database: $database, postgisVersion: $postgisVersion)';
}
