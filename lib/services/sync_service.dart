import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_database/firebase_database.dart';
import '../core/app_constants.dart';
import 'database_helper.dart';

class SyncService {
  final _dbHelper = DatabaseHelper.instance;
  final _rtdb = FirebaseDatabase.instance.ref();

  Future<bool> hasInternet() async {
    final results = await Connectivity().checkConnectivity();
    return !results.contains(ConnectivityResult.none);
  }

  Future<int> syncPendingData() async {
    if (!await hasInternet()) return 0;

    final db = await _dbHelper.database;
    int syncedCount = 0;

    // 1. Sync batches yang belum tersinkron (is_synced = 0)
    final pendingBatches = await db.query('batches', where: 'is_synced = ?', whereArgs: [0]);
    for (final row in pendingBatches) {
      final id = row['id'] as String;
      await _rtdb
          .child('kumbungs/${AppConstants.defaultKumbungId}/batches/$id')
          .set(row);
      await db.update('batches', {'is_synced': 1}, where: 'id = ?', whereArgs: [id]);
      syncedCount++;
    }

    // 2. Sync harvests yang belum tersinkron (is_synced = 0)
    final pendingHarvests = await db.query('harvests', where: 'is_synced = ?', whereArgs: [0]);
    for (final row in pendingHarvests) {
      final id = row['id'] as String;
      await _rtdb
          .child('kumbungs/${AppConstants.defaultKumbungId}/harvests/$id')
          .set(row);
      await db.update('harvests', {'is_synced': 1}, whereArgs: [id]);
      syncedCount++;
    }

    return syncedCount;
  }
}