import 'package:flutter_test/flutter_test.dart';
import 'package:jatim/models/batch_model.dart';
import 'package:jatim/models/harvest_model.dart';
import 'package:jatim/models/iot_models.dart';

void main() {
  group('Database & IoT Model tests', () {
    test('BatchModel.toMap memakai key created_at yang sesuai skema SQLite', () {
      final batch = BatchModel(
        id: 'b-1',
        kumbungId: 'kumbung_a',
        batchName: 'Batch Uji',
        baglogCount: 500,
        inoculationDate: '2026-12-20',
        estimatedHarvestDate: '2027-01-20',
        growthStatus: 'Inokulasi',
        growthProgress: 20,
        createdAt: '2026-12-20T10:00:00.000',
        updatedAt: '2026-12-20T10:00:00.000',
      );

      final map = batch.toMap();
      expect(map.containsKey('created_at'), isTrue);
      expect(map.containsKey('create_at'), isFalse);

      final restored = BatchModel.fromMap(map);
      expect(restored.batchName, 'Batch Uji');
      expect(restored.baglogCount, 500);
      expect(restored.growthProgress, 20);
      expect(restored.createdAt, batch.createdAt);
    });

    test('BatchModel.copyWith memperbarui fase dan status sinkronisasi', () {
      final batch = BatchModel(
        id: 'b-2',
        kumbungId: 'kumbung_a',
        batchName: 'Batch Fase',
        baglogCount: 300,
        inoculationDate: '2026-12-20',
        estimatedHarvestDate: '2027-01-20',
        growthStatus: 'Inokulasi',
        growthProgress: 20,
        isSynced: 1,
        createdAt: '2026-12-20T10:00:00.000',
        updatedAt: '2026-12-20T10:00:00.000',
      );

      final updated = batch.copyWith(
        growthStatus: 'Siap Panen',
        growthProgress: 100,
        isSynced: 0,
        updatedAt: '2026-12-25T10:00:00.000',
      );

      expect(updated.growthStatus, 'Siap Panen');
      expect(updated.growthProgress, 100);
      expect(updated.isSynced, 0);
      expect(updated.createdAt, batch.createdAt);
    });

    test('HarvestModel.toMap dan fromMap konsisten dengan skema SQLite', () {
      final harvest = HarvestModel(
        id: 'h-1',
        batchId: 'b-1',
        harvestDate: '2026-12-25',
        weightKg: 12.5,
        qualityGrade: 'A',
        notes: 'Panen perdana',
        createdAt: '2026-12-25T08:00:00.000',
        updatedAt: '2026-12-25T08:00:00.000',
      );

      final map = harvest.toMap();
      final restored = HarvestModel.fromMap(map);

      expect(restored.id, 'h-1');
      expect(restored.batchId, 'b-1');
      expect(restored.weightKg, 12.5);
      expect(restored.qualityGrade, 'A');
      expect(restored.qcStatus, 'Lokal');
    });

    test('ThresholdsModel.fromMap dan toJson mempertahankan nilai ambang batas', () {
      final thresholds = ThresholdsModel.fromMap({
        'humidity_min': 82,
        'humidity_max': 92,
        'temp_max': 28.0,
      });

      expect(thresholds.humidityMin, 82.0);
      expect(thresholds.humidityMax, 92.0);
      expect(thresholds.tempMax, 28.0);
      expect(thresholds.toJson(), {
        'humidity_min': 82.0,
        'humidity_max': 92.0,
        'temp_max': 28.0,
      });
    });
  });
}
