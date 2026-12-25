import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/miko_ai_service.dart';
import '../services/miko_voice_service.dart';

enum MikoMood { idle, happy, thinking, shy }

class MikoMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool isError;

  MikoMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.isError = false,
  });
}

class MikoProvider extends ChangeNotifier {
  static const _prefTtsAutoRead = 'tts_auto_read';
  static const _prefSpeechRate = 'speech_rate';

  final _aiService = MikoAiService();
  final _voiceService = MikoVoiceService();

  final List<MikoMessage> _messages = [
    MikoMessage(
      id: 'welcome',
      text:
          'Halo! Aku Miko, asisten budidaya jamur tiram kamu. Ada yang mau dicek soal kondisi kumbung hari ini?',
      isUser: false,
      timestamp: DateTime.now(),
    ),
  ];

  bool _isThinking = false;
  bool _isTalking = false;
  bool _voiceEnabled = false;
  double _speechRate = 0.90;
  MikoMood _mood = MikoMood.idle;
  int _interactionTick = 0;
  String? _reactionHint;
  String? _lastVoiceError;
  int _tapIndex = 0;
  Timer? _talkTimer;
  Timer? _moodResetTimer;

  List<MikoMessage> get messages => List.unmodifiable(_messages);
  bool get isThinking => _isThinking;
  bool get isTalking => _isTalking;
  bool get voiceEnabled => _voiceEnabled;
  double get speechRate => _speechRate;
  bool get hasAiKey => _aiService.isConfigured;
  bool get hasVoiceKey => _voiceService.isConfigured;
  MikoMood get mood => _mood;
  int get interactionTick => _interactionTick;
  String? get reactionHint => _reactionHint;
  String? get lastVoiceError => _lastVoiceError;

