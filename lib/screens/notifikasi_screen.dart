import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  String _filter = 'Semua';
  bool _allRead = false;

  final List<Map<String, String>> _items = const [
    {
      'type': 'Peringatan',
      'badge': 'Peringatan Kelembapan',
      'time': '08:15 WIB',
      'title': 'Kelembapan Kumbung 01 Tinggi (>92% RH)',
      'body':
          'Kumbung berada di atas 90% RH selama >45 menit. Periksa aliran udara ventilasi fisik.',
    },
    {
      'type': 'Gangguan',
      'badge': 'Gangguan Sensor',
      'time': 'Kemarin, 21:05',
      'title': 'Sinyal Sensor DHT22 Terputus Sesaat',
      'body':
          'ESP32 melaporkan paket pembacaan invalid (CRC error). Sistem menjaga status relay aman terakhir.',
    },
    {
      'type': 'Peringatan',
      'badge': 'Peringatan Jaringan',
      'time': '15 Nov, 14:20',
      'title': 'ESP32 Kumbung 01 Sempat Offline 12 Menit',
      'body':
          'Koneksi Wi-Fi terputus sementara, otomatisasi relay lokal tetap berjalan mandiri.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _filter == 'Semua'
        ? _items
        : _items.where((e) => e['type'] == _filter).toList();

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
            onPressed: () => setState(() => _allRead = true),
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
            child: ListView.separated(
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
                          color: isError ? AppColors.error : AppColors.warning,
                          width: 4,
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
