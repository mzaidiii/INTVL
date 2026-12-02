import '../../../map/data/models/territory_feature.dart';
import '../../../map/data/models/viewport_bounds.dart';

class TerritoryAffectedItem {
  final String ownerId;
  final double areaLostM2;

  const TerritoryAffectedItem({
    required this.ownerId,
    required this.areaLostM2,
  });

  factory TerritoryAffectedItem.fromJson(Map<String, dynamic> json) {
    return TerritoryAffectedItem(
      ownerId: json['owner_id'] as String? ?? '',
      areaLostM2: (json['area_lost_m2'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'owner_id': ownerId,
      'area_lost_m2': areaLostM2,
    };
  }
}

class ActivityClaimItem {
  final String claimId;
  final int loopIndex;
  final String status;
  final double areaM2;
  final String? rejectReason;

  const ActivityClaimItem({
    required this.claimId,
    required this.loopIndex,
    required this.status,
    required this.areaM2,
    this.rejectReason,
  });

  factory ActivityClaimItem.fromJson(Map<String, dynamic> json) {
    return ActivityClaimItem(
      claimId: json['claim_id'] as String? ?? '',
      loopIndex: (json['loop_index'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? '',
      areaM2: (json['area_m2'] as num?)?.toDouble() ?? 0.0,
      rejectReason: json['reject_reason'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'claim_id': claimId,
      'loop_index': loopIndex,
      'status': status,
      'area_m2': areaM2,
      if (rejectReason != null) 'reject_reason': rejectReason,
    };
  }
}

class ActivityResultModel {
  final String activityId;
  final String status;
  final String? result; // 'validated' | 'rejected' | 'flagged' | null
  final String? rejectReason;
  final double areaClaimedM2;
  final List<ActivityClaimItem> claims;
  final List<TerritoryAffectedItem> territoriesAffected;
  final Map<String, dynamic>? territoryDelta;
  final double distanceM;
  final double coveredAreaM2;
  final int segments;
  final List<String> warnings;

  const ActivityResultModel({
    required this.activityId,
    required this.status,
    this.result,
    this.rejectReason,
    this.areaClaimedM2 = 0.0,
    this.claims = const [],
    this.territoriesAffected = const [],
    this.territoryDelta,
    this.distanceM = 0.0,
    this.coveredAreaM2 = 0.0,
    this.segments = 1,
    this.warnings = const [],
  });

  bool get isProcessing => status == 'processing';
  bool get isFinished => status == 'finished';
  bool get isAbandoned => status == 'abandoned';
  bool get isValidated => result == 'validated';
  bool get isRejected => result == 'rejected';
  bool get isFlagged => result == 'flagged';

  /// Extracts TerritoryFeatures from the returned backend territory_delta GeoJSON.
  List<TerritoryFeature> get deltaFeatures {
    if (territoryDelta == null) return const [];
    final featuresRaw = territoryDelta!['features'] as List<dynamic>?;
    if (featuresRaw == null || featuresRaw.isEmpty) return const [];
    return featuresRaw
        .map((f) => TerritoryFeature.fromJson(f as Map<String, dynamic>))
        .toList();
  }

  /// Calculates the bounding box enclosing all claimed territory delta polygons.
  ViewportBounds? get capturedBounds {
    final features = deltaFeatures;
    if (features.isEmpty) return null;
    double? minLng, minLat, maxLng, maxLat;

    void inspect(dynamic item) {
      if (item is List) {
        if (item.length >= 2 && item[0] is num && item[1] is num) {
          final lng = (item[0] as num).toDouble();
          final lat = (item[1] as num).toDouble();
          minLng = minLng == null ? lng : (lng < minLng! ? lng : minLng);
          maxLng = maxLng == null ? lng : (lng > maxLng! ? lng : maxLng);
          minLat = minLat == null ? lat : (lat < minLat! ? lat : minLat);
          maxLat = maxLat == null ? lat : (lat > maxLat! ? lat : maxLat);
        } else {
          for (final sub in item) {
            inspect(sub);
          }
        }
      }
    }

    for (final feat in features) {
      inspect(feat.geometry.coordinates);
    }

    if (minLng != null && minLat != null && maxLng != null && maxLat != null) {
      // Add slight margin around bounding box
      const margin = 0.001;
      return ViewportBounds(
        minLng: minLng! - margin,
        minLat: minLat! - margin,
        maxLng: maxLng! + margin,
        maxLat: maxLat! + margin,
      );
    }
    return null;
  }

  String get humanReadableRejectReason {
    switch (rejectReason) {
      case 'not_closed_loop':
        return "Your path didn't close! Make sure to return within 25 metres of where you started to claim territory.";
      case 'area_too_small':
        return "Loop was too small! Enclose an area of at least 150 m² (about the size of a tennis court) to claim it.";
      case 'loop_too_thin':
        return "Your loop was too narrow. Wide loops claim territory; straight out-and-back street walks do not.";
      case 'path_too_short':
        return "Walk a bit further! Your loop must be at least 50 metres long.";
      case 'too_few_points':
        return "Not enough GPS points recorded. Keep the app open during your walk.";
      case 'area_too_large':
        return "Territory is too large for a single walk (maximum 5 km²).";
      case 'too_complex':
        return "Your route was too complex with too many intersecting loops. Try simpler loops.";
      case 'no_valid_loop':
        return "No valid territory could be created from this path. Try walking a clean circle or square.";
      case 'implausible_speed':
        return "Speed limit exceeded. Vehicle movement cannot claim walking territory.";
      case 'teleport_detected':
        return "GPS signal jumped erratically. Check your device's location accuracy.";
      case 'duplicate_submission':
        return "This exact route has already been claimed.";
      case 'integrity_check_failed':
        return "Device integrity check failed. Mock locations and emulators are not permitted.";
      default:
        return rejectReason ?? "Activity completed, but no territory was granted.";
    }
  }

  List<String> get humanReadableWarnings {
    return warnings.map((w) {
      switch (w) {
        case 'dwell_collapsed':
          return 'Time spent standing still was filtered out.';
        case 'gap_break':
          return 'Part of your route wasn\'t counted because you moved while paused.';
        default:
          return w;
      }
    }).toList();
  }

  factory ActivityResultModel.fromJson(Map<String, dynamic> json) {
    final claimsList = (json['claims'] as List<dynamic>?)
            ?.map((e) => ActivityClaimItem.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    final affectedList = (json['territories_affected'] as List<dynamic>?)
            ?.map((e) => TerritoryAffectedItem.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    final warningsList = (json['warnings'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    return ActivityResultModel(
      activityId: json['activity_id'] as String? ?? '',
      status: json['status'] as String? ?? 'finished',
      result: json['result'] as String?,
      rejectReason: json['reject_reason'] as String?,
      areaClaimedM2: (json['area_claimed_m2'] as num?)?.toDouble() ?? 0.0,
      claims: claimsList,
      territoriesAffected: affectedList,
      territoryDelta: json['territory_delta'] as Map<String, dynamic>?,
      distanceM: (json['distance_m'] as num?)?.toDouble() ?? 0.0,
      coveredAreaM2: (json['covered_area_m2'] as num?)?.toDouble() ?? 0.0,
      segments: (json['segments'] as num?)?.toInt() ?? 1,
      warnings: warningsList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'activity_id': activityId,
      'status': status,
      if (result != null) 'result': result,
      if (rejectReason != null) 'reject_reason': rejectReason,
      'area_claimed_m2': areaClaimedM2,
      'claims': claims.map((c) => c.toJson()).toList(),
      if (territoriesAffected.isNotEmpty)
        'territories_affected':
            territoriesAffected.map((a) => a.toJson()).toList(),
      if (territoryDelta != null) 'territory_delta': territoryDelta,
      'distance_m': distanceM,
      'covered_area_m2': coveredAreaM2,
      'segments': segments,
      if (warnings.isNotEmpty) 'warnings': warnings,
    };
  }
}
