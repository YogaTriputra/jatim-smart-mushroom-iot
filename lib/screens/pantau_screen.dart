import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../providers/iot_provider.dart';
import 'notifikasi_screen.dart';
import 'riwayat_sensor_screen.dart';

class PantauScreen extends StatefulWidget {
  final VoidCallback? onOpenMiko;

  const PantauScreen({super.key, this.onOpenMiko});

  @override
  State<PantauScreen> createState() => _PantauScreenState();
}

class _PantauScreenState extends State<PantauScreen> {
  bool _isOneHour = true;

  String _formatUpdatedText(IotProvider iot) {
    final ts = iot.sensor.updatedAt;
    if (ts <= 0) {
      return iot.isOnline ? 'Menunggu data sensor...' : 'Perangkat offline';
    }
    final diffMs = DateTime.now().millisecondsSinceEpoch - ts;
    final diffSec = (diffMs / 1000).floor().clamp(0, 99999999);
    late final String ago;
    if (diffSec <= 5) {
      ago = 'baru saja';
    } else if (diffSec < 60) {
      ago = '$diffSec detik lalu';
    } else if (diffSec < 3600) {
      ago = '${diffSec ~/ 60} menit lalu';
    } else if (diffSec < 86400) {
      ago = '${diffSec ~/ 3600} jam lalu';
    } else {
      ago = '${diffSec ~/ 86400} hari lalu';
    }
    return iot.isOnline ? 'Diperbarui $ago' : 'Terakhir aktif $ago';
  }

