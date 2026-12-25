import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../providers/iot_provider.dart';

class DetailPerangkatScreen extends StatelessWidget {
  const DetailPerangkatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final iot = context.watch<IotProvider>();
    final isOnline = iot.isOnline;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Detail Perangkat',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(
              'ESP32 — ${iot.selectedKumbung}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isOnline ? AppColors.successBg : AppColors.errorBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isOnline ? const Color(0xFFCDE3D5) : const Color(0xFFF5D5D3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isOnline ? AppColors.success : AppColors.error,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isOnline ? 'Terhubung' : 'Terputus',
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
          _buildHardwareCard(iot),
          const SizedBox(height: 16),
          _buildPinMapCard(iot),
          const SizedBox(height: 16),
          _buildPairingCard(context),
        ],
      ),
    );
  }

  String _formatLastContact(int updatedAtMs) {
    if (updatedAtMs <= 0) return 'Belum ada data';
    final diffSec =
        ((DateTime.now().millisecondsSinceEpoch - updatedAtMs) / 1000)
            .floor()
            .clamp(0, 99999999);
    if (diffSec <= 5) return 'Baru saja';
    if (diffSec < 60) return '$diffSec detik lalu';
    if (diffSec < 3600) return '${diffSec ~/ 60} menit lalu';
    if (diffSec < 86400) return '${diffSec ~/ 3600} jam lalu';
    return '${diffSec ~/ 86400} hari lalu';
  }

  void _showPairingGuide(BuildContext context) {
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
            const Text(
              'Panduan Pairing ESP32',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            const Text(
              '1. Hubungkan DHT22 ke GPIO 4 (D4), Relay Mist Maker ke GPIO 18 (D18), dan Exhaust Fan ke GPIO 19 (D19).',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 8),
            const Text(
              '2. Isi SSID Wi-Fi kumbung dan login Firebase Auth di firmware ESP32.',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 8),
            const Text(
              '3. Pastikan ESP32 menulis ke path kumbungs/kumbung_a/sensor_current dan membaca actuator serta thresholds.',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  elevation: 0,
                ),
                child: const Text('Mengerti'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHardwareCard(IotProvider iot) {
    final isOnline = iot.isOnline;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(Icons.developer_board, color: AppColors.primary, size: 26),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ESP32 WROOM-32',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Modul Mikrokontroler Kumbung 01',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 24),
            _specRow('Identitas (MAC / ID)', 'ESP32-94:B9:7E:2C:41:A8'),
            _specRow('Versi Firmware', 'v1.4.2-std-freertos'),
            _specRow('Kontak Terakhir', _formatLastContact(iot.sensor.updatedAt)),
            _specRow('Jaringan Wi-Fi (SSID)', 'Kumbung_Net_Lantai1'),
            _specRow(
              'Kekuatan Sinyal (RSSI)',
              isOnline ? '-64 dBm (Bagus)' : 'Tidak ada sinyal',
              valueColor: isOnline ? AppColors.success : AppColors.error,
            ),
          ],
        ),
      ),
    );
  }

  Widget _specRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPinMapCard(IotProvider iot) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Konfigurasi Pin GPIO & Aktuator',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const Text(
              'Pemetaan sirkuit pada board ESP32 kumbung',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            _pinRow('D4', 'Sensor DHT22', 'Data bus suhu & kelembapan',
                iot.isOnline ? 'Normal' : 'Putus', iot.isOnline),
            const SizedBox(height: 8),
            _pinRow('D18', 'Relay Kanal 1 (Humidifier)', 'Keluaran mist maker',
                iot.actuator.mistMaker ? 'Aktif' : 'Mati', iot.actuator.mistMaker),
            const SizedBox(height: 8),
            _pinRow('D19', 'Relay Kanal 2 (Exhaust Fan)', 'Keluaran motor blower',
                iot.actuator.exhaustFan ? 'Aktif' : 'Mati', iot.actuator.exhaustFan),
          ],
        ),
      ),
    );
  }

  Widget _pinRow(String pin, String title, String desc, String status, bool active) {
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
            width: 30,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary.withAlpha(25),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              pin,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                Text(desc, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: active ? AppColors.successBg : AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              status,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: active ? AppColors.success : AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPairingCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Panduan Sambungkan Perangkat',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            const Text(
              'Pastikan ESP32 terhubung ke Wi-Fi dan menulis ke path Firebase kumbungs/kumbung_a.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showPairingGuide(context),
                icon: const Icon(Icons.menu_book_outlined, size: 18),
                label: const Text('Buka Panduan Pairing'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}