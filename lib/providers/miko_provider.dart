import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/miko_ai_service.dart';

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
  final _aiService = MikoAiService();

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
  MikoMood _mood = MikoMood.idle;
  int _interactionTick = 0;
  String? _reactionHint;
  int _tapIndex = 0;
  Timer? _talkTimer;
  Timer? _moodResetTimer;

  List<MikoMessage> get messages => List.unmodifiable(_messages);
  bool get isThinking => _isThinking;
  bool get isTalking => _isTalking;
  MikoMood get mood => _mood;
  int get interactionTick => _interactionTick;
  String? get reactionHint => _reactionHint;

  Future<void> sendQuestion({
    required String question,
    required double temperature,
    required double humidity,
    required bool mistMakerOn,
    required bool exhaustFanOn,
  }) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty || _isThinking) return;

    _talkTimer?.cancel();
    _moodResetTimer?.cancel();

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

      final talkMs = (reply.length * 32).clamp(1500, 3800);
      _talkTimer = Timer(Duration(milliseconds: talkMs), () {
        _isTalking = false;
        notifyListeners();
        if (_mood != MikoMood.idle) {
          _moodResetTimer = Timer(
            const Duration(milliseconds: 2400),
            _resetToIdle,
          );
        }
      });
    } catch (_) {
      _messages.add(
        MikoMessage(
          id: '${DateTime.now().millisecondsSinceEpoch}_err',
          text: 'Maaf, Miko lagi kesulitan terhubung. Coba lagi sebentar ya.',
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
    super.dispose();
  }
}
