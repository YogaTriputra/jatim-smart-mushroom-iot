import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/iot_models.dart';
import '../providers/iot_provider.dart';

class RiwayatSensorScreen extends StatefulWidget {
  const RiwayatSensorScreen({super.key});

  @override
  State<RiwayatSensorScreen> createState() => _RiwayatSensorScreenState();
}

class _RiwayatSensorScreenState extends State<RiwayatSensorScreen> {
  int _rangeIndex = 0; // 0: Hari ini, 1: 7 hari
  bool _isHumidity = true;

  List<SensorData> _resolvedHistory(IotProvider iot) {
    if (!iot.isDemoMode && iot.history.isNotEmpty) {
      final latestTs = iot.history.last.updatedAt;
      final cutoff = latestTs - (_rangeIndex == 0 ? 86400000 : 7 * 86400000);
      final filtered = iot.history.where((d) => d.updatedAt >= cutoff).toList();
      return filtered.isNotEmpty ? filtered : iot.history;
    }

    final now = DateTime.now();
    final baseDay = DateTime(now.year, now.month, now.day);
    final demoHum = _rangeIndex == 0
        ? const [79.5, 78.2, 85.4, 83.1, 86.0, 84.2]
        : const [81.0, 83.5, 82.0, 84.8, 86.2, 83.1];
    final demoTemp = _rangeIndex == 0
        ? const [25.4, 24.8, 26.9, 28.1, 27.5, 26.3]
        : const [26.0, 26.5, 27.2, 27.8, 26.9, 27.5];

    return List.generate(demoHum.length, (i) {
      final ts = _rangeIndex == 0
          ? baseDay.add(Duration(hours: i * 4))
          : baseDay.subtract(Duration(days: demoHum.length - 1 - i));
      return SensorData(
        temperature: demoTemp[i],
        humidity: demoHum[i],
        updatedAt: ts.millisecondsSinceEpoch,
      );
    });
  }

  String _formatTimestamp(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    if (_rangeIndex == 0) return '$hh:$mm';
    final dd = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    return '$dd/$mo $hh:$mm';
  }

  void _exportCsv(List<SensorData> items) {
    final header = _isHumidity ? 'waktu,kelembapan_rh' : 'waktu,suhu_c';
    final rows = items.map((d) {
      final val = _isHumidity
          ? d.humidity.toStringAsFixed(1)
          : d.temperature.toStringAsFixed(1);
      return '${_formatTimestamp(d.updatedAt)},$val';
    });
    final csv = '$header\n${rows.join('\n')}';
    Clipboard.setData(ClipboardData(text: csv));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Data CSV disalin ke clipboard')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final iot = context.watch<IotProvider>();
    final items = _resolvedHistory(iot);
    final values = items
        .map((d) => _isHumidity ? d.humidity : d.temperature)
        .toList();

    var minItem = items.first;
    var maxItem = items.first;
    double sum = 0;
    for (var i = 0; i < items.length; i++) {
      final val = values[i];
      sum += val;
      final minVal = _isHumidity ? minItem.humidity : minItem.temperature;
      final maxVal = _isHumidity ? maxItem.humidity : maxItem.temperature;
      if (val < minVal) minItem = items[i];
      if (val > maxVal) maxItem = items[i];
    }
    final minVal = _isHumidity ? minItem.humidity : minItem.temperature;
    final maxVal = _isHumidity ? maxItem.humidity : maxItem.temperature;
    final avgVal = sum / items.length;
    final unit = _isHumidity ? '%' : '°C';

    final spots = List.generate(
      values.length,
      (i) => FlSpot(i.toDouble(), values[i]),
    );
    final defaultMinY = _isHumidity ? 75.0 : 22.0;
    final defaultMaxY = _isHumidity ? 95.0 : 32.0;
    final chartMinY = minVal < defaultMinY ? (minVal - 2).clamp(0.0, defaultMinY) : defaultMinY;
    final chartMaxY = maxVal > defaultMaxY ? (maxVal + 2).clamp(defaultMaxY, 100.0) : defaultMaxY;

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
              onPressed: () => _exportCsv(items),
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
                  _statCol(
                    'MINIMUM',
                    '${minVal.toStringAsFixed(1).replaceAll('.', ',')}$unit',
                    _formatTimestamp(minItem.updatedAt),
                  ),
                  _statCol(
                    'RATA-RATA',
                    '${avgVal.toStringAsFixed(1).replaceAll('.', ',')}$unit',
                    'Periode ini',
                    highlight: true,
                  ),
                  _statCol(
                    'MAKSIMUM',
                    '${maxVal.toStringAsFixed(1).replaceAll('.', ',')}$unit',
                    _formatTimestamp(maxItem.updatedAt),
                  ),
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
                        minY: chartMinY,
                        maxY: chartMaxY,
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