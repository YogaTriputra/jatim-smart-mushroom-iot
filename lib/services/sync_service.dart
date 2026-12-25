import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:sqflite/sqflite.dart';

import '../core/app_constants.dart';
import '../models/batch_model.dart';
import '../models/harvest_model.dart';
import 'database_helper.dart';

class SyncService {
  final _dbHelper = DatabaseHelper.instance;
  final _rtdb = FirebaseDatabase.instance.ref();

  DatabaseReference _cloudRef(String tableName, [String? id]) {
    final base = _rtdb.child('kumbungs/${AppConstants.defaultKumbungId}/$tableName');
    return id == null ? base : base.child(id);
  }

  Future<bool> hasInternet() async {
    final results = await Connectivity().checkConnectivity();
    return !results.contains(ConnectivityResult.none);
  }

  Future<int> syncPendingData() async {
    if (!await hasInternet()) return 0;

    final db = await _dbHelper.database;
    int syncedCount = 0;

    // 1. PUSH batches yang belum tersinkron (is_synced = 0)
    final pendingBatches = await db.query(
      'batches',
      where: 'is_synced = ?',
      whereArgs: [0],
    );
    for (final row in pendingBatches) {
      final id = row['id'] as String;
      await _cloudRef('batches', id).set({...row, 'is_synced': 1});
      await db.update(
        'batches',
        {'is_synced': 1},
        where: 'id = ?',
        whereArgs: [id],
      );
      syncedCount++;
    }

    // 2. PUSH harvests yang belum tersinkron (is_synced = 0)
    final pendingHarvests = await db.query(
      'harvests',
      where: 'is_synced = ?',
      whereArgs: [0],
    );
    for (final row in pendingHarvests) {
      final id = row['id'] as String;
      await _cloudRef('harvests', id).set({...row, 'is_synced': 1});
      await db.update(
        'harvests',
        {'is_synced': 1},
        where: 'id = ?',
        whereArgs: [id],
      );
      syncedCount++;
    }

    // 3. PULL perubahan terbaru dari Firebase ke SQLite
    syncedCount += await _pullTable(db, 'batches');
    syncedCount += await _pullTable(db, 'harvests');

    return syncedCount;
  }

  Future<void> pushBatchToCloud(BatchModel batch) async {
    await _cloudRef('batches', batch.id).set({...batch.toMap(), 'is_synced': 1});
  }

  Future<void> pushHarvestToCloud(HarvestModel harvest) async {
    await _cloudRef('harvests', harvest.id).set({...harvest.toMap(), 'is_synced': 1});
  }

  Future<void> softDeleteInCloud(
    String tableName,
    String id,
    String updatedAt,
  ) async {
    await _cloudRef(tableName, id).update({
      'is_deleted': 1,
      'is_synced': 1,
      'updated_at': updatedAt,
    });
  }

  Future<List<BatchModel>> fetchBatchesFromCloud() async {
    final snap = await _cloudRef('batches').get();
    final raw = snap.value as Map<dynamic, dynamic>?;
    if (raw == null) return [];

    final list = <BatchModel>[];
    for (final entry in raw.entries) {
      final map = Map<String, dynamic>.from(entry.value as Map);
      map['id'] = (map['id'] ?? entry.key) as String;
      map['is_synced'] = 1;
      final batch = BatchModel.fromMap(map);
      if (batch.isDeleted == 0) list.add(batch);
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<List<HarvestModel>> fetchHarvestsFromCloud() async {
    final snap = await _cloudRef('harvests').get();
    final raw = snap.value as Map<dynamic, dynamic>?;
    if (raw == null) return [];

    final list = <HarvestModel>[];
    for (final entry in raw.entries) {
      final map = Map<String, dynamic>.from(entry.value as Map);
      map['id'] = (map['id'] ?? entry.key) as String;
      map['is_synced'] = 1;
      final harvest = HarvestModel.fromMap(map);
      if (harvest.isDeleted == 0) list.add(harvest);
    }
    list.sort((a, b) => b.harvestDate.compareTo(a.harvestDate));
    return list;
  }

  Future<int> _pullTable(Database db, String tableName) async {
    final snap = await _cloudRef(tableName).get();
    final raw = snap.value as Map<dynamic, dynamic>?;
    if (raw == null) return 0;

    int pulled = 0;
    for (final entry in raw.entries) {
      final cloudRow = Map<String, dynamic>.from(entry.value as Map);
      final id = (cloudRow['id'] ?? entry.key) as String;
      final cloudUpdated = (cloudRow['updated_at'] as String?) ?? '';

      final localRows = await db.query(
        tableName,
        where: 'id = ?',
        whereArgs: [id],
      );
      final localUpdated = localRows.isNotEmpty
          ? (localRows.first['updated_at'] as String? ?? '')
          : '';

      if (localRows.isEmpty || cloudUpdated.compareTo(localUpdated) > 0) {
        cloudRow['id'] = id;
        cloudRow['is_synced'] = 1;
        await db.insert(
          tableName,
          cloudRow,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        pulled++;
      }
    }
    return pulled;
  }
}