  Future<void> loadVoicePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _voiceEnabled = prefs.getBool(_prefTtsAutoRead) ?? false;
    _speechRate = prefs.getDouble(_prefSpeechRate) ?? 0.90;
    notifyListeners();
  }

  Future<void> setVoiceEnabled(bool value) async {
    _voiceEnabled = value;
    if (!value) {
      await _voiceService.stop();
      _isTalking = false;
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefTtsAutoRead, value);
  }

  Future<void> setSpeechRate(double value) async {
    _speechRate = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_prefSpeechRate, value);
  }

  Future<void> sendQuestion({
    required String question,
    required double temperature,
    required double humidity,
    required bool mistMakerOn,
    required bool exhaustFanOn,
    String kumbungName = 'Kumbung 01',
    bool isOnline = true,
    int activeBatchCount = 0,
  }) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty || _isThinking) return;

    _talkTimer?.cancel();
    _moodResetTimer?.cancel();
    await _voiceService.stop();

    final recentHistory = _messages
        .where((m) => m.id != 'welcome' && !m.isError)
        .toList();
    final contextHistory = recentHistory.length > 8
        ? recentHistory.sublist(recentHistory.length - 8)
        : recentHistory;

    _messages.add(
      MikoMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: trimmed,
        isUser: true,
        timestamp: DateTime.now(),
      ),
    );

    _isThinking = true;
    _isTalking = false;
    _mood = MikoMood.thinking;
    _reactionHint = 'Hmm, cek data sensor...';
    notifyListeners();

    try {
      final reply = await _aiService.askMiko(
        question: trimmed,
        temperature: temperature,
        humidity: humidity,
        mistMakerOn: mistMakerOn,
        exhaustFanOn: exhaustFanOn,
        kumbungName: kumbungName,
        isOnline: isOnline,
        activeBatchCount: activeBatchCount,
        history: contextHistory
            .map((m) => (isUser: m.isUser, text: m.text))
            .toList(),
      );
      _messages.add(
        MikoMessage(
          id: '${DateTime.now().millisecondsSinceEpoch}_bot',
          text: reply,
          isUser: false,
          timestamp: DateTime.now(),
        ),
      );

      _isThinking = false;
      _mood = _detectMood(trimmed, reply);
      _isTalking = true;
      _reactionHint = null;
      _lastVoiceError = null;
      notifyListeners();

      if (_voiceEnabled && _voiceService.isConfigured) {
        await _playVoice(reply);
      } else {
        _scheduleTalkFallback(reply.length);
      }
      return;
    } catch (e) {
      debugPrint('MikoAI error: $e');
      _messages.add(
        MikoMessage(
          id: '${DateTime.now().millisecondsSinceEpoch}_err',
          text: 'Maaf, Miko lagi kesulitan terhubung. Coba cek API key atau koneksi ya.',
          isUser: false,
          timestamp: DateTime.now(),
          isError: true,
        ),
      );
      _isThinking = false;
      _isTalking = false;
      _mood = MikoMood.shy;
      _reactionHint = 'Koneksi terputus...';
      _moodResetTimer = Timer(const Duration(seconds: 3), _resetToIdle);
    }

    notifyListeners();
  }

  Future<void> speakText(String text) async {
    _talkTimer?.cancel();
    _moodResetTimer?.cancel();
    _lastVoiceError = null;

    if (!_voiceService.isConfigured) {
      _lastVoiceError = 'ELEVENLABS_API_KEY belum terdeteksi (jalankan dengan --dart-define-from-file=env.json)';
      notifyListeners();
      return;
    }

    _isTalking = true;
    notifyListeners();
    await _playVoice(text);
  }

  Future<void> _playVoice(String text) async {
    try {
      await _voiceService.speak(
        text,
        speed: _speechRate,
        onComplete: _finishTalking,
      );
    } catch (e) {
      debugPrint('MikoVoice error: $e');
      _lastVoiceError = e.toString();
      notifyListeners();
      _scheduleTalkFallback(text.length);
    }
  }

  void _scheduleTalkFallback(int replyLength) {
    final talkMs = (replyLength * 32).clamp(1500, 3800);
    _talkTimer = Timer(Duration(milliseconds: talkMs), _finishTalking);
  }

  void _finishTalking() {
    if (!_isTalking && _mood == MikoMood.idle) return;
    _isTalking = false;
    notifyListeners();
    if (_mood != MikoMood.idle) {
      _moodResetTimer?.cancel();
      _moodResetTimer = Timer(
        const Duration(milliseconds: 2400),
        _resetToIdle,
      );
    }
  }

  MikoMood _detectMood(String userText, String replyText) {
    final combined = '${userText.toLowerCase()} ${replyText.toLowerCase()}';

    const shyKeywords = [
      'terima kasih',
      'makasih',
      'sama-sama',
      'cantik',
      'lucu',
      'imut',
      'malu',
    ];
    for (final k in shyKeywords) {
      if (combined.contains(k)) return MikoMood.shy;
    }

    const happyKeywords = [
      'halo',
      'hai',
      'aman',
      'optimal',
      'baik',
      'panen',
      'subur',
      'bagus',
      'hebat',
    ];
    for (final k in happyKeywords) {
      if (combined.contains(k)) return MikoMood.happy;
    }

    return MikoMood.idle;
  }

  void triggerTapReaction() {
    if (_isThinking) return;
    _talkTimer?.cancel();
    _moodResetTimer?.cancel();

    const reactions = [
      (MikoMood.happy, 'Siap pantau kumbung!'),
      (MikoMood.happy, 'Cek kelembapan yuk!'),
      (MikoMood.shy, 'Ehh, jangan dicolek~'),
      (MikoMood.happy, 'Semoga panennya subur!'),
    ];
    final picked = reactions[_tapIndex % reactions.length];
    _tapIndex++;

    _isTalking = false;
    _mood = picked.$1;
    _reactionHint = picked.$2;
    _interactionTick++;
    notifyListeners();

    _moodResetTimer = Timer(const Duration(milliseconds: 2400), _resetToIdle);
  }

  void _resetToIdle() {
    _mood = MikoMood.idle;
    _reactionHint = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _talkTimer?.cancel();
    _moodResetTimer?.cancel();
    _voiceService.dispose();
    super.dispose();
  }
}
