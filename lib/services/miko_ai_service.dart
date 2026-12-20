import 'dart:convert';
import 'package:http/http.dart' as http;

class MikoAiService {
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');

  Future<String> askMiko({
    required String question,
    required double temperature,
    required double humidity,
    required bool mistMakerOn,
    required bool exhaustFanOn,
  }) async {
    // Fallback mode demo jika API key belum diset saat flutter run
    if (_apiKey.isEmpty) {
      await Future.delayed(const Duration(milliseconds: 800));
      return 'Saat ini suhu kumbung ${temperature.toStringAsFixed(1)}°C '
          'dan kelembapan ${humidity.toStringAsFixed(0)}% RH. '
          '${humidity < 80 ? "Kelembapan masih di bawah target 80%, pastikan mist maker menyala." : "Kondisi masih berada di rentang aman budidaya jamur tiram."}';
    }

    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$_apiKey',
    );

    final systemContext = '''
Kamu adalah Miko, asisten budidaya jamur tiram putih (Pleurotus ostreatus) yang ramah dan ringkas.
Data sensor kumbung saat ini:
- Suhu: ${temperature.toStringAsFixed(1)} °C (target aman: 24–28 °C)
- Kelembapan: ${humidity.toStringAsFixed(1)} % RH (target optimal: 80–90 %)
- Mist Maker: ${mistMakerOn ? 'ON' : 'OFF'}
- Exhaust Fan: ${exhaustFanOn ? 'ON' : 'OFF'}
Jawab pertanyaan petani dalam Bahasa Indonesia yang jelas dan praktis.
''';

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': '$systemContext\nPertanyaan: $question'}
            ]
          }
        ]
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = data['candidates'] as List<dynamic>?;
      if (candidates != null && candidates.isNotEmpty) {
        return candidates[0]['content']['parts'][0]['text'] as String;
      }
    }
    throw Exception('Gagal terhubung ke Miko AI (${response.statusCode})');
  }
}