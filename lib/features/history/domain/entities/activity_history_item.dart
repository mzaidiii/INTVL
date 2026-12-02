import '../../../activity/domain/entities/activity.dart';

class ActivityHistoryItem {
  final String activityId;
  final ActivityType activityType;
  final String status;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final double distanceM;
  final double coveredAreaM2;
  final double areaClaimedM2;

  const ActivityHistoryItem({
    required this.activityId,
    required this.activityType,
    required this.status,
    required this.startedAt,
    this.finishedAt,
    required this.distanceM,
    required this.coveredAreaM2,
    required this.areaClaimedM2,
  });

  Duration get duration {
    if (finishedAt == null) return Duration.zero;
    return finishedAt!.difference(startedAt);
  }

  String get formattedDuration {
    final d = duration;
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    } else {
      return '${seconds}s';
    }
  }

  String get formattedDistance {
    if (distanceM >= 1000) {
      return '${(distanceM / 1000).toStringAsFixed(2)} km';
    }
    return '${distanceM.toStringAsFixed(0)} m';
  }

  String get formattedAreaClaimed {
    if (areaClaimedM2 >= 10000) {
      return '${(areaClaimedM2 / 10000).toStringAsFixed(2)} ha';
    }
    return '${areaClaimedM2.toStringAsFixed(0)} m²';
  }

  String get formattedCoveredArea {
    if (coveredAreaM2 >= 10000) {
      return '${(coveredAreaM2 / 10000).toStringAsFixed(2)} ha';
    }
    return '${coveredAreaM2.toStringAsFixed(0)} m²';
  }

  bool get hasClaimedArea => areaClaimedM2 > 0;
  bool get isFinished => status.toLowerCase() == 'finished';
  bool get isAbandoned => status.toLowerCase() == 'abandoned';
  bool get isValidatedCapture => isFinished && areaClaimedM2 > 0;
  bool get isPathRecorded => isFinished && areaClaimedM2 <= 0;

  double get distanceKm => distanceM / 1000.0;
  double get areaClaimedHa => areaClaimedM2 / 10000.0;

  double get averageSpeedKmh {
    if (distanceM <= 0 || duration.inSeconds <= 0) return 0.0;
    return (distanceM / duration.inSeconds) * 3.6;
  }

  String get formattedSpeed => '${averageSpeedKmh.toStringAsFixed(1)} km/h';

  String get formattedPace {
    if (distanceM <= 0 || duration.inSeconds <= 0) return "--:-- /km";
    final totalSecondsPerKm = (duration.inSeconds / (distanceM / 1000.0)).round();
    final minutes = totalSecondsPerKm ~/ 60;
    final seconds = totalSecondsPerKm % 60;
    if (minutes > 99) return '>99 min/km';
    return '$minutes\'${seconds.toString().padLeft(2, '0')}" /km';
  }
}
