import 'dart:convert';

import 'package:http/http.dart' as http;

class MikoAiService {
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');

  bool get isConfigured => _apiKey.isNotEmpty;

  Future<String> askMiko({
    required String question,
    required double temperature,
    required double humidity,
    required bool mistMakerOn,
    required bool exhaustFanOn,
    String kumbungName = 'Kumbung 01',
    bool isOnline = true,
    int activeBatchCount = 0,
    List<({bool isUser, String text})> history = const [],
  }) async {
    // Fallback mode demo jika API key belum diset saat flutter run
    if (_apiKey.isEmpty) {
      await Future.delayed(const Duration(milliseconds: 700));
      return 'Saat ini suhu $kumbungName ${temperature.toStringAsFixed(1)}°C '
          'dan kelembapan ${humidity.toStringAsFixed(0)}% RH. '
          '${humidity < 80 ? "Kelembapan masih di bawah target 80%, pastikan mist maker menyala." : "Kondisi masih berada di rentang aman budidaya jamur tiram."}';
    }

    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$_apiKey',
    );

    final systemInstruction =
        '''
Kamu adalah Miko, asisten virtual khusus untuk aplikasi JaTim (Jamur TiraM) yang hanya menangani budidaya jamur tiram putih (Pleurotus ostreatus) dan sistem IoT kumbung pada proyek ini.

ATURAN CAKUPAN (WAJIB DIPATUHI):
1. Kamu HANYA mengetahui dan boleh menjawab topik seputar:
  - Budidaya jamur tiram putih (inokulasi, inkubasi miselium, fase pinhead/primordia, perawatan baglog, kontaminasi/hama jamur, panen, dan sortir kualitas grade).
  - Sistem IoT dan fitur aplikasi JaTim (pembacaan sensor DHT22, ESP32, suhu, kelembapan, Mist Maker, Exhaust Fan, mode otomatis/manual, batas ambang, catatan batch baglog, dan hasil panen).
2. Jika pengguna bertanya di luar topik jamur tiram atau sistem IoT JaTim (misalnya pemrograman umum, politik, matematika, hiburan, curhat umum, atau topik lain di luar proyek ini), kamu HARUS menolak dengan ramah dan jujur mengatakan tidak tahu karena fokusmu hanya pada budidaya jamur tiram dan IoT kumbung JaTim, lalu tawarkan bantuan terkait kondisi kumbung. Jangan pernah mengarang jawaban di luar cakupan tersebut.

GAYA BICARA:
- Tetap ceria, ramah, sopan, dan membantu, tetapi TIDAK sok akrab atau berlebihan.
- DILARANG memakai sapaan atau panggilan seperti "Bosku", "Sobat", "Bro", "Bestie", "Gan", atau bahasa gaul yang berlebihan. Gunakan sapaan sopan dan natural seperti "kamu" atau langsung ke inti jawaban.
- Jawab ringkas (2 sampai 4 kalimat kecuali diminta detail), mengalir seperti percakapan lisan, dan hindari format markdown, simbol, atau singkatan kaku agar nyaman dibaca maupun diucapkan suara.

Data real-time $kumbungName saat ini:
- Status Perangkat ESP32: ${isOnline ? 'Online' : 'Offline (data terakhir)'}
- Suhu ruang: ${temperature.toStringAsFixed(1)} °C (target aman: 24–28.5 °C)
- Kelembapan udara: ${humidity.toStringAsFixed(1)} % RH (target optimal: 80–90 %)
- Mist Maker (Humidifier): ${mistMakerOn ? 'ON' : 'OFF'}
- Exhaust Fan (Ventilasi): ${exhaustFanOn ? 'ON' : 'OFF'}
- Jumlah batch baglog aktif: $activeBatchCount batch

Kaitkan jawaban dengan kondisi kumbung di atas jika relevan.
''';

    final contents = <Map<String, dynamic>>[
      for (final msg in history.take(8))
        {
          'role': msg.isUser ? 'user' : 'model',
          'parts': [
            {'text': msg.text},
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': question},
        ],
      },
    ];

    final response = await http
        .post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': systemInstruction},
              ],
            },
            'contents': contents,
            'generationConfig': {'temperature': 0.55, 'maxOutputTokens': 450},
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = data['candidates'] as List<dynamic>?;
      if (candidates != null && candidates.isNotEmpty) {
        final parts = candidates[0]['content']?['parts'] as List<dynamic>?;
        if (parts != null && parts.isNotEmpty) {
          return (parts[0]['text'] as String).trim();
        }
      }
    }
    throw Exception(
      'Gagal terhubung ke Gemini (${response.statusCode}): ${response.body}',
    );
  }
}
