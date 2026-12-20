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
  bool _isLoading = false;
  bool _isSyncing = false;

  List<BatchModel> get batches => _batches;
  List<HarvestModel> get harvests => _harvests;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;

  double get totalHarvestKg =>
      _harvests.fold(0.0, (sum, item) => sum + item.weightKg);

  Future<void> loadAll() async {
    if (kIsWeb) return;
    _isLoading = true;
    notifyListeners();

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
      _batches = [batch, ..._batches];
      notifyListeners();
      return;
    }
    await _db.insertBatch(batch);
    await loadAll();
  }

  Future<void> deleteBatch(String id) async {
    if (kIsWeb) {
      _batches = _batches.where((b) => b.id != id).toList();
      notifyListeners();
      return;
    }
    await _db.softDeleteBatch(id, DateTime.now().toIso8601String());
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
      _harvests = [harvest, ..._harvests];
      notifyListeners();
      return;
    }
    await _db.insertHarvest(harvest);
    await loadAll();
  }

  Future<int> syncNow() async {
    if (kIsWeb || _isSyncing) return 0;
    _isSyncing = true;
    notifyListeners();

    try {
      final count = await _syncService.syncPendingData();
      await loadAll();
      return count;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }
}
