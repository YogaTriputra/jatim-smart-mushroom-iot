import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/app_theme.dart';

class RiwayatSensorScreen extends StatefulWidget {
  const RiwayatSensorScreen({super.key});

  @override
  State<RiwayatSensorScreen> createState() => _RiwayatSensorScreenState();
}

class _RiwayatSensorScreenState extends State<RiwayatSensorScreen> {
  int _rangeIndex = 0; // 0: Hari ini, 1: 7 hari
  bool _isHumidity = true;

  void _exportCsv() {
    final csv = _isHumidity
        ? 'waktu,kelembapan_rh\n00:00,79.5\n04:00,78.2\n08:00,85.4\n12:00,83.1\n16:00,86.0\n20:00,84.2'
        : 'waktu,suhu_c\n00:00,25.4\n04:00,24.8\n08:00,26.9\n12:00,28.1\n16:00,27.5\n20:00,26.3';
    Clipboard.setData(ClipboardData(text: csv));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Data CSV disalin ke clipboard')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spots = _isHumidity
        ? (_rangeIndex == 0
            ? const [FlSpot(0, 79.5), FlSpot(1, 78.2), FlSpot(2, 85.4), FlSpot(3, 83.1), FlSpot(4, 86.0), FlSpot(5, 84.2)]
            : const [FlSpot(0, 81.0), FlSpot(1, 83.5), FlSpot(2, 82.0), FlSpot(3, 84.8), FlSpot(4, 86.2), FlSpot(5, 83.1)])
        : (_rangeIndex == 0
            ? const [FlSpot(0, 25.4), FlSpot(1, 24.8), FlSpot(2, 26.9), FlSpot(3, 28.1), FlSpot(4, 27.5), FlSpot(5, 26.3)]
            : const [FlSpot(0, 26.0), FlSpot(1, 26.5), FlSpot(2, 27.2), FlSpot(3, 27.8), FlSpot(4, 26.9), FlSpot(5, 27.5)]);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        titleSpacing: 0,
        title: const Text(
          'Riwayat Sensor',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: OutlinedButton.icon(
              onPressed: _exportCsv,
              icon: const Icon(Icons.download_outlined, size: 16),
              label: const Text('Ekspor CSV', style: TextStyle(fontSize: 12)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(child: _chip('Hari ini', _rangeIndex == 0, () => setState(() => _rangeIndex = 0))),
                Expanded(child: _chip('7 hari', _rangeIndex == 1, () => setState(() => _rangeIndex = 1))),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _metricTab('Kelembapan (% RH)', _isHumidity, () => setState(() => _isHumidity = true)),
              const SizedBox(width: 8),
              _metricTab('Suhu (°C)', !_isHumidity, () => setState(() => _isHumidity = false)),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  _statCol('MINIMUM', _isHumidity ? '78,2%' : '24,8°C', '04:00'),
                  _statCol('RATA-RATA', _isHumidity ? '83,1%' : '26,5°C', 'Periode ini', highlight: true),
                  _statCol('MAKSIMUM', _isHumidity ? '86,0%' : '28,1°C', '16:00'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isHumidity ? 'Grafik Kelembapan Relatif (% RH)' : 'Grafik Suhu Ruang (°C)',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    height: 190,
                    padding: const EdgeInsets.fromLTRB(8, 12, 12, 8),
                    decoration: BoxDecoration(
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: LineChart(
                      LineChartData(
                        minY: _isHumidity ? 75 : 22,
                        maxY: _isHumidity ? 95 : 32,
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: _isHumidity ? 5 : 2,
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
                              reservedSize: 36,
                              interval: _isHumidity ? 5 : 2,
                              getTitlesWidget: (v, _) => Text(
                                _isHumidity ? '${v.toInt()}%' : '${v.toInt()}°',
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
                            barWidth: 2.3,
                            dotData: const FlDotData(show: true),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            color: active ? AppColors.onPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _metricTab(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.surfaceSubtle : AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? AppColors.primary : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            color: active ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _statCol(String label, String val, String sub, {bool highlight = false}) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: highlight ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            val,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: highlight ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
          Text(sub, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}