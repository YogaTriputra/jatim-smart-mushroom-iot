import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_theme.dart';
import '../providers/iot_provider.dart';
import 'detail_perangkat_screen.dart';
import 'login_screen.dart';

class PengaturanScreen extends StatefulWidget {
  const PengaturanScreen({super.key});

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  static const _prefGrowthPhase = 'growth_phase';
  static const _prefTtsAutoRead = 'tts_auto_read';
  static const _prefSpeechRate = 'speech_rate';
  static const _prefReduceMotion = 'reduce_motion';

  String _growthPhase = 'Fase Pinhead (Pembentukan Primordia)';
  bool _ttsAutoRead = false;
  double _speechRate = 1.0;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _growthPhase = prefs.getString(_prefGrowthPhase) ?? _growthPhase;
      _ttsAutoRead = prefs.getBool(_prefTtsAutoRead) ?? false;
      _speechRate = prefs.getDouble(_prefSpeechRate) ?? 1.0;
      _reduceMotion = prefs.getBool(_prefReduceMotion) ?? false;
    });
  }

  Future<void> _savePref(String key, Object value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is bool) await prefs.setBool(key, value);
    if (value is double) await prefs.setDouble(key, value);
    if (value is String) await prefs.setString(key, value);
  }

  void _pickGrowthPhase() {
    const phases = [
      'Fase Inokulasi',
      'Fase Inkubasi Miselium',
      'Fase Pinhead (Pembentukan Primordia)',
      'Fase Panen Aktif',
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Pilih Fase Pertumbuhan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          ...phases.map(
            (p) => ListTile(
              title: Text(p, style: const TextStyle(fontSize: 14)),
              trailing: p == _growthPhase
                  ? const Icon(Icons.check, color: AppColors.primary)
                  : null,
              onTap: () {
                setState(() => _growthPhase = p);
                _savePref(_prefGrowthPhase, p);
                Navigator.pop(ctx);
              },
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: 'JaTim (Jamur TiraM)',
      applicationVersion: '1.0.0',
      applicationLegalese: 'Kelompok Pasukan Rongawi Kuno — Universitas Amikom Yogyakarta',
    );
  }

  @override
  Widget build(BuildContext context) {
    final iot = context.watch<IotProvider>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(iot),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildProfileSection(),
                  const SizedBox(height: 16),
                  _buildBudidayaSection(iot),
                  const SizedBox(height: 16),
                  _buildMikoVoiceSection(),
                  const SizedBox(height: 16),
                  _buildSystemSection(iot),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        if (!iot.isDemoMode) {
                          await FirebaseAuth.instance.signOut();
                        }
                        if (!context.mounted) return;
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                          (route) => false,
                        );
                      },
                      icon: const Icon(Icons.logout, size: 18),
                      label: const Text('Keluar dari Akun'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: Color(0xFFF5D5D3)),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(IotProvider iot) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pengaturan',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              Text(
                'Konfigurasi akun, budidaya, dan asisten',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
          if (iot.isDemoMode)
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
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.canvas.withAlpha(110),
        border: const Border(bottom: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildProfileSection() {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _sectionHeader('Profil Pembudidaya'),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 23,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    'PM',
                    style: TextStyle(
                      color: AppColors.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Petani Mandiri', style: TextStyle(fontWeight: FontWeight.w600)),
                      Text(
                        'petani@kumbung-mandiri.id',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {},
                  child: const Text('Ubah', style: TextStyle(color: AppColors.primary)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBudidayaSection(IotProvider iot) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _sectionHeader('Parameter Budidaya'),
          ListTile(
            leading: const Icon(Icons.developer_board, color: AppColors.primary),
            title: const Text('Perangkat dan Ruang', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            subtitle: Text(
              'ESP32 — ${iot.selectedKumbung} (1 unit terhubung)',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DetailPerangkatScreen()),
              );
            },
          ),
          const Divider(height: 1),
          const ListTile(
            leading: Icon(Icons.eco_outlined, color: AppColors.primary),
            title: Text('Jenis Jamur', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            subtitle: Text(
              'Jamur Tiram Putih (Pleurotus ostreatus)',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.spa_outlined, color: AppColors.primary),
            title: const Text('Fase Pertumbuhan', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            subtitle: Text(
              _growthPhase,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _pickGrowthPhase,
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: AppColors.surfaceSubtle,
            child: const Text(
              'Catatan: Pengaturan batas ambang kelembapan dikelola pada menu Kontrol.',
              style: TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMikoVoiceSection() {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _sectionHeader('Suara & Interaksi Miko'),
          SwitchListTile(
            title: const Text('Bacakan Jawaban Secara Lisan', style: TextStyle(fontSize: 14)),
            subtitle: const Text(
              'Miko memutar audio setiap selesai menjawab',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            value: _ttsAutoRead,
            activeThumbColor: AppColors.onPrimary,
            activeTrackColor: AppColors.primary,
            onChanged: (val) {
              setState(() => _ttsAutoRead = val);
              _savePref(_prefTtsAutoRead, val);
            },
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Kecepatan Bicara', style: TextStyle(fontSize: 14)),
                    Text(
                      '${_speechRate.toStringAsFixed(2)}x',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                  ],
                ),
                Slider(
                  value: _speechRate,
                  min: 0.75,
                  max: 1.5,
                  divisions: 3,
                  activeColor: AppColors.primary,
                  onChanged: (val) {
                    setState(() => _speechRate = val);
                    _savePref(_prefSpeechRate, val);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSystemSection(IotProvider iot) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _sectionHeader('Preferensi Sistem'),
          SwitchListTile(
            secondary: const Icon(Icons.science_outlined, color: AppColors.primary),
            title: const Text('Mode Demo Simulasi', style: TextStyle(fontSize: 14)),
            subtitle: const Text(
              'Gunakan data dummy tanpa perangkat ESP32',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            value: iot.isDemoMode,
            activeThumbColor: AppColors.onPrimary,
            activeTrackColor: AppColors.primary,
            onChanged: (val) => iot.setDemoMode(val),
          ),
          const Divider(height: 1),
          SwitchListTile(
            secondary: const Icon(Icons.motion_photos_off_outlined, color: AppColors.primary),
            title: const Text('Kurangi Animasi', style: TextStyle(fontSize: 14)),
            subtitle: const Text(
              'Menghemat baterai saat pemantauan di kumbung',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            value: _reduceMotion,
            activeThumbColor: AppColors.onPrimary,
            activeTrackColor: AppColors.primary,
            onChanged: (val) {
              setState(() => _reduceMotion = val);
              _savePref(_prefReduceMotion, val);
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.info_outline, color: AppColors.primary),
            title: const Text('Tentang Aplikasi JaTim', style: TextStyle(fontSize: 14)),
            subtitle: const Text(
              'Versi 1.0.0 • Smart Mushroom IoT',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _showAboutDialog,
          ),
        ],
      ),
    );
  }
}