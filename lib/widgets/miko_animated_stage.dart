import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../providers/miko_provider.dart';

enum _MikoPose { clasped, wave, open }

class MikoAnimatedStage extends StatefulWidget {
  final MikoMood mood;
  final bool isTalking;
  final bool isTyping;
  final int interactionTick;
  final String? reactionHint;
  final VoidCallback onTap;

  const MikoAnimatedStage({
    super.key,
    required this.mood,
    required this.isTalking,
    required this.isTyping,
    required this.interactionTick,
    required this.onTap,
    this.reactionHint,
  });

  @override
  State<MikoAnimatedStage> createState() => _MikoAnimatedStageState();
}

class _MikoAnimatedStageState extends State<MikoAnimatedStage>
    with TickerProviderStateMixin {
  static const _claspedIdle = 'assets/images/miko_anim/miko_clasped_idle.png';
  static const _claspedBlink = 'assets/images/miko_anim/miko_clasped_blink.png';
  static const _claspedTalkA = 'assets/images/miko_anim/miko_clasped_talk_a.png';
  static const _claspedTalkO = 'assets/images/miko_anim/miko_clasped_talk_o.png';
  static const _claspedHappy = 'assets/images/miko_anim/miko_clasped_happy.png';
  static const _claspedShy = 'assets/images/miko_anim/miko_clasped_shy.png';
  static const _claspedThinking =
      'assets/images/miko_anim/miko_clasped_thinking.png';

  static const _waveArm = 'assets/images/miko_anim/miko_wave_arm.png';
  static const _waveIdle = 'assets/images/miko_anim/miko_wave_idle.png';
  static const _waveHappy = 'assets/images/miko_anim/miko_wave_happy.png';
  static const _waveTalkA = 'assets/images/miko_anim/miko_wave_talk_a.png';
  static const _waveTalkO = 'assets/images/miko_anim/miko_wave_talk_o.png';

  static const _armLeft = 'assets/images/miko_anim/miko_arm_left.png';
  static const _armRight = 'assets/images/miko_anim/miko_arm_right.png';
  static const _openThinking = 'assets/images/miko_anim/miko_thinking.png';
  static const _openTalkA = 'assets/images/miko_anim/miko_talk_a.png';
  static const _openTalkO = 'assets/images/miko_anim/miko_talk_o.png';
  static const _openIdle = 'assets/images/miko_anim/miko_idle.png';

  static const _allAssets = [
    _claspedIdle,
    _claspedBlink,
    _claspedTalkA,
    _claspedTalkO,
    _claspedHappy,
    _claspedShy,
    _claspedThinking,
    _waveArm,
    _waveIdle,
    _waveHappy,
    _waveTalkA,
    _waveTalkO,
    _armLeft,
    _armRight,
    _openThinking,
    _openTalkA,
    _openTalkO,
    _openIdle,
  ];

  static const _waveArmPivot = Alignment(0.332, 0.227);
  static const _leftArmPivot = Alignment(-0.324, 0.266);
  static const _rightArmPivot = Alignment(0.348, 0.266);

  late final AnimationController _breathController;
  late final AnimationController _waveController;
  late final AnimationController _talkGestureController;

  final Random _random = Random();
  Timer? _blinkScheduleTimer;
  Timer? _blinkCloseTimer;
  Timer? _talkFrameTimer;
  Timer? _wavePoseTimer;

  bool _isBlinking = false;
  bool _isWavingPose = false;
  int _talkFrameIndex = 0;
  int _talkStyleIndex = 0;
  bool _collapsed = false;
  bool _precached = false;

  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat(reverse: true);

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _talkGestureController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _scheduleNextBlink();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _triggerWavePose(durationMs: 1650);
    });

    if (widget.isTalking) {
      _startTalkLoop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      for (final path in _allAssets) {
        precacheImage(AssetImage(path), context);
      }
    }
  }

  @override
  void didUpdateWidget(covariant MikoAnimatedStage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isTalking && !oldWidget.isTalking) {
      _talkStyleIndex++;
      _startTalkLoop();
    } else if (!widget.isTalking && oldWidget.isTalking) {
      _stopTalkLoop();
    }

    if (widget.interactionTick != oldWidget.interactionTick) {
      if (widget.mood == MikoMood.shy) {
        _isWavingPose = false;
        _waveController.forward(from: 0);
      } else {
        _triggerWavePose(durationMs: 1700);
      }
    }

    if (widget.mood == MikoMood.happy && oldWidget.mood != MikoMood.happy) {
      _triggerWavePose(durationMs: 1900);
    }

    if (widget.isTyping && !oldWidget.isTyping) {
      _wavePoseTimer?.cancel();
      if (_isWavingPose) setState(() => _isWavingPose = false);
    }
  }

  void _triggerWavePose({int durationMs = 1700}) {
    _wavePoseTimer?.cancel();
    setState(() => _isWavingPose = true);
    _waveController.forward(from: 0);
    _wavePoseTimer = Timer(Duration(milliseconds: durationMs), () {
      if (!mounted) return;
      setState(() => _isWavingPose = false);
    });
  }

  void _scheduleNextBlink() {
    _blinkScheduleTimer?.cancel();
    final delayMs = 2500 + _random.nextInt(2400);
    _blinkScheduleTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted) return;
      if (!widget.isTalking &&
          !_isWavingPose &&
          widget.mood == MikoMood.idle &&
          !_collapsed) {
        setState(() => _isBlinking = true);
        _blinkCloseTimer?.cancel();
        _blinkCloseTimer = Timer(const Duration(milliseconds: 135), () {
          if (!mounted) return;
          setState(() => _isBlinking = false);
          _scheduleNextBlink();
        });
      } else {
        _scheduleNextBlink();
      }
    });
  }

  void _startTalkLoop() {
    _talkFrameTimer?.cancel();
    _talkFrameIndex = 0;
    _talkGestureController.repeat(reverse: true);
    _talkFrameTimer = Timer.periodic(const Duration(milliseconds: 135), (_) {
      if (!mounted) return;
      setState(() {
        _talkFrameIndex = (_talkFrameIndex + 1) % 4;
      });
    });
  }

  void _stopTalkLoop() {
    _talkFrameTimer?.cancel();
    _talkFrameTimer = null;
    _talkGestureController.animateTo(
      0,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
    if (_talkFrameIndex != 0) {
      setState(() => _talkFrameIndex = 0);
    }
  }

  _MikoPose _activePose() {
    if (widget.isTyping || widget.mood == MikoMood.thinking) {
      return _MikoPose.open;
    }
    if (_isWavingPose) {
      return _MikoPose.wave;
    }
    if (widget.isTalking) {
      if (widget.mood == MikoMood.happy) return _MikoPose.wave;
      if (widget.mood == MikoMood.shy) return _MikoPose.clasped;
      return _talkStyleIndex.isEven ? _MikoPose.clasped : _MikoPose.open;
    }
    return _MikoPose.clasped;
  }

  String _claspedAsset() {
    if (widget.isTyping || widget.mood == MikoMood.thinking) {
      return _claspedThinking;
    }
    if (widget.isTalking) {
      const cycle = [_claspedTalkA, _claspedTalkO, _claspedTalkA, _claspedIdle];
      return cycle[_talkFrameIndex];
    }
    switch (widget.mood) {
      case MikoMood.happy:
        return _claspedHappy;
      case MikoMood.shy:
        return _claspedShy;
      case MikoMood.thinking:
        return _claspedThinking;
      case MikoMood.idle:
        return _isBlinking ? _claspedBlink : _claspedIdle;
    }
  }

  String _waveBodyAsset() {
    if (widget.isTalking) {
      const cycle = [_waveTalkA, _waveTalkO, _waveTalkA, _waveIdle];
      return cycle[_talkFrameIndex];
    }
    if (widget.mood == MikoMood.happy || _isWavingPose) {
      return _waveHappy;
    }
    return _waveIdle;
  }

  String _openBodyAsset() {
    if (widget.isTyping || widget.mood == MikoMood.thinking) {
      return _openThinking;
    }
    if (widget.isTalking) {
      const cycle = [_openTalkA, _openTalkO, _openTalkA, _openIdle];
      return cycle[_talkFrameIndex];
    }
    return _openIdle;
  }

  String _statusLabel() {
    if (widget.isTyping) return 'Menganalisis...';
    if (widget.isTalking) return 'Menjawab...';
    if (_isWavingPose) return 'Halo~';
    switch (widget.mood) {
      case MikoMood.happy:
        return 'Senang';
      case MikoMood.thinking:
        return 'Berpikir';
      case MikoMood.shy:
        return 'Malu~';
      case MikoMood.idle:
        return 'Tap Miko!';
    }
  }

  Widget _buildPoseContent({
    required _MikoPose pose,
    required double breath,
    required double waveT,
    required double talkG,
  }) {
    switch (pose) {
      case _MikoPose.clasped:
        return Image.asset(
          _claspedAsset(),
          key: const ValueKey('pose_clasped'),
          fit: BoxFit.contain,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
        );

      case _MikoPose.wave:
        final waveSwing = waveT > 0 && waveT < 1
            ? sin(waveT * pi * 6) * (1.0 - waveT * 0.25) * 0.16
            : sin(breath * pi * 2) * 0.09;
        return Stack(
          key: const ValueKey('pose_wave'),
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            Transform.rotate(
              angle: waveSwing,
              alignment: _waveArmPivot,
              child: Image.asset(
                _waveArm,
                fit: BoxFit.contain,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
              ),
            ),
            Image.asset(
              _waveBodyAsset(),
              fit: BoxFit.contain,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
            ),
          ],
        );

      case _MikoPose.open:
        final idleLeft = (breath - 0.5) * 0.08;
        final idleRight = -(breath - 0.5) * 0.08;
        final talkLeft = widget.isTalking ? 0.06 + talkG * 0.14 : 0.0;
        final talkRight = widget.isTalking ? -0.08 - (1 - talkG) * 0.16 : 0.0;
        final thinkRight =
            (widget.isTyping || widget.mood == MikoMood.thinking) ? -0.20 : 0.0;
        return Stack(
          key: const ValueKey('pose_open'),
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            Transform.rotate(
              angle: idleLeft + talkLeft,
              alignment: _leftArmPivot,
              child: Image.asset(
                _armLeft,
                fit: BoxFit.contain,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
              ),
            ),
            Transform.rotate(
              angle: idleRight + talkRight + thinkRight,
              alignment: _rightArmPivot,
              child: Image.asset(
                _armRight,
                fit: BoxFit.contain,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
              ),
            ),
            Image.asset(
              _openBodyAsset(),
              fit: BoxFit.contain,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
            ),
          ],
        );
    }
  }

  @override
  void dispose() {
    _blinkScheduleTimer?.cancel();
    _blinkCloseTimer?.cancel();
    _talkFrameTimer?.cancel();
    _wavePoseTimer?.cancel();
    _breathController.dispose();
    _waveController.dispose();
    _talkGestureController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomFadeColor = AppColors.surface.withAlpha(240);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        height: _collapsed ? 44 : 186,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.successBg,
              AppColors.surface,
            ],
          ),
          border: Border.all(
            color: AppColors.border,
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: _collapsed
              ? InkWell(
                  onTap: () => setState(() => _collapsed = false),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Tampilkan Miko (${_statusLabel()})',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.expand_more_rounded,
                          size: 20,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                )
              : Stack(
                  children: [
                    Positioned(
                      left: -24,
                      top: -24,
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary.withAlpha(18),
                        ),
                      ),
                    ),
                    Positioned(
                      right: -18,
                      bottom: -28,
                      child: Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary.withAlpha(14),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: -16,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: widget.onTap,
                        child: Center(
                          child: AnimatedBuilder(
                            animation: Listenable.merge([
                              _breathController,
                              _waveController,
                              _talkGestureController,
                            ]),
                            builder: (context, _) {
                              final breath = Curves.easeInOut
                                  .transform(_breathController.value);
                              final waveT = _waveController.value;
                              final talkG = Curves.easeInOut
                                  .transform(_talkGestureController.value);

                              final breathY = -breath * 2.5;
                              final scaleY = 1.0 + breath * 0.013;
                              final hop = sin(waveT * pi) * -4.5;
                              final bodyTilt = (breath - 0.5) * 0.014 -
                                  sin(waveT * pi) * 0.024;

                              final pose = _activePose();
                              const double spriteSize = 194;

                              return Transform.translate(
                                offset: Offset(0, breathY + hop),
                                child: Transform.rotate(
                                  angle: bodyTilt,
                                  alignment: Alignment.bottomCenter,
                                  child: Transform.scale(
                                    scaleX: 1.0,
                                    scaleY: scaleY,
                                    alignment: Alignment.bottomCenter,
                                    child: SizedBox(
                                      width: spriteSize,
                                      height: spriteSize,
                                      child: AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 200),
                                        switchInCurve: Curves.easeOut,
                                        switchOutCurve: Curves.easeIn,
                                        child: _buildPoseContent(
                                          pose: pose,
                                          breath: breath,
                                          waveT: waveT,
                                          talkG: talkG,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 18,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                bottomFadeColor.withAlpha(0),
                                bottomFadeColor,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface.withAlpha(235),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.border,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: widget.isTyping || widget.isTalking
                                    ? AppColors.primary
                                    : AppColors.success,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _statusLabel(),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (widget.reactionHint != null)
                      Positioned(
                        left: 12,
                        bottom: 10,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Container(
                            key: ValueKey(widget.reactionHint),
                            constraints: const BoxConstraints(maxWidth: 145),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface.withAlpha(240),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.border,
                                width: 1,
                              ),
                            ),
                            child: Text(
                              widget.reactionHint!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      right: 4,
                      top: 2,
                      child: IconButton(
                        tooltip: 'Sembunyikan panggung Miko',
                        onPressed: () => setState(() => _collapsed = true),
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.expand_less_rounded,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
