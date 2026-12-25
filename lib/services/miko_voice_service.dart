import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class MikoVoiceService {
  static const String _apiKey = String.fromEnvironment('ELEVENLABS_API_KEY');
  static const String _voiceId = String.fromEnvironment(
    'ELEVENLABS_VOICE_ID',
    defaultValue: 'EXAVITQu4vr4xnSDxMaL',
  );

  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _completeSub;

  bool get isConfigured => _apiKey.isNotEmpty;
  String get voiceId => _voiceId;

  String _cleanTextForSpeech(String raw) {
    return raw
        .replaceAll(RegExp(r'[*_`#>]'), '')
        .replaceAll('°C', ' derajat Celsius')
        .replaceAll('% RH', ' persen')
        .replaceAll('%', ' persen')
        .replaceAll(RegExp(r'\bESP32\b', caseSensitive: false), 'E S P tiga dua')
        .replaceAll(RegExp(r'\bON\b'), 'nyala')
        .replaceAll(RegExp(r'\bOFF\b'), 'mati')
        .replaceAllMapped(
          RegExp(r'(\d+)\s*[–-]\s*(\d+)'),
          (m) => '${m[1]} sampai ${m[2]}',
        )
        .replaceAllMapped(
          RegExp(r'(\d+)[.,](\d+)'),
          (m) => '${m[1]} koma ${m[2]}',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<void> speak(
    String text, {
    double speed = 1.0,
    VoidCallback? onStart,
    VoidCallback? onComplete,
  }) async {
    if (!isConfigured) {
      onComplete?.call();
      return;
    }

    final cleaned = _cleanTextForSpeech(text);
    if (cleaned.isEmpty) {
      onComplete?.call();
      return;
    }

    await stop();

    debugPrint('MikoVoice speaking with voiceId=$_voiceId');
    final response = await _requestTts(
      voiceId: _voiceId,
      text: cleaned,
      speed: speed,
    );

    if (response.statusCode != 200) {
      throw Exception('ElevenLabs error (${response.statusCode}): ${response.body}');
    }

    await _completeSub?.cancel();
    _completeSub = _player.onPlayerComplete.listen((_) {
      onComplete?.call();
    });

    onStart?.call();
    await _player.setVolume(0.85);
    await _player.play(
      BytesSource(response.bodyBytes, mimeType: 'audio/mpeg'),
    );
  }

  Future<http.Response> _requestTts({
    required String voiceId,
    required String text,
    required double speed,
  }) {
    final url = Uri.parse(
      'https://api.elevenlabs.io/v1/text-to-speech/$voiceId',
    );
    return http
        .post(
          url,
          headers: {
            'xi-api-key': _apiKey,
            'Content-Type': 'application/json',
            'Accept': 'audio/mpeg',
          },
          body: jsonEncode({
            'text': text,
            'model_id': 'eleven_multilingual_v2',
            'voice_settings': {
              'stability': 0.58,
              'similarity_boost': 0.85,
              'style': 0.12,
              'use_speaker_boost': true,
              'speed': (speed * 0.88).clamp(0.7, 1.15),
            },
          }),
        )
        .timeout(const Duration(seconds: 20));
  }

  Future<void> stop() async {
    await _completeSub?.cancel();
    _completeSub = null;
    await _player.stop();
  }

  Future<void> dispose() async {
    await stop();
    await _player.dispose();
  }
}
