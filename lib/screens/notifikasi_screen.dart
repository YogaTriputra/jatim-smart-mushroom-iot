import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../providers/iot_provider.dart';

class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  String _filter = 'Semua';
  bool _allRead = false;

  String _formatClock(int ms) {
    if (ms <= 0) return 'Baru saja';
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm WIB';
  }

  List<Map<String, String>> _buildAlerts(IotProvider iot) {
    final alerts = <Map<String, String>>[];
    final t = iot.thresholds;
    final s = iot.sensor;
    final kumbung = iot.selectedKumbung;

    if (!iot.isOnline) {
      alerts.add({
        'type': 'Gangguan',
        'badge': 'Gangguan Jaringan',
        'time': _formatClock(s.updatedAt),
        'title': 'ESP32 $kumbung Tidak Terhubung ke Cloud',
        'body':
            'Koneksi ke Firebase RTDB terputus. Otomatisasi relay lokal di ESP32 tetap berjalan mandiri.',
      });
    } else {
      if (s.humidity > t.humidityMax) {
        alerts.add({
          'type': 'Peringatan',
          'badge': 'Peringatan Kelembapan',
          'time': _formatClock(s.updatedAt),
          'title':
              'Kelembapan $kumbung Tinggi (${s.humidity.toStringAsFixed(0)}% RH)',
          'body':
              'Melebihi batas atas ${t.humidityMax.toInt()}% RH. Pastikan Exhaust Fan aktif atau cek sirkulasi udara.',
        });
      } else if (s.humidity < t.humidityMin) {
        alerts.add({
          'type': 'Peringatan',
          'badge': 'Peringatan Kelembapan',
          'time': _formatClock(s.updatedAt),
          'title':
              'Kelembapan $kumbung Rendah (${s.humidity.toStringAsFixed(0)}% RH)',
          'body':
              'Di bawah batas bawah ${t.humidityMin.toInt()}% RH. Pastikan air tandon Humidifier terisi dan Mist Maker menyala.',
        });
      }

      if (s.temperature > t.tempMax) {
        alerts.add({
          'type': 'Peringatan',
          'badge': 'Peringatan Suhu',
          'time': _formatClock(s.updatedAt),
          'title': 'Suhu $kumbung Tinggi (${s.temperature.toStringAsFixed(1)}°C)',
          'body':
              'Suhu melewati batas aman ${t.tempMax.toStringAsFixed(1)}°C. Tingkatkan ventilasi atau penyiraman lantai kumbung.',
        });
      }
    }

    // Tambahkan catatan anomali terbaru dari riwayat sensor Firebase (jika ada)
    for (final item in iot.history.reversed.take(10)) {
      if (alerts.length >= 6) break;
      if (item.humidity < t.humidityMin || item.humidity > t.humidityMax) {
        alerts.add({
          'type': 'Peringatan',
          'badge': 'Riwayat Kelembapan',
          'time': _formatClock(item.updatedAt),
          'title':
              'Riwayat Kelembapan ${item.humidity.toStringAsFixed(0)}% RH (Suhu ${item.temperature.toStringAsFixed(1)}°C)',
          'body':
              'Tercatat keluar dari rentang target ${t.humidityMin.toInt()}–${t.humidityMax.toInt()}% RH pada log sensor.',
        });
      }
    }

    return alerts;
  }

  @override
  Widget build(BuildContext context) {
    final iot = context.watch<IotProvider>();
    final allAlerts = _buildAlerts(iot);
    final filtered = _filter == 'Semua'
        ? allAlerts
        : allAlerts.where((e) => e['type'] == _filter).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        titleSpacing: 0,
        title: const Text(
          'Notifikasi Kumbung',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            onPressed: allAlerts.isEmpty
                ? null
                : () => setState(() => _allRead = true),
            child: const Text(
              'Tandai dibaca',
              style: TextStyle(color: AppColors.primary, fontSize: 12),
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: ['Semua', 'Peringatan', 'Gangguan'].map((tab) {
                final active = _filter == tab;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(tab),
                    selected: active,
                    onSelected: (_) => setState(() => _filter = tab),
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      color:
                          active ? AppColors.onPrimary : AppColors.textSecondary,
                    ),
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.border),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.verified_outlined,
                            size: 42,
                            color: AppColors.success,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _filter == 'Semua'
                                ? 'Semua Parameter Kumbung Aman'
                                : 'Tidak ada log "$_filter"',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Suhu ${iot.sensor.temperature.toStringAsFixed(1)}°C • Kelembapan ${iot.sensor.humidity.toInt()}% RH berada dalam rentang normal.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final item = filtered[i];
                      final isError = item['type'] == 'Gangguan';
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border(
                              left: BorderSide(
                                color: isError
                                    ? AppColors.error
                                    : AppColors.warning,
                                width: 4,
                              ),
                            ),
                          ),
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isError
                                          ? AppColors.errorBg
                                          : AppColors.warningBg,
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      item['badge']!,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: isError
                                            ? AppColors.error
                                            : AppColors.warning,
                                      ),
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Text(
                                        item['time']!,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                      if (!_allRead) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          width: 7,
                                          height: 7,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                item['title']!,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item['body']!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
