import 'dart:io';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/batch_model.dart';
import '../models/harvest_model.dart';
import '../providers/budidaya_provider.dart';

class BudidayaScreen extends StatefulWidget {
  const BudidayaScreen({super.key});

  @override
  State<BudidayaScreen> createState() => _BudidayaScreenState();
}

class _BudidayaScreenState extends State<BudidayaScreen> {
  static const List<(String, int)> _phases = [
    ('Inokulasi', 20),
    ('Inkubasi Miselium', 50),
    ('Fase Pinhead', 80),
    ('Siap Panen', 100),
  ];

  int _selectedSubTab = 0; // 0 = Batch Baglog, 1 = Panen

  Future<bool> _confirmDelete(String title, String message) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: Text(message, style: const TextStyle(fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onPrimary,
              elevation: 0,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  void _showEditPhaseSheet(BatchModel batch, BudidayaProvider provider) {
    String status = batch.growthStatus;
    int progress = batch.growthProgress;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ubah Fase — ${batch.batchName}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _phases.any((p) => p.$1 == status) ? status : _phases.first.$1,
                decoration: const InputDecoration(
                  labelText: 'Fase Pertumbuhan',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: _phases
                    .map(
                      (p) => DropdownMenuItem(
                        value: p.$1,
                        child: Text('${p.$1} (${p.$2}%)'),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val == null) return;
                  final matched = _phases.firstWhere((p) => p.$1 == val);
                  setSheetState(() {
                    status = matched.$1;
                    progress = matched.$2;
                  });
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          setSheetState(() => isSaving = true);
                          await provider.updateBatchPhase(
                            batch,
                            growthStatus: status,
                            growthProgress: progress,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    elevation: 0,
                  ),
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.onPrimary,
                          ),
                        )
                      : const Text('Simpan Perubahan Fase'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddBatchSheet(BudidayaProvider provider) {
    final nameCtrl = TextEditingController();
    final countCtrl = TextEditingController(text: '500');
    final notesCtrl = TextEditingController();
    String status = 'Inokulasi';
    int progress = 20;
    String? nameError;
    String? countError;
    bool isSaving = false;

    final now = DateTime.now();
    final inocDate = now.toIso8601String().split('T').first;
    final estDate = now.add(const Duration(days: 30)).toIso8601String().split('T').first;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tambah Batch Baglog',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  onChanged: (_) {
                    if (nameError != null) setSheetState(() => nameError = null);
                  },
                  decoration: InputDecoration(
                    labelText: 'Nama Batch (misal: Batch Maret A)',
                    errorText: nameError,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: countCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) {
                    if (countError != null) setSheetState(() => countError = null);
                  },
                  decoration: InputDecoration(
                    labelText: 'Jumlah Baglog',
                    errorText: countError,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(
                    labelText: 'Fase Pertumbuhan',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Inokulasi', child: Text('Inokulasi (20%)')),
                    DropdownMenuItem(value: 'Inkubasi Miselium', child: Text('Inkubasi Miselium (50%)')),
                    DropdownMenuItem(value: 'Fase Pinhead', child: Text('Fase Pinhead (80%)')),
                    DropdownMenuItem(value: 'Siap Panen', child: Text('Siap Panen (100%)')),
                  ],
                  onChanged: (val) {
                    if (val == null) return;
                    setSheetState(() {
                      status = val;
                      if (val == 'Inokulasi') progress = 20;
                      if (val == 'Inkubasi Miselium') progress = 50;
                      if (val == 'Fase Pinhead') progress = 80;
                      if (val == 'Siap Panen') progress = 100;
                    });
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: isSaving
                        ? null
                        : () async {
                            final name = nameCtrl.text.trim();
                            final count = int.tryParse(countCtrl.text.trim()) ?? 0;
                            if (name.isEmpty || count <= 0) {
                              setSheetState(() {
                                nameError = name.isEmpty ? 'Nama batch wajib diisi' : null;
                                countError = count <= 0 ? 'Jumlah baglog harus > 0' : null;
                              });
                              return;
                            }

                            setSheetState(() => isSaving = true);
                            await provider.addBatch(
                              batchName: name,
                              baglogCount: count,
                              inoculationDate: inocDate,
                              estimatedHarvestDate: estDate,
                              growthStatus: status,
                              growthProgress: progress,
                              notes: notesCtrl.text.trim().isEmpty
                                  ? null
                                  : notesCtrl.text.trim(),
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      elevation: 0,
                    ),
                    child: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onPrimary,
                            ),
                          )
                        : Text(
                            kIsWeb ? 'Simpan Batch' : 'Simpan ke Lokal (SQLite)',
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAddHarvestSheet(BudidayaProvider provider) {
    if (provider.batches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan minimal 1 Batch Baglog terlebih dahulu')),
      );
      return;
    }

    String selectedBatchId = provider.batches.first.id;
    final weightCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String grade = 'A';
    String? photoPath;
    String? weightError;
    bool isSaving = false;
    final picker = ImagePicker();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Catat Hasil Panen',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: selectedBatchId,
                  decoration: const InputDecoration(
                    labelText: 'Pilih Batch Baglog',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: provider.batches
                      .map((b) => DropdownMenuItem(value: b.id, child: Text(b.batchName)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setSheetState(() => selectedBatchId = val);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (_) {
                          if (weightError != null) setSheetState(() => weightError = null);
                        },
                        decoration: InputDecoration(
                          labelText: 'Bobot (kg)',
                          errorText: weightError,
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: grade,
                        decoration: const InputDecoration(
                          labelText: 'Grade',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'A', child: Text('Grade A')),
                          DropdownMenuItem(value: 'B', child: Text('Grade B')),
                          DropdownMenuItem(value: 'C', child: Text('Grade C')),
                        ],
                        onChanged: (val) {
                          if (val != null) setSheetState(() => grade = val);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await picker.pickImage(source: ImageSource.camera);
                          if (picked != null) setSheetState(() => photoPath = picked.path);
                        },
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Kamera', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await picker.pickImage(source: ImageSource.gallery);
                          if (picked != null) setSheetState(() => photoPath = picked.path);
                        },
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('Galeri', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                  ],
                ),
                if (photoPath != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Foto dipilih: ${photoPath!.split(RegExp(r'[/\\]')).last}',
                    style: const TextStyle(fontSize: 11, color: AppColors.success),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Catatan panen (opsional)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: isSaving
                        ? null
                        : () async {
                            final weight =
                                double.tryParse(weightCtrl.text.replaceAll(',', '.')) ?? 0;
                            if (weight <= 0) {
                              setSheetState(() {
                                weightError = 'Masukkan bobot > 0 kg';
                              });
                              return;
                            }

                            setSheetState(() => isSaving = true);
                            await provider.addHarvest(
                              batchId: selectedBatchId,
                              harvestDate: DateTime.now().toIso8601String().split('T').first,
                              weightKg: weight,
                              qualityGrade: grade,
                              photoPath: photoPath,
                              notes: notesCtrl.text.trim().isEmpty
                                  ? null
                                  : notesCtrl.text.trim(),
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      elevation: 0,
                    ),
                    child: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onPrimary,
                            ),
                          )
                        : const Text('Simpan Panen'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BudidayaProvider>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(provider),
            Expanded(
              child: provider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _selectedSubTab == 0
                      ? _buildBatchList(provider)
                      : _buildHarvestView(provider),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _selectedSubTab == 0
            ? _showAddBatchSheet(provider)
            : _showAddHarvestSheet(provider),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        icon: const Icon(Icons.add),
        label: Text(_selectedSubTab == 0 ? 'Batch Baru' : 'Catat Panen'),
      ),
    );
  }

  Widget _buildHeader(BudidayaProvider provider) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Budidaya & Panen',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    kIsWeb ? 'Sinkronisasi Cloud Firebase' : 'Penyimpanan offline-first SQLite',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
              Row(
                children: [
                  InkWell(
                    onTap: provider.isSyncing
                        ? null
                        : () async {
                            final count = await provider.syncNow();
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  count > 0
                                      ? '$count data berhasil disinkronkan ke Firebase'
                                      : 'Semua data sudah tersinkron atau offline',
                                ),
                              ),
                            );
                          },
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            provider.isSyncing ? Icons.sync : Icons.cloud_upload_outlined,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            provider.isSyncing ? 'Sync...' : 'Sync',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      '${provider.batches.length} Batch',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _subTabButton(
                    label: 'Batch Baglog',
                    active: _selectedSubTab == 0,
                    onTap: () => setState(() => _selectedSubTab = 0),
                  ),
                ),
                Expanded(
                  child: _subTabButton(
                    label: 'Panen & Laporan',
                    active: _selectedSubTab == 1,
                    onTap: () => setState(() => _selectedSubTab = 1),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _subTabButton({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            color: active ? AppColors.onPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildBatchList(BudidayaProvider provider) {
    if (provider.batches.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Belum ada data batch baglog.\nTekan tombol "Batch Baru" untuk mulai mencatat.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 92),
      itemCount: provider.batches.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, index) {
        final batch = provider.batches[index];
        return _batchCard(batch, provider);
      },
    );
  }

  Widget _batchCard(BatchModel batch, BudidayaProvider provider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    batch.batchName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: batch.isSynced == 1 ? AppColors.successBg : AppColors.warningBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    batch.isSynced == 1 ? 'Tersinkron' : 'Lokal',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: batch.isSynced == 1 ? AppColors.success : AppColors.warning,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.primary),
                  tooltip: 'Ubah fase',
                  onPressed: () => _showEditPhaseSheet(batch, provider),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                  tooltip: 'Hapus batch',
                  onPressed: () async {
                    final ok = await _confirmDelete(
                      'Hapus Batch?',
                      'Batch "${batch.batchName}" akan dihapus dari daftar aktif.',
                    );
                    if (ok) await provider.deleteBatch(batch.id);
                  },
                ),
              ],
            ),
            Text(
              '${batch.baglogCount} baglog • Fase: ${batch.growthStatus}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: (batch.growthProgress / 100).clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: AppColors.surfaceSubtle,
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(999),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Inokulasi: ${batch.inoculationDate}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                Text('Est. Panen: ${batch.estimatedHarvestDate}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHarvestView(BudidayaProvider provider) {
    final gradeA = provider.harvests
        .where((h) => h.qualityGrade == 'A')
        .fold(0.0, (s, h) => s + h.weightKg);
    final gradeB = provider.harvests
        .where((h) => h.qualityGrade == 'B')
        .fold(0.0, (s, h) => s + h.weightKg);
    final gradeC = provider.harvests
        .where((h) => h.qualityGrade == 'C')
        .fold(0.0, (s, h) => s + h.weightKg);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 92),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TOTAL TONASE PANEN',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${provider.totalHarvestKg.toStringAsFixed(1)} kg',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${provider.harvests.length} kali panen',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Distribusi Kualitas (kg)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 140,
                  child: BarChart(
                    BarChartData(
                      borderData: FlBorderData(show: false),
                      gridData: const FlGridData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (val, _) {
                              const labels = ['Grade A', 'Grade B', 'Grade C'];
                              return Text(labels[val.toInt()], style: const TextStyle(fontSize: 11));
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        BarChartGroupData(x: 0, barRods: [
                          BarChartRodData(toY: gradeA, color: AppColors.primary, width: 28)
                        ]),
                        BarChartGroupData(x: 1, barRods: [
                          BarChartRodData(toY: gradeB, color: AppColors.warning, width: 28)
                        ]),
                        BarChartGroupData(x: 2, barRods: [
                          BarChartRodData(toY: gradeC, color: AppColors.textMuted, width: 28)
                        ]),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (provider.harvests.isEmpty)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'Belum ada catatan panen. Tekan "Catat Panen" untuk menambahkan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          )
        else
          ...provider.harvests.map((h) => _harvestCard(h, provider)),
      ],
    );
  }

  Widget _harvestCard(HarvestModel h, BudidayaProvider provider) {
    final batchName = provider.batches
        .cast<BatchModel?>()
        .firstWhere((b) => b?.id == h.batchId, orElse: () => null)
        ?.batchName;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            if (h.photoPath != null && !kIsWeb)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  File(h.photoPath!),
                  width: 52,
                  height: 52,
                  fit: BoxFit.cover,
                ),
              )
            else
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.inventory_2_outlined, color: AppColors.primary),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${h.weightKg.toStringAsFixed(1)} kg • Grade ${h.qualityGrade}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  Text(
                    batchName != null ? '$batchName • ${h.harvestDate}' : 'Tanggal: ${h.harvestDate}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  if (h.notes != null)
                    Text(
                      h.notes!,
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: h.isSynced == 1 ? AppColors.successBg : AppColors.warningBg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                h.isSynced == 1 ? 'Tersinkron' : h.qcStatus,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: h.isSynced == 1 ? AppColors.success : AppColors.warning,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
              tooltip: 'Hapus panen',
              onPressed: () async {
                final ok = await _confirmDelete(
                  'Hapus Catatan Panen?',
                  'Data panen ${h.weightKg.toStringAsFixed(1)} kg (${h.harvestDate}) akan dihapus.',
                );
                if (ok) await provider.deleteHarvest(h.id);
              },
            ),
          ],
        ),
      ),
    );
  }
}