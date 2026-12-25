import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../providers/iot_provider.dart';

class KontrolScreen extends StatefulWidget {
  const KontrolScreen({super.key});

  @override
  State<KontrolScreen> createState() => _KontrolScreenState();
}

class _KontrolScreenState extends State<KontrolScreen> {
  late TextEditingController _minCtrl;
  late TextEditingController _targetCtrl;
  late TextEditingController _maxCtrl;
  late double _lastSyncedMin;
  late double _lastSyncedMax;
  String? _savedTimeText;

  @override
  void initState() {
    super.initState();
    final thresholds = context.read<IotProvider>().thresholds;
    _lastSyncedMin = thresholds.humidityMin;
    _lastSyncedMax = thresholds.humidityMax;
    _minCtrl = TextEditingController(text: thresholds.humidityMin.toInt().toString());
    _targetCtrl = TextEditingController(
      text: ((thresholds.humidityMin + thresholds.humidityMax) / 2).round().toString(),
    );
    _maxCtrl = TextEditingController(text: thresholds.humidityMax.toInt().toString());
  }

  @override
  void dispose() {
    _minCtrl.dispose();
    _targetCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  bool get _isThresholdValid {
    final min = int.tryParse(_minCtrl.text);
    final target = int.tryParse(_targetCtrl.text);
    final max = int.tryParse(_maxCtrl.text);
    if (min == null || target == null || max == null) return false;
    return 0 <= min && min < target && target < max && max <= 100;
  }

  void _showManualWarningSheet(IotProvider iot) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.warningBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFECD9BF)),
                  ),
                  child: const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Beralih ke Mode Manual?',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Otomatisasi ESP32 akan dijeda sementara. Anda bertanggung jawab penuh menyalakan dan mematikan peralatan.',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• Humidifier dan Fan tidak diaktifkan bersamaan demi proteksi daya.',
                      style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  SizedBox(height: 4),
                  Text('• Perintah manual memerlukan konfirmasi relay ESP32.',
                      style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Batal (Tetap Otomatis)', style: TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      iot.setActuatorMode('manual');
                      Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Ya, Mode Manual', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _saveThresholds(IotProvider iot) {
    if (!_isThresholdValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pastikan 0 ≤ Bawah < Target < Atas ≤ 100')),
      );
      return;
    }

    final minVal = double.parse(_minCtrl.text);
    final maxVal = double.parse(_maxCtrl.text);
    _lastSyncedMin = minVal;
    _lastSyncedMax = maxVal;
    iot.updateThresholds(
      humidityMin: minVal,
      humidityMax: maxVal,
    );
    final now = TimeOfDay.now();
    setState(() {
      _savedTimeText =
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} WIB';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pengaturan ambang batas berhasil disimpan')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final iot = context.watch<IotProvider>();
    if (iot.thresholds.humidityMin != _lastSyncedMin ||
        iot.thresholds.humidityMax != _lastSyncedMax) {
      _lastSyncedMin = iot.thresholds.humidityMin;
      _lastSyncedMax = iot.thresholds.humidityMax;
      _minCtrl.text = _lastSyncedMin.toInt().toString();
      _maxCtrl.text = _lastSyncedMax.toInt().toString();
      _targetCtrl.text = ((_lastSyncedMin + _lastSyncedMax) / 2).round().toString();
    }
    final isAuto = iot.actuator.mode == 'auto';
    final isOnline = iot.isOnline;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(iot, isAuto, isOnline),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
                children: [
                  _buildModeBanner(isAuto, isOnline),
                  const SizedBox(height: 18),
                  _buildEquipmentCard(iot, isAuto, isOnline),
                  const SizedBox(height: 18),
                  _buildThresholdCard(iot, isOnline),
                  const SizedBox(height: 18),
                  _buildHowItWorksCard(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(IotProvider iot, bool isAuto, bool isOnline) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Text(
                    'Kontrol Aktuator',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (iot.isDemoMode) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Text(
                        'Mode demo',
                        style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isOnline ? AppColors.successBg : AppColors.errorBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isOnline ? const Color(0xFFCDE3D5) : const Color(0xFFF5D5D3),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isOnline ? AppColors.success : AppColors.error,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isOnline ? 'ESP32 Online' : 'ESP32 Offline',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isOnline ? AppColors.success : AppColors.error,
                      ),
                    ),
                  ],
                ),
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
                  child: _modeTab(
                    icon: Icons.smart_toy_outlined,
                    label: 'Otomatis',
                    active: isAuto,
                    onTap: () => iot.setActuatorMode('auto'),
                  ),
                ),
                Expanded(
                  child: _modeTab(
                    icon: Icons.pan_tool_outlined,
                    label: 'Manual',
                    active: !isAuto,
                    onTap: () {
                      if (isAuto) _showManualWarningSheet(iot);
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeTab({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: active ? AppColors.onPrimary : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                color: active ? AppColors.onPrimary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeBanner(bool isAuto, bool isOnline) {
    if (!isOnline) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.errorBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFF5D5D3)),
        ),
        child: const Row(
          children: [
            Icon(Icons.lock_outline, color: AppColors.error, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Kontrol jarak jauh dikunci karena ESP32 sedang offline.',
                style: TextStyle(fontSize: 12, color: AppColors.textPrimary),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isAuto ? AppColors.surface : AppColors.warningBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isAuto ? AppColors.border : const Color(0xFFECD9BF)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isAuto ? Icons.info_outline : Icons.warning_amber_rounded,
            color: isAuto ? AppColors.primary : AppColors.warning,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAuto ? 'Otomatisasi Lokal Aktif' : 'Mode Kendali Manual Aktif',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isAuto
                      ? 'ESP32 mengatur perangkat berdasarkan kelembapan secara mandiri tanpa bergantung pada internet terus-menerus.'
                      : 'Anda mengendalikan relay secara langsung. Kembalikan ke Otomatis setelah selesai.',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEquipmentCard(IotProvider iot, bool isAuto, bool isOnline) {
    final canControl = !isAuto && isOnline;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Status Peralatan Lapangan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Keluaran relay ESP32 saat ini',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                if (!canControl)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Text(
                      'Saklar dikunci',
                      style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                  ),
              ],
            ),
            const Divider(height: 24),
            _equipmentSwitchRow(
              icon: Icons.water_drop_outlined,
              name: 'Humidifier Kabut',
              subtitle: iot.actuator.mistMaker
                  ? 'Keluaran pengendali: ON (Melembapkan)'
                  : 'Keluaran pengendali: OFF (Diam)',
              value: iot.actuator.mistMaker,
              enabled: canControl,
              onChanged: (val) => iot.toggleMistMaker(val),
            ),
            const SizedBox(height: 10),
            _equipmentSwitchRow(
              icon: Icons.air,
              name: 'Exhaust Fan (Ventilasi)',
              subtitle: iot.actuator.exhaustFan
                  ? 'Keluaran pengendali: ON (Sirkulasi)'
                  : 'Keluaran pengendali: OFF (Diam)',
              value: iot.actuator.exhaustFan,
              enabled: canControl,
              onChanged: (val) => iot.toggleExhaustFan(val),
            ),
            if (isAuto && isOnline) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: const Text(
                  'Mengapa tombol manual tidak dapat digeser? Dalam mode otomatis, ESP32 memegang kendali. Beralih ke "Manual" di atas untuk kendali langsung.',
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.4),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _equipmentSwitchRow({
    required IconData icon,
    required String name,
    required String subtitle,
    required bool value,
    required bool enabled,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: value ? AppColors.successBg : AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: value ? const Color(0xFFCDE3D5) : AppColors.border,
              ),
            ),
            child: Icon(
              icon,
              size: 18,
              color: value ? AppColors.success : AppColors.textMuted,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: AppColors.onPrimary,
            activeTrackColor: AppColors.primary,
            onChanged: enabled ? onChanged : null,
          ),
        ],
      ),
    );
  }

  Widget _buildThresholdCard(IotProvider iot, bool isOnline) {
    final valid = _isThresholdValid;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Batas Ambang Kelembapan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Logika picu relay ESP32 (% RH)',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                Text(
                  'Satuan: % RH',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.primary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _thresholdBox(
                    label: 'Batas Bawah',
                    hint: 'Humidifier ON',
                    controller: _minCtrl,
                    highlight: false,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _thresholdBox(
                    label: 'Target Ideal',
                    hint: 'Peralatan OFF',
                    controller: _targetCtrl,
                    highlight: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _thresholdBox(
                    label: 'Batas Atas',
                    hint: 'Fan Aktif',
                    controller: _maxCtrl,
                    highlight: false,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Validasi: 0 ≤ Bawah < Target < Atas ≤ 100',
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
                Text(
                  valid ? 'Valid' : 'Tidak valid',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: valid ? AppColors.success : AppColors.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: isOnline ? () => _saveThresholds(iot) : null,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: const Text('Simpan pengaturan'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
            if (_savedTimeText != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.circle, size: 8, color: AppColors.success),
                        SizedBox(width: 6),
                        Text(
                          'Tersimpan di memori EEPROM ESP32',
                          style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    Text(
                      _savedTimeText!,
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _thresholdBox({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool highlight,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFFF0F5F2) : AppColors.canvas,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlight ? AppColors.primary.withValues(alpha: 0.4) : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
              color: highlight ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: highlight ? AppColors.primary : AppColors.textPrimary,
            ),
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hint,
            style: TextStyle(
              fontSize: 10,
              color: highlight ? AppColors.primary : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHowItWorksCard() {
    return Card(
      child: ExpansionTile(
        initiallyExpanded: true,
        shape: const Border(),
        leading: const Icon(Icons.psychology_alt_outlined, color: AppColors.primary),
        title: const Text(
          'Cara Kerja Algoritma Otomatis',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          _bullet('Di bawah batas bawah (< ${_minCtrl.text}% RH): Humidifier menyala untuk mengabutkan air.'),
          _bullet('Mencapai target (${_targetCtrl.text}% RH): Humidifier berhenti agar baglog tidak terlalu basah.'),
          _bullet('Di atas batas atas (> ${_maxCtrl.text}% RH): Exhaust fan menyala untuk sirkulasi udara.'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.warningBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFECD9BF)),
            ),
            child: const Text(
              'Catatan Lapangan: Ventilasi tidak menjamin penurunan kelembapan jika udara luar sedang hujan atau berkabut (>90% RH).',
              style: TextStyle(fontSize: 11, color: AppColors.warning, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Icon(Icons.circle, size: 6, color: AppColors.primary),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}