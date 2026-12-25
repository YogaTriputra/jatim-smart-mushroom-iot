import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../core/app_constants.dart';
import '../models/batch_model.dart';
import '../models/harvest_model.dart';
import '../services/database_helper.dart';
import '../services/sync_service.dart';

class BudidayaProvider extends ChangeNotifier {
  final _db = DatabaseHelper.instance;
  final _syncService = SyncService();
  final _uuid = const Uuid();

  List<BatchModel> _batches = [];
  List<HarvestModel> _harvests = [];
  final List<({String table, String id, String updatedAt})> _pendingWebDeletes = [];
  bool _isLoading = false;
  bool _isSyncing = false;
  StreamSubscription<List<ConnectivityResult>>? _connSub;

  List<BatchModel> get batches => _batches;
  List<HarvestModel> get harvests => _harvests;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;

  double get totalHarvestKg =>
      _harvests.fold(0.0, (sum, item) => sum + item.weightKg);

  Future<void> loadAll() async {
    _isLoading = true;
    notifyListeners();

    if (kIsWeb) {
      try {
        if (await _syncService.hasInternet()) {
          final cloudBatches = await _syncService.fetchBatchesFromCloud();
          final cloudHarvests = await _syncService.fetchHarvestsFromCloud();
          final unsyncedBatches = _batches.where((b) => b.isSynced == 0).toList();
          final unsyncedHarvests = _harvests.where((h) => h.isSynced == 0).toList();

          _batches = [
            ...unsyncedBatches,
            ...cloudBatches.where((cb) => !unsyncedBatches.any((ub) => ub.id == cb.id)),
          ];
          _harvests = [
            ...unsyncedHarvests,
            ...cloudHarvests.where((ch) => !unsyncedHarvests.any((uh) => uh.id == ch.id)),
          ];
        }
      } catch (_) {
        // Tetap tampilkan data memori saat offline / sebelum login Firebase
      } finally {
        _isLoading = false;
        notifyListeners();
      }
      return;
    }

    _batches = await _db.getActiveBatches();
    _harvests = await _db.getActiveHarvests();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> addBatch({
    required String batchName,
    required int baglogCount,
    required String inoculationDate,
    required String estimatedHarvestDate,
    String growthStatus = 'Inokulasi',
    int growthProgress = 10,
    String? notes,
  }) async {
    final now = DateTime.now().toIso8601String();
    final batch = BatchModel(
      id: _uuid.v4(),
      kumbungId: AppConstants.defaultKumbungId,
      batchName: batchName,
      baglogCount: baglogCount,
      inoculationDate: inoculationDate,
      estimatedHarvestDate: estimatedHarvestDate,
      growthStatus: growthStatus,
      growthProgress: growthProgress,
      notes: notes,
      createdAt: now,
      updatedAt: now,
    );
    if (kIsWeb) {
      var savedBatch = batch;
      try {
        if (await _syncService.hasInternet()) {
          await _syncService
              .pushBatchToCloud(batch)
              .timeout(const Duration(seconds: 5));
          savedBatch = batch.copyWith(isSynced: 1);
        }
      } catch (_) {}
      _batches = [savedBatch, ..._batches];
      notifyListeners();
      return;
    }
    await _db.insertBatch(batch);
    await loadAll();
  }

  void startAutoSync() {
    if (kIsWeb || _connSub != null) return;
    _connSub = Connectivity().onConnectivityChanged.listen((results) async {
      if (!results.contains(ConnectivityResult.none)) {
        try {
          await syncNow();
        } catch (_) {
          // Abaikan error auto-sync di latar belakang (mis. belum login / RTDB rules)
        }
      }
    });
  }

  Future<void> updateBatchPhase(
    BatchModel batch, {
    required String growthStatus,
    required int growthProgress,
  }) async {
    final updated = batch.copyWith(
      growthStatus: growthStatus,
      growthProgress: growthProgress,
      isSynced: 0,
      updatedAt: DateTime.now().toIso8601String(),
    );
    if (kIsWeb) {
      var savedBatch = updated;
      try {
        if (await _syncService.hasInternet()) {
          await _syncService
              .pushBatchToCloud(updated)
              .timeout(const Duration(seconds: 5));
          savedBatch = updated.copyWith(isSynced: 1);
        }
      } catch (_) {}
      _batches = _batches.map((b) => b.id == batch.id ? savedBatch : b).toList();
      notifyListeners();
      return;
    }
    await _db.updateBatch(updated);
    await loadAll();
  }

  Future<void> deleteBatch(String id) async {
    final now = DateTime.now().toIso8601String();
    if (kIsWeb) {
      _batches = _batches.where((b) => b.id != id).toList();
      try {
        if (await _syncService.hasInternet()) {
          await _syncService.softDeleteInCloud('batches', id, now);
        } else {
          _pendingWebDeletes.add((table: 'batches', id: id, updatedAt: now));
        }
      } catch (_) {
        _pendingWebDeletes.add((table: 'batches', id: id, updatedAt: now));
      }
      notifyListeners();
      return;
    }
    await _db.softDeleteBatch(id, now);
    await loadAll();
  }

  Future<void> deleteHarvest(String id) async {
    final now = DateTime.now().toIso8601String();
    if (kIsWeb) {
      _harvests = _harvests.where((h) => h.id != id).toList();
      try {
        if (await _syncService.hasInternet()) {
          await _syncService.softDeleteInCloud('harvests', id, now);
        } else {
          _pendingWebDeletes.add((table: 'harvests', id: id, updatedAt: now));
        }
      } catch (_) {
        _pendingWebDeletes.add((table: 'harvests', id: id, updatedAt: now));
      }
      notifyListeners();
      return;
    }
    await _db.softDeleteHarvest(id, now);
    await loadAll();
  }

  Future<void> addHarvest({
    required String batchId,
    required String harvestDate,
    required double weightKg,
    required String qualityGrade,
    String? photoPath,
    String? notes,
  }) async {
    final now = DateTime.now().toIso8601String();
    final harvest = HarvestModel(
      id: _uuid.v4(),
      batchId: batchId,
      harvestDate: harvestDate,
      weightKg: weightKg,
      qualityGrade: qualityGrade,
      photoPath: photoPath,
      notes: notes,
      createdAt: now,
      updatedAt: now,
    );
    if (kIsWeb) {
      var savedHarvest = harvest;
      try {
        if (await _syncService.hasInternet()) {
          await _syncService
              .pushHarvestToCloud(harvest)
              .timeout(const Duration(seconds: 5));
          savedHarvest = HarvestModel(
            id: harvest.id,
            batchId: harvest.batchId,
            harvestDate: harvest.harvestDate,
            weightKg: harvest.weightKg,
            qualityGrade: harvest.qualityGrade,
            qcStatus: harvest.qcStatus,
            photoPath: harvest.photoPath,
            notes: harvest.notes,
            isSynced: 1,
            isDeleted: harvest.isDeleted,
            createdAt: harvest.createdAt,
            updatedAt: harvest.updatedAt,
          );
        }
      } catch (_) {}
      _harvests = [savedHarvest, ..._harvests];
      notifyListeners();
      return;
    }
    await _db.insertHarvest(harvest);
    await loadAll();
  }

  Future<int> syncNow() async {
    if (_isSyncing) return 0;
    _isSyncing = true;
    notifyListeners();

    try {
      if (kIsWeb) {
        if (!await _syncService.hasInternet()) return 0;
        int count = 0;

        for (final del in List.of(_pendingWebDeletes)) {
          await _syncService.softDeleteInCloud(del.table, del.id, del.updatedAt);
          _pendingWebDeletes.remove(del);
          count++;
        }

        for (var i = 0; i < _batches.length; i++) {
          if (_batches[i].isSynced == 0) {
            await _syncService.pushBatchToCloud(_batches[i]);
            _batches[i] = _batches[i].copyWith(isSynced: 1);
            count++;
          }
        }

        for (var i = 0; i < _harvests.length; i++) {
          if (_harvests[i].isSynced == 0) {
            await _syncService.pushHarvestToCloud(_harvests[i]);
            final h = _harvests[i];
            _harvests[i] = HarvestModel(
              id: h.id,
              batchId: h.batchId,
              harvestDate: h.harvestDate,
              weightKg: h.weightKg,
              qualityGrade: h.qualityGrade,
              qcStatus: h.qcStatus,
              photoPath: h.photoPath,
              notes: h.notes,
              isSynced: 1,
              isDeleted: h.isDeleted,
              createdAt: h.createdAt,
              updatedAt: h.updatedAt,
            );
            count++;
          }
        }

        final cloudBatches = await _syncService.fetchBatchesFromCloud();
        final cloudHarvests = await _syncService.fetchHarvestsFromCloud();
        final newBatches = cloudBatches
            .where((cb) => !_batches.any((lb) => lb.id == cb.id))
            .length;
        final newHarvests = cloudHarvests
            .where((ch) => !_harvests.any((lh) => lh.id == ch.id))
            .length;
        _batches = cloudBatches;
        _harvests = cloudHarvests;

        return count + newBatches + newHarvests;
      }

      final count = await _syncService.syncPendingData();
      await loadAll();
      return count;
    } catch (_) {
      return 0;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _connSub?.cancel();
    super.dispose();
  }
}
