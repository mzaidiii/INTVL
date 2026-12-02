import 'dart:async';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../../domain/entities/activity.dart';
import '../models/activity_point_model.dart';

abstract class ActivityLocalDataSource {
  Future<void> saveActiveActivity(Activity activity);
  Future<void> updateActivityProgress({
    required String activityId,
    int? currentSeq,
    int? lastAckSeq,
    double? totalDistanceM,
    DateTime? lastPointAt,
    ActivityStatus? status,
    String? finishIdempotencyKey,
    String? abandonIdempotencyKey,
  });
  Future<Activity?> getActiveActivity();
  Future<void> clearActiveActivity(String activityId);

  Future<void> insertPoint(String activityId, ActivityPointModel point);
  Future<void> insertPoints(String activityId, List<ActivityPointModel> points);
  Future<List<ActivityPointModel>> getPendingPoints(
    String activityId, {
    int limit = 500,
  });
  Future<List<ActivityPointModel>> getPointsFromSeq(
    String activityId,
    int fromSeq,
  );
  Future<List<ActivityPointModel>> getAllPoints(String activityId);
  Future<void> markPointsAcknowledged(String activityId, int upToSeq);
  Future<int> getPointCount(String activityId);
}

class ActivityLocalDataSourceImpl implements ActivityLocalDataSource {
  Database? _db;

  ActivityLocalDataSourceImpl([Database? db]) : _db = db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final dbPath = p.join(databasesPath, 'intvl_activity.db');

    return await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE active_activity (
            activity_id TEXT PRIMARY KEY,
            activity_type TEXT NOT NULL,
            status TEXT NOT NULL,
            started_at TEXT NOT NULL,
            last_point_at TEXT,
            current_seq INTEGER NOT NULL DEFAULT 0,
            last_ack_seq INTEGER NOT NULL DEFAULT 0,
            total_distance_m REAL NOT NULL DEFAULT 0.0,
            integrity_nonce TEXT,
            start_idempotency_key TEXT,
            finish_idempotency_key TEXT,
            abandon_idempotency_key TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE activity_points (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            activity_id TEXT NOT NULL,
            seq INTEGER NOT NULL,
            lat REAL NOT NULL,
            lng REAL NOT NULL,
            ts TEXT NOT NULL,
            accuracy_m REAL,
            is_acknowledged INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute(
          'CREATE INDEX idx_activity_points_act_seq ON activity_points(activity_id, seq)',
        );
        await db.execute(
          'CREATE INDEX idx_activity_points_ack ON activity_points(activity_id, is_acknowledged)',
        );
      },
    );
  }

  @override
  Future<void> saveActiveActivity(Activity activity) async {
    final db = await database;
    await db.insert(
      'active_activity',
      {
        'activity_id': activity.activityId,
        'activity_type': activity.activityType.name,
        'status': activity.status.name,
        'started_at': activity.startedAt.toUtc().toIso8601String(),
        'last_point_at': activity.lastPointAt?.toUtc().toIso8601String(),
        'current_seq': activity.currentSeq,
        'last_ack_seq': activity.lastAckSeq,
        'total_distance_m': activity.totalDistanceM,
        'integrity_nonce': activity.integrityNonce,
        'start_idempotency_key': activity.startIdempotencyKey,
        'finish_idempotency_key': activity.finishIdempotencyKey,
        'abandon_idempotency_key': activity.abandonIdempotencyKey,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> updateActivityProgress({
    required String activityId,
    int? currentSeq,
    int? lastAckSeq,
    double? totalDistanceM,
    DateTime? lastPointAt,
    ActivityStatus? status,
    String? finishIdempotencyKey,
    String? abandonIdempotencyKey,
  }) async {
    final db = await database;
    final updates = <String, dynamic>{};
    if (currentSeq != null) updates['current_seq'] = currentSeq;
    if (lastAckSeq != null) updates['last_ack_seq'] = lastAckSeq;
    if (totalDistanceM != null) updates['total_distance_m'] = totalDistanceM;
    if (lastPointAt != null) {
      updates['last_point_at'] = lastPointAt.toUtc().toIso8601String();
    }
    if (status != null) updates['status'] = status.name;
    if (finishIdempotencyKey != null) {
      updates['finish_idempotency_key'] = finishIdempotencyKey;
    }
    if (abandonIdempotencyKey != null) {
      updates['abandon_idempotency_key'] = abandonIdempotencyKey;
    }

    if (updates.isNotEmpty) {
      await db.update(
        'active_activity',
        updates,
        where: 'activity_id = ?',
        whereArgs: [activityId],
      );
    }
  }

  @override
  Future<Activity?> getActiveActivity() async {
    final db = await database;
    final results = await db.query(
      'active_activity',
      limit: 1,
    );
    if (results.isEmpty) return null;

    final row = results.first;
    return Activity(
      activityId: row['activity_id'] as String,
      activityType: ActivityType.fromString(row['activity_type'] as String),
      status: ActivityStatus.values.firstWhere(
        (s) => s.name == row['status'],
        orElse: () => ActivityStatus.active,
      ),
      startedAt: DateTime.parse(row['started_at'] as String),
      lastPointAt: row['last_point_at'] != null
          ? DateTime.parse(row['last_point_at'] as String)
          : null,
      currentSeq: (row['current_seq'] as num).toInt(),
      lastAckSeq: (row['last_ack_seq'] as num).toInt(),
      totalDistanceM: (row['total_distance_m'] as num).toDouble(),
      integrityNonce: row['integrity_nonce'] as String?,
      startIdempotencyKey: row['start_idempotency_key'] as String?,
      finishIdempotencyKey: row['finish_idempotency_key'] as String?,
      abandonIdempotencyKey: row['abandon_idempotency_key'] as String?,
    );
  }

  @override
  Future<void> clearActiveActivity(String activityId) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(
        'active_activity',
        where: 'activity_id = ?',
        whereArgs: [activityId],
      );
      await txn.delete(
        'activity_points',
        where: 'activity_id = ?',
        whereArgs: [activityId],
      );
    });
  }

  @override
  Future<void> insertPoint(String activityId, ActivityPointModel point) async {
    final db = await database;
    await db.insert('activity_points', {
      'activity_id': activityId,
      'seq': point.seq,
      'lat': point.lat,
      'lng': point.lng,
      'ts': point.ts.toUtc().toIso8601String(),
      'accuracy_m': point.accuracyM,
      'is_acknowledged': 0,
    });
  }

  @override
  Future<void> insertPoints(
    String activityId,
    List<ActivityPointModel> points,
  ) async {
    final db = await database;
    final batch = db.batch();
    for (final point in points) {
      batch.insert('activity_points', {
        'activity_id': activityId,
        'seq': point.seq,
        'lat': point.lat,
        'lng': point.lng,
        'ts': point.ts.toUtc().toIso8601String(),
        'accuracy_m': point.accuracyM,
        'is_acknowledged': 0,
      });
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<List<ActivityPointModel>> getPendingPoints(
    String activityId, {
    int limit = 500,
  }) async {
    final db = await database;
    final results = await db.query(
      'activity_points',
      where: 'activity_id = ? AND is_acknowledged = 0',
      whereArgs: [activityId],
      orderBy: 'seq ASC',
      limit: limit,
    );

    return results
        .map((row) => ActivityPointModel(
              seq: (row['seq'] as num).toInt(),
              lat: (row['lat'] as num).toDouble(),
              lng: (row['lng'] as num).toDouble(),
              ts: DateTime.parse(row['ts'] as String),
              accuracyM: (row['accuracy_m'] as num?)?.toDouble(),
            ))
        .toList();
  }

  @override
  Future<List<ActivityPointModel>> getPointsFromSeq(
    String activityId,
    int fromSeq,
  ) async {
    final db = await database;
    final results = await db.query(
      'activity_points',
      where: 'activity_id = ? AND seq >= ?',
      whereArgs: [activityId, fromSeq],
      orderBy: 'seq ASC',
      limit: 500,
    );

    return results
        .map((row) => ActivityPointModel(
              seq: (row['seq'] as num).toInt(),
              lat: (row['lat'] as num).toDouble(),
              lng: (row['lng'] as num).toDouble(),
              ts: DateTime.parse(row['ts'] as String),
              accuracyM: (row['accuracy_m'] as num?)?.toDouble(),
            ))
        .toList();
  }

  @override
  Future<List<ActivityPointModel>> getAllPoints(String activityId) async {
    final db = await database;
    final results = await db.query(
      'activity_points',
      where: 'activity_id = ?',
      whereArgs: [activityId],
      orderBy: 'seq ASC',
    );

    return results
        .map((row) => ActivityPointModel(
              seq: (row['seq'] as num).toInt(),
              lat: (row['lat'] as num).toDouble(),
              lng: (row['lng'] as num).toDouble(),
              ts: DateTime.parse(row['ts'] as String),
              accuracyM: (row['accuracy_m'] as num?)?.toDouble(),
            ))
        .toList();
  }

  @override
  Future<void> markPointsAcknowledged(String activityId, int upToSeq) async {
    final db = await database;
    await db.update(
      'activity_points',
      {'is_acknowledged': 1},
      where: 'activity_id = ? AND seq <= ?',
      whereArgs: [activityId, upToSeq],
    );
  }

  @override
  Future<int> getPointCount(String activityId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM activity_points WHERE activity_id = ?',
      [activityId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }
}

class InMemoryActivityLocalDataSource implements ActivityLocalDataSource {
  Activity? _activeActivity;
  final List<ActivityPointModel> _points = [];
  int _lastAckSeq = 0;

  @override
  Future<void> saveActiveActivity(Activity activity) async {
    _activeActivity = activity;
    _lastAckSeq = activity.lastAckSeq;
  }

  @override
  Future<void> updateActivityProgress({
    required String activityId,
    int? currentSeq,
    int? lastAckSeq,
    double? totalDistanceM,
    DateTime? lastPointAt,
    ActivityStatus? status,
    String? finishIdempotencyKey,
    String? abandonIdempotencyKey,
  }) async {
    if (_activeActivity != null && _activeActivity!.activityId == activityId) {
      if (lastAckSeq != null) _lastAckSeq = lastAckSeq;
      _activeActivity = _activeActivity!.copyWith(
        currentSeq: currentSeq,
        lastAckSeq: lastAckSeq,
        totalDistanceM: totalDistanceM,
        lastPointAt: lastPointAt,
        status: status,
        finishIdempotencyKey: finishIdempotencyKey,
        abandonIdempotencyKey: abandonIdempotencyKey,
      );
    }
  }

  @override
  Future<Activity?> getActiveActivity() async => _activeActivity;

  @override
  Future<void> clearActiveActivity(String activityId) async {
    if (_activeActivity?.activityId == activityId) {
      _activeActivity = null;
    }
    _points.clear();
    _lastAckSeq = 0;
  }

  @override
  Future<void> insertPoint(String activityId, ActivityPointModel point) async {
    _points.add(point);
  }

  @override
  Future<void> insertPoints(
    String activityId,
    List<ActivityPointModel> points,
  ) async {
    _points.addAll(points);
  }

  @override
  Future<List<ActivityPointModel>> getPendingPoints(
    String activityId, {
    int limit = 500,
  }) async {
    return _points.where((p) => p.seq > _lastAckSeq).take(limit).toList();
  }

  @override
  Future<List<ActivityPointModel>> getPointsFromSeq(
    String activityId,
    int fromSeq,
  ) async {
    return _points.where((p) => p.seq >= fromSeq).take(500).toList();
  }

  @override
  Future<List<ActivityPointModel>> getAllPoints(String activityId) async {
    return List.unmodifiable(_points);
  }

  @override
  Future<void> markPointsAcknowledged(String activityId, int upToSeq) async {
    _lastAckSeq = upToSeq;
    if (_activeActivity != null) {
      _activeActivity = _activeActivity!.copyWith(lastAckSeq: upToSeq);
    }
  }

  @override
  Future<int> getPointCount(String activityId) async => _points.length;
}