  void _showKumbungPicker(BuildContext context, IotProvider iot) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pilih Kumbung',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.warehouse_outlined, color: AppColors.primary),
              title: const Text('Kumbung 01', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Node Firebase: kumbungs/kumbung_a', style: TextStyle(fontSize: 12)),
              trailing: const Icon(Icons.check_circle, color: AppColors.primary),
              onTap: () {
                iot.setKumbung('Kumbung 01');
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final iot = context.watch<IotProvider>();
    final isOnline = iot.isOnline;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, iot),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
                children: [
                  if (!isOnline) ...[
                    _buildOfflineBanner(),
                    const SizedBox(height: 18),
                  ],
                  _buildSensorCard(iot),
                  const SizedBox(height: 18),
                  _buildActuatorCard(iot),
                  const SizedBox(height: 18),
                  _buildChartCard(iot),
                  const SizedBox(height: 18),
                  _buildMikoShortcutCard(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, IotProvider iot) {
    final isOnline = iot.isOnline;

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
                  InkWell(
                    onTap: () => _showKumbungPicker(context, iot),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warehouse_outlined, size: 16, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Text(
                            iot.selectedKumbung,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.expand_more, size: 16, color: AppColors.textSecondary),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Klik badge status untuk simulasi Online/Offline saat demo
                  GestureDetector(
                    onTap: () => iot.setOnlineStatus(!isOnline),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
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
                            isOnline ? 'Online' : 'Offline',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isOnline ? AppColors.success : AppColors.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  if (iot.isDemoMode)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Text(
                        'Mode demo',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const NotifikasiScreen()),
                      );
                    },
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.surface,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Icon(Icons.notifications_none, size: 18, color: AppColors.textPrimary),
                          if (!isOnline ||
                              iot.sensor.humidity < iot.thresholds.humidityMin ||
                              iot.sensor.humidity > iot.thresholds.humidityMax ||
                              iot.sensor.temperature > iot.thresholds.tempMax)
                            Positioned(
                              top: 7,
                              right: 8,
                              child: Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: !isOnline ? AppColors.error : AppColors.warning,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    isOnline ? Icons.schedule : Icons.signal_wifi_off,
                    size: 13,
                    color: isOnline ? AppColors.textMuted : AppColors.error,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatUpdatedText(iot),
                    style: TextStyle(
                      fontSize: 12,
                      color: isOnline ? AppColors.textSecondary : AppColors.error,
                      fontWeight: isOnline ? FontWeight.normal : FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const Text(
                'DHT22 ID: #SN-2024-K01',
                style: TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.errorBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF5D5D3)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.cloud_off, color: AppColors.error, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ESP32 Tidak Terhubung ke Cloud',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.error,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Data terakhir tetap ditampilkan sebagai referensi, bukan pembacaan langsung saat ini.',
                  style: TextStyle(fontSize: 12, color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSensorCard(IotProvider iot) {
    final isOnline = iot.isOnline;
    final humidity = iot.sensor.humidity;
    final temp = iot.sensor.temperature;
    // Mapping posisi 60-100% RH ke 0.0-1.0 untuk bar indikator
    final progress = ((humidity - 60) / 40).clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'KELEMBAPAN UDARA (DOMINAN)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            isOnline ? humidity.toStringAsFixed(0) : '—',
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              color: isOnline ? AppColors.textPrimary : AppColors.textMuted,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            '% RH',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.only(left: 16),
                  decoration: const BoxDecoration(
                    border: Border(left: BorderSide(color: AppColors.border)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'SUHU RUANG',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            isOnline ? temp.toStringAsFixed(1).replaceAll('.', ',') : '—',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                              color: isOnline ? AppColors.textPrimary : AppColors.textMuted,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 3),
                          const Text(
                            '°C',
                            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Bawah: ${iot.thresholds.humidityMin.toInt()}%',
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                Text(
                  'Saat ini: ${isOnline ? "${humidity.toInt()}%" : "—"}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  'Target: ${((iot.thresholds.humidityMin + iot.thresholds.humidityMax) / 2).round()}%',
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
                Text('Atas: ${iot.thresholds.humidityMax.toInt()}%',
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              ],
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                final minFrac = ((iot.thresholds.humidityMin - 60) / 40).clamp(0.0, 1.0);
                final maxFrac = ((iot.thresholds.humidityMax - 60) / 40).clamp(minFrac, 1.0);
                return Container(
                  height: 10,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Stack(
                    children: [
                      // Zona target dinamis mengikuti ambang batas (skala 60-100%)
                      Positioned(
                        left: constraints.maxWidth * minFrac,
                        width: constraints.maxWidth * (maxFrac - minFrac),
                        top: 0,
                        bottom: 0,
                        child: Container(color: const Color(0xFFE1ECE5)),
                      ),
                      if (isOnline)
                        Positioned(
                          left: (constraints.maxWidth * progress - 4)
                              .clamp(0.0, constraints.maxWidth - 8),
                          top: 0,
                          bottom: 0,
                          child: Container(
                            width: 8,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            const Text(
              'Catatan: Kondisi ideal kumbung tidak dinilai hanya dari dua parameter ini, tergantung varietas dan tahap pinhead.',
              style: TextStyle(fontSize: 11, color: AppColors.textMuted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActuatorCard(IotProvider iot) {
    final isOnline = iot.isOnline;
    final actuator = iot.actuator;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                      'Status Operasional',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: !isOnline
                                ? AppColors.error
                                : (actuator.mistMaker ? AppColors.success : AppColors.textMuted),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          !isOnline
                              ? 'Kontrol Terkunci'
                              : (actuator.mistMaker ? 'Sedang melembapkan' : 'Siaga / Stabil'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Mode Pengendali',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        actuator.mode == 'auto' ? 'Otomatis' : 'Manual',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 24),
            _actuatorRow(
              icon: Icons.water_drop_outlined,
              name: 'Humidifier',
              pin: 'Pin Relay ESP32 #D18',
              isOn: actuator.mistMaker,
              isOnline: isOnline,
            ),
            const SizedBox(height: 10),
            _actuatorRow(
              icon: Icons.air,
              name: 'Exhaust fan (Ventilasi)',
              pin: 'Pin Relay ESP32 #D19',
              isOn: actuator.exhaustFan,
              isOnline: isOnline,
            ),
            const SizedBox(height: 10),
            const Text(
              '* Status di atas merupakan sinyal keluaran relay pengendali ESP32.',
              style: TextStyle(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actuatorRow({
    required IconData icon,
    required String name,
    required String pin,
    required bool isOn,
    required bool isOnline,
  }) {
    final active = isOnline && isOn;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: active ? AppColors.successBg : AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: active ? const Color(0xFFCDE3D5) : AppColors.border,
              ),
            ),
            child: Icon(
              icon,
              size: 18,
              color: active ? AppColors.success : AppColors.textMuted,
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
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  pin,
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: !isOnline
                  ? AppColors.surfaceSubtle
                  : (isOn ? AppColors.success : AppColors.surfaceSubtle),
              borderRadius: BorderRadius.circular(6),
              border: isOn && isOnline ? null : Border.all(color: AppColors.border),
            ),
            child: Text(
              !isOnline ? 'Terkunci' : (isOn ? 'ON' : 'OFF'),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isOn && isOnline ? AppColors.onPrimary : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard(IotProvider iot) {
    final useLiveHistory = !iot.isDemoMode && iot.history.isNotEmpty;
    late final List<FlSpot> spots;
    late final double avgHumidity;
    double minY = 75;
    double maxY = 92;

    if (useLiveHistory) {
      final latestTs = iot.history.last.updatedAt;
      final cutoff = latestTs - (_isOneHour ? 3600000 : 86400000);
      final filtered = iot.history.where((d) => d.updatedAt >= cutoff).toList();
      final points = filtered.isNotEmpty ? filtered : iot.history;

      spots = List.generate(
        points.length,
        (i) => FlSpot(i.toDouble(), points[i].humidity),
      );
      avgHumidity =
          points.fold(0.0, (sum, p) => sum + p.humidity) / points.length;

      final minVal = points.map((p) => p.humidity).reduce((a, b) => a < b ? a : b);
      final maxVal = points.map((p) => p.humidity).reduce((a, b) => a > b ? a : b);
      if (minVal < minY) minY = (minVal - 3).clamp(0.0, 75.0);
      if (maxVal > maxY) maxY = (maxVal + 3).clamp(92.0, 100.0);
    } else {
      spots = _isOneHour
          ? const [
              FlSpot(0, 81),
              FlSpot(1, 82),
              FlSpot(2, 80.5),
              FlSpot(3, 82.8),
              FlSpot(4, 83.5),
              FlSpot(5, 83.0),
            ]
          : const [
              FlSpot(0, 79),
              FlSpot(1, 82),
              FlSpot(2, 85),
              FlSpot(3, 84),
              FlSpot(4, 81.5),
              FlSpot(5, 83.0),
            ];
      avgHumidity = _isOneHour ? 82.4 : 82.8;
    }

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
                      'Tren Kelembapan (% RH)',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Fluktuasi pembacaan riil ruang',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      _rangeChip('1 jam', _isOneHour, () => setState(() => _isOneHour = true)),
                      _rangeChip('24 jam', !_isOneHour, () => setState(() => _isOneHour = false)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              height: 140,
              padding: const EdgeInsets.fromLTRB(8, 12, 12, 8),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: LineChart(
                LineChartData(
                  minY: minY,
                  maxY: maxY,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 5,
                    getDrawingHorizontalLine: (_) => const FlLine(
                      color: AppColors.borderSubtle,
                      strokeWidth: 1,
                      dashArray: [4, 4],
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 34,
                        interval: 5,
                        getTitlesWidget: (val, _) => Text(
                          '${val.toInt()}%',
                          style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                        ),
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: false,
                      color: AppColors.primary,
                      barWidth: 2.2,
                      dotData: const FlDotData(show: true),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Rata-rata ${_isOneHour ? "1 jam" : "24 jam"}: ${avgHumidity.toStringAsFixed(1).replaceAll('.', ',')}% RH',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const RiwayatSensorScreen()),
                    );
                  },
                  child: const Row(
                    children: [
                      Text(
                        'Lihat riwayat lengkap',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward, size: 14, color: AppColors.primary),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _rangeChip(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            color: active ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildMikoShortcutCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipOval(
              child: Image.asset(
                'assets/images/miko_anim/miko_clasped_talk_a.png',
                width: 44,
                height: 44,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pahami perubahan kelembapan',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Analisis singkat berbasis data sensor terkini',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: widget.onOpenMiko,
              icon: const Icon(Icons.forum_outlined, size: 16),
              label: const Text('Tanya Miko', style: TextStyle(fontSize: 12)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                backgroundColor: AppColors.canvas,
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}