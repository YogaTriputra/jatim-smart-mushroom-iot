import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../providers/budidaya_provider.dart';
import '../providers/iot_provider.dart';
import '../providers/miko_provider.dart';
import '../widgets/miko_animated_stage.dart';
import '../widgets/miko_avatar.dart';
import '../widgets/typing_bubble.dart';

class MikoScreen extends StatefulWidget {
  const MikoScreen({super.key});

  @override
  State<MikoScreen> createState() => _MikoScreenState();
}

class _MikoScreenState extends State<MikoScreen> {
  final _ctrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  final List<String> _chips = const [
    'Ringkas kondisi kumbung',
    'Kenapa kelembapan naik?',
    'Tips fase pinhead',
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 80), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _send([String? preset]) {
    final text = preset ?? _ctrl.text;
    final miko = context.read<MikoProvider>();
    final iot = context.read<IotProvider>();
    final activeBatches = context.read<BudidayaProvider>().batches.length;
    if (text.trim().isEmpty || miko.isThinking) return;

    if (preset == null) _ctrl.clear();
    _scrollToBottom();
    miko
        .sendQuestion(
          question: text,
          temperature: iot.sensor.temperature,
          humidity: iot.sensor.humidity,
          mistMakerOn: iot.actuator.mistMaker,
          exhaustFanOn: iot.actuator.exhaustFan,
          kumbungName: iot.selectedKumbung,
          isOnline: iot.isOnline,
          activeBatchCount: activeBatches,
        )
        .then((_) {
          _scrollToBottom();
          if (!mounted) return;
          final voiceErr = miko.lastVoiceError;
          if (voiceErr != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Gagal memutar suara: $voiceErr')),
            );
          }
        });
  }

  @override
  Widget build(BuildContext context) {
    final miko = context.watch<MikoProvider>();
    final iot = context.watch<IotProvider>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(iot, miko),
            MikoAnimatedStage(
              mood: miko.mood,
              isTalking: miko.isTalking,
              isTyping: miko.isThinking,
              interactionTick: miko.interactionTick,
              reactionHint: miko.reactionHint,
              onTap: miko.triggerTapReaction,
            ),
            Expanded(
              child: ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                itemCount: miko.messages.length + (miko.isThinking ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i == miko.messages.length) return const TypingBubble();
                  return _buildAnimatedBubble(miko.messages[i]);
                },
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: _chips.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) => ActionChip(
                  label: Text(
                    _chips[i],
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.borderSubtle),
                  shape: const StadiumBorder(),
                  onPressed: () => _send(_chips[i]),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 4, 6, 4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        onSubmitted: (_) => _send(),
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Tanya Miko soal kumbung...',
                          hintStyle: TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: miko.isThinking ? null : () => _send(),
                      visualDensity: VisualDensity.compact,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                      ),
                      icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(IotProvider iot, MikoProvider miko) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const MikoAvatar(size: 34),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Miko Asisten',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    miko.isThinking
                        ? 'Sedang menganalisis...'
                        : '${iot.selectedKumbung} • ${iot.sensor.temperature.toStringAsFixed(1)}°C • ${iot.sensor.humidity.toInt()}% RH',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          IconButton(
            tooltip: miko.voiceEnabled ? 'Suara aktif' : 'Suara nonaktif',
            onPressed: () async {
              final next = !miko.voiceEnabled;
              await miko.setVoiceEnabled(next);
              if (!mounted) return;
              if (next && !miko.hasVoiceKey) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Isi ELEVENLABS_API_KEY di env.json agar suara ElevenLabs aktif',
                    ),
                  ),
                );
              }
            },
            icon: Icon(
              miko.voiceEnabled
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_outlined,
              size: 20,
              color: miko.voiceEnabled ? AppColors.primary : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedBubble(MikoMessage msg) {
    final timeStr =
        '${msg.timestamp.hour.toString().padLeft(2, '0')}:${msg.timestamp.minute.toString().padLeft(2, '0')}';

    return TweenAnimationBuilder<double>(
      key: ValueKey(msg.id),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (_, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - value)),
          child: child,
        ),
      ),
      child: msg.isUser ? _userBubble(msg, timeStr) : _botBubble(msg, timeStr),
    );
  }

  Widget _userBubble(MikoMessage msg, String timeStr) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.76,
        ),
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: const BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              msg.text,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.onPrimary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              timeStr,
              style: TextStyle(
                fontSize: 10,
                color: AppColors.onPrimary.withAlpha(180),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _botBubble(MikoMessage msg, String timeStr) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const MikoAvatar(size: 32),
          const SizedBox(width: 10),
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.76,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: msg.isError ? AppColors.errorBg : AppColors.surface,
                border: Border.all(
                  color: msg.isError
                      ? const Color(0xFFF5D5D3)
                      : AppColors.borderSubtle,
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                  bottomLeft: Radius.circular(4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    msg.text,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: msg.isError
                          ? AppColors.error
                          : AppColors.textPrimary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        timeStr,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: 10),
                      InkWell(
                        onTap: () async {
                          final miko = context.read<MikoProvider>();
                          await miko.speakText(msg.text);
                          if (!mounted) return;
                          final err = miko.lastVoiceError;
                          if (err != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Suara gagal: $err')),
                            );
                          }
                        },
                        child: const Icon(
                          Icons.volume_up_outlined,
                          size: 14,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: 10),
                      InkWell(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: msg.text));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Teks disalin'),
                              duration: Duration(seconds: 1),
                            ),
                          );
                        },
                        child: const Icon(
                          Icons.copy_rounded,
                          size: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
