import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Audio activity state rendered by [AiVoiceWaveform].
enum AiVoiceState {
  idle,
  listening,
  speaking,
}

/// Live animated multi-bar voice recording / AI audio speaking visualizer with
/// an interactive living [AiPrismOrb] toggle, dual-layer neural acoustic
/// spectrum + harmonic ribbon, and smooth frequency bar interpolation.
class AiVoiceWaveform extends StatefulWidget {
  const AiVoiceWaveform({
    super.key,
    this.state,
    this.onToggleMic,
    this.amplitudes,
    this.barCount = 28,
    this.barWidth = 3.0,
    this.barGap = 3.5,
    this.height = 44,
    this.showMicButton = true,
    this.showStatusLabel = true,
    this.showTimer = true,
    this.idleLabel = 'Tap mic to speak',
    this.listeningLabel = 'Listening...',
    this.speakingLabel = 'Speaking...',
    this.activeColor,
  });

  /// Controlled voice state. When `null`, tapping the orb button toggles
  /// internal state between [AiVoiceState.idle] and [AiVoiceState.listening].
  final AiVoiceState? state;
  final ValueChanged<bool>? onToggleMic;

  /// Optional external normalized amplitude levels (`0.0..1.0`). When `null`,
  /// organic multi-harmonic frequency motion is synthesized automatically.
  final List<double>? amplitudes;

  final int barCount;
  final double barWidth;
  final double barGap;
  final double height;
  final bool showMicButton;
  final bool showStatusLabel;
  final bool showTimer;
  final String idleLabel;
  final String listeningLabel;
  final String speakingLabel;
  final Color? activeColor;

  @override
  State<AiVoiceWaveform> createState() => _AiVoiceWaveformState();
}

class _AiVoiceWaveformState extends State<AiVoiceWaveform>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late List<double> _currentBars;
  AiVoiceState _localState = AiVoiceState.idle;
  double _timeSeconds = 0;
  double _liveBlend = 0;
  Duration? _lastTick;
  Timer? _clockTimer;
  int _elapsedSeconds = 0;
  bool _micHovered = false;

  AiVoiceState get _activeState => widget.state ?? _localState;
  bool get _isLive => _activeState != AiVoiceState.idle;

  @override
  void initState() {
    super.initState();
    _currentBars = List<double>.filled(widget.barCount, 0.14);
    _liveBlend = _isLive ? 1.0 : 0.0;
    _ticker = createTicker(_onTick)..start();
    if (_isLive) {
      _startClock();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations && _ticker.isActive) {
      _ticker.stop();
      _lastTick = null;
      _liveBlend = _isLive ? 1.0 : 0.0;
    } else if (!disableAnimations && !_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(covariant AiVoiceWaveform oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.barCount != widget.barCount) {
      _currentBars = List<double>.filled(widget.barCount, 0.14);
    }
    final wasLive = (oldWidget.state ?? _localState) != AiVoiceState.idle;
    if (wasLive != _isLive) {
      if (_isLive) {
        _elapsedSeconds = 0;
        _startClock();
      } else {
        _stopClock();
      }
      final disableAnimations =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (disableAnimations) {
        _liveBlend = _isLive ? 1.0 : 0.0;
      }
    }
  }

  @override
  void dispose() {
    _stopClock();
    _ticker.dispose();
    super.dispose();
  }

  void _startClock() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _elapsedSeconds++);
      }
    });
  }

  void _stopClock() {
    _clockTimer?.cancel();
    _clockTimer = null;
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == null
        ? 0.016
        : ((elapsed - _lastTick!).inMicroseconds / 1000000.0).clamp(0.0, 0.05);
    _lastTick = elapsed;
    _timeSeconds += dt;

    final smoothing = 1.0 - math.exp(-dt * 12.0);
    final blendSmoothing = 1.0 - math.exp(-dt * 7.5);
    final targetBlend = _isLive ? 1.0 : 0.0;
    _liveBlend += (targetBlend - _liveBlend) * blendSmoothing;
    if ((_liveBlend - targetBlend).abs() < 0.002) {
      _liveBlend = targetBlend;
    }

    final state = _activeState;
    final external = widget.amplitudes;

    for (var i = 0; i < _currentBars.length; i++) {
      final normX = _currentBars.length <= 1
          ? 0.5
          : i / (_currentBars.length - 1);
      final envelope = math.sin(normX * math.pi);

      double target;
      if (external != null && external.isNotEmpty) {
        final sampleIndex =
            ((normX * (external.length - 1)).round()).clamp(0, external.length - 1);
        target = external[sampleIndex].clamp(0.08, 1.0);
      } else if (state == AiVoiceState.idle) {
        final idleBreath = 0.5 + 0.5 * math.sin(_timeSeconds * 1.8 + i * 0.25);
        target = 0.11 + (0.04 + 0.04 * idleBreath) * envelope;
      } else if (state == AiVoiceState.listening) {
        final wave1 = math.sin(_timeSeconds * 6.4 + i * 0.52);
        final wave2 = math.sin(_timeSeconds * 10.7 - i * 0.85);
        final wave3 = math.cos(_timeSeconds * 3.8 + i * 0.31);
        final combined =
            (0.45 * wave1 + 0.35 * wave2 + 0.20 * wave3) * 0.5 + 0.5;
        target = 0.14 + (0.84 * combined * (0.28 + 0.72 * envelope));
      } else {
        // Speaking: smoother, richer rhythmic vocal cadence.
        final cadence = 0.56 + 0.44 * math.sin(_timeSeconds * 3.4);
        final wave1 = math.sin(_timeSeconds * 8.2 - i * 0.44);
        final wave2 = math.sin(_timeSeconds * 5.1 + i * 0.68);
        final wave3 = math.cos(_timeSeconds * 11.4 - i * 0.26);
        final combined =
            (0.52 * wave1 + 0.34 * wave2 + 0.14 * wave3) * 0.5 + 0.5;
        target =
            0.16 + (0.82 * combined * cadence * (0.32 + 0.68 * envelope));
      }

      _currentBars[i] += (target - _currentBars[i]) * smoothing;
    }

    if (mounted) {
      setState(() {});
    }
  }

  void _handleMicTap() {
    final nextListening = _activeState == AiVoiceState.idle;
    if (widget.state == null) {
      setState(() {
        _localState = nextListening ? AiVoiceState.listening : AiVoiceState.idle;
        if (nextListening) {
          _elapsedSeconds = 0;
          _startClock();
        } else {
          _stopClock();
        }
      });
    }
    widget.onToggleMic?.call(nextListening);
  }

  String _formatClock(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Color _readableAccent(Color color, bool isDark) {
    if (isDark) return color;
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness(math.min(hsl.lightness, 0.40)).toColor();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final state = _activeState;
    final isSpeaking = state == AiVoiceState.speaking;
    final effectiveLiveBlend = disableAnimations ? (_isLive ? 1.0 : 0.0) : _liveBlend;

    final stateTint = widget.activeColor ??
        (isSpeaking ? ai.violet : ai.cyan);
    final readableTint = _readableAccent(stateTint, theme.isDark);

    final statusPillText = switch (state) {
      AiVoiceState.idle => 'VOICE READY',
      AiVoiceState.listening => 'LIVE LISTENING',
      AiVoiceState.speaking => 'AI SPEAKING',
    };

    final statusText = switch (state) {
      AiVoiceState.idle => widget.idleLabel,
      AiVoiceState.listening => widget.listeningLabel,
      AiVoiceState.speaking => widget.speakingLabel,
    };

    final displayBars = disableAnimations
        ? List<double>.generate(widget.barCount, (i) {
            final t = widget.barCount <= 1 ? 0.5 : i / (widget.barCount - 1);
            final env = math.sin(t * math.pi);
            return state == AiVoiceState.idle
                ? 0.14 + 0.06 * env
                : 0.24 + 0.62 * env;
          })
        : _currentBars;

    final barNaturalWidth = (widget.barCount * widget.barWidth) +
        ((widget.barCount - 1) * widget.barGap);

    final borderProgress = disableAnimations ? 0.12 : (_timeSeconds * 0.22) % 1.0;
    final pulse = disableAnimations
        ? 0.75
        : 0.5 + 0.5 * math.sin(_timeSeconds * (isSpeaking ? 5.2 : 3.6));

    final surfaceBase = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark ? (0.45 + 0.40 * effectiveLiveBlend) : (0.35 + 0.35 * effectiveLiveBlend),
    )!;

    final haloBorderColor = _isLive
        ? stateTint.withValues(alpha: theme.isDark ? 0.58 : 0.45)
        : (_micHovered
            ? ai.cyan.withValues(alpha: theme.isDark ? 0.45 : 0.38)
            : theme.border);

    final haloFill = _isLive
        ? stateTint.withValues(alpha: theme.isDark ? 0.16 : 0.10)
        : (_micHovered
            ? ai.cyan.withValues(alpha: theme.isDark ? 0.10 : 0.07)
            : theme.surfaceElevated);

    return RepaintBoundary(
      child: CustomPaint(
        foregroundPainter: AiNeuralBorderPainter(
          progress: borderProgress,
          colors: widget.activeColor != null
              ? [widget.activeColor!, ai.violet, ai.emerald, widget.activeColor!]
              : ai.spectrum,
          radius: theme.borderRadiusLg,
          strokeWidth: 1.5,
          intensity: effectiveLiveBlend * (theme.isDark ? 0.85 : 0.68),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: surfaceBase,
            gradient: _isLive
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(
                        surfaceBase,
                        stateTint,
                        theme.isDark ? 0.08 : 0.05,
                      )!,
                      surfaceBase,
                      Color.lerp(
                        surfaceBase,
                        isSpeaking ? ai.cyan : ai.violet,
                        theme.isDark ? 0.07 : 0.04,
                      )!,
                    ],
                  )
                : null,
            borderRadius: theme.borderRadiusLg,
            border: Border.all(
              color: _isLive
                  ? stateTint.withValues(alpha: theme.isDark ? 0.24 : 0.20)
                  : theme.border,
            ),
            boxShadow: _isLive
                ? [
                    BoxShadow(
                      color: stateTint.withValues(
                        alpha: (theme.isDark ? 0.18 : 0.10) * effectiveLiveBlend,
                      ),
                      blurRadius: 24,
                      spreadRadius: -4,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.showMicButton) ...[
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  onEnter: (_) => setState(() => _micHovered = true),
                  onExit: (_) => setState(() => _micHovered = false),
                  child: GestureDetector(
                    onTap: _handleMicTap,
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: haloFill,
                        border: Border.all(
                          color: haloBorderColor,
                          width: _isLive ? 1.4 : 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: stateTint.withValues(
                              alpha: _isLive
                                  ? (theme.isDark
                                      ? 0.24 + 0.14 * pulse
                                      : 0.16 + 0.08 * pulse)
                                  : (_micHovered
                                      ? (theme.isDark ? 0.16 : 0.10)
                                      : 0.0),
                            ),
                            blurRadius: _isLive ? 18 : 12,
                            spreadRadius: _isLive ? 1 : 0,
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          AiPrismOrb(
                            size: 46,
                            active: _isLive,
                            speaking: isSpeaking,
                          ),
                          Positioned(
                            right: 1,
                            bottom: 1,
                            child: Container(
                              width: 17,
                              height: 17,
                              decoration: BoxDecoration(
                                color: theme.isDark
                                    ? const Color(0xFF0E1117)
                                    : theme.surface,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _isLive
                                      ? stateTint.withValues(alpha: 0.85)
                                      : theme.borderStrong,
                                  width: 1.1,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                state == AiVoiceState.listening
                                    ? Icons.stop_rounded
                                    : isSpeaking
                                        ? Icons.graphic_eq_rounded
                                        : Icons.mic_none_rounded,
                                size: 10.5,
                                color: _isLive ? readableTint : theme.foreground,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
              ],
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.showStatusLabel || widget.showTimer)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.showStatusLabel) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: _isLive
                                      ? stateTint.withValues(
                                          alpha: theme.isDark ? 0.16 : 0.11,
                                        )
                                      : theme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: _isLive
                                        ? stateTint.withValues(
                                            alpha: theme.isDark ? 0.42 : 0.34,
                                          )
                                        : theme.border,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: _isLive
                                            ? stateTint
                                            : theme.mutedForeground,
                                        shape: BoxShape.circle,
                                        boxShadow: _isLive
                                            ? [
                                                BoxShadow(
                                                  color: stateTint.withValues(
                                                    alpha: 0.45 + 0.4 * pulse,
                                                  ),
                                                  blurRadius: 6,
                                                  spreadRadius: 0.8,
                                                ),
                                              ]
                                            : null,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      statusPillText,
                                      style: TextStyle(
                                        color: _isLive
                                            ? readableTint
                                            : theme.mutedForeground,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.65,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  statusText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _isLive
                                        ? theme.foreground
                                        : theme.mutedForeground,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                            if (widget.showTimer && _isLive) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                    color: stateTint.withValues(alpha: 0.25),
                                  ),
                                ),
                                child: Text(
                                  _formatClock(_elapsedSeconds),
                                  style: TextStyle(
                                    color: readableTint,
                                    fontSize: 10.5,
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: barNaturalWidth,
                        minWidth: math.min(barNaturalWidth, 80),
                      ),
                      child: SizedBox(
                        height: widget.height,
                        width: barNaturalWidth,
                        child: CustomPaint(
                          painter: _WaveformBarsPainter(
                            bars: displayBars,
                            barWidth: widget.barWidth,
                            barGap: widget.barGap,
                            ai: ai,
                            customActiveColor: widget.activeColor,
                            idleColor:
                                theme.mutedForeground.withValues(alpha: 0.36),
                            isLive: _isLive,
                            isSpeaking: isSpeaking,
                            isDark: theme.isDark,
                            phase: disableAnimations ? 0.0 : _timeSeconds,
                            liveBlend: effectiveLiveBlend,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WaveformBarsPainter extends CustomPainter {
  const _WaveformBarsPainter({
    required this.bars,
    required this.barWidth,
    required this.barGap,
    required this.ai,
    required this.customActiveColor,
    required this.idleColor,
    required this.isLive,
    required this.isSpeaking,
    required this.isDark,
    required this.phase,
    required this.liveBlend,
  });

  final List<double> bars;
  final double barWidth;
  final double barGap;
  final AiNeuralColors ai;
  final Color? customActiveColor;
  final Color idleColor;
  final bool isLive;
  final bool isSpeaking;
  final bool isDark;
  final double phase;
  final double liveBlend;

  List<Color> get _gradientColors {
    if (customActiveColor != null) {
      return [customActiveColor!, ai.violet, ai.emerald];
    }
    return isSpeaking
        ? [ai.violet, ai.cyan, ai.emerald]
        : [ai.cyan, ai.violet, ai.emerald];
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty || size.isEmpty) return;
    final centerY = size.height / 2;
    final maxBarHeight = math.max(4.0, size.height - 6);
    final totalWidth = (bars.length * barWidth) + ((bars.length - 1) * barGap);
    final scale = totalWidth > size.width ? size.width / totalWidth : 1.0;
    final effectiveBarW = barWidth * scale;
    final effectiveGap = barGap * scale;
    final renderedWidth =
        (bars.length * effectiveBarW) + ((bars.length - 1) * effectiveGap);
    final startX = math.max(0.0, (size.width - renderedWidth) / 2);

    final gradientRect = Rect.fromLTWH(startX, 0, renderedWidth, size.height);
    final spectrumColors = _gradientColors;

    // Subtle hairline neural acoustic horizon
    canvas.drawLine(
      Offset(startX, centerY),
      Offset(startX + renderedWidth, centerY),
      Paint()
        ..color = isLive
            ? spectrumColors[0].withValues(alpha: isDark ? 0.18 : 0.14)
            : idleColor.withValues(alpha: 0.22)
        ..strokeWidth = 1.0,
    );

    // Layer 1: Mirrored rounded spectrum bars with gradient + soft bloom glow
    final barShader = LinearGradient(
      colors: spectrumColors,
    ).createShader(gradientRect);

    final glowPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = barShader
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5);

    final barPaint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    double energySum = 0;

    for (var i = 0; i < bars.length; i++) {
      final level = bars[i].clamp(0.08, 1.0);
      energySum += level;
      final h = math.max(effectiveBarW, maxBarHeight * level);
      final x = startX + i * (effectiveBarW + effectiveGap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, centerY - h / 2, effectiveBarW, h),
        Radius.circular(effectiveBarW / 2),
      );

      if (liveBlend > 0.05) {
        // Soft luminous bloom behind active bars
        if (level > 0.24) {
          glowPaint.color = Colors.white.withValues(
            alpha: (liveBlend * (isDark ? 0.55 : 0.30) * level).clamp(0.0, 1.0),
          );
          canvas.drawRRect(rect, glowPaint);
        }

        // Vibrant horizontal gradient bar
        barPaint
          ..shader = barShader
          ..color = Colors.white.withValues(
            alpha: (0.42 + 0.58 * level).clamp(0.0, 1.0),
          );
        canvas.drawRRect(rect, barPaint);
      } else {
        barPaint
          ..shader = null
          ..color = idleColor;
        canvas.drawRRect(rect, barPaint);
      }
    }

    // Layer 2: Silky translucent flowing harmonic sine-wave ribbon when live
    if (liveBlend > 0.02 && renderedWidth > 12) {
      final avgEnergy = (energySum / bars.length).clamp(0.18, 1.0);
      final maxRibbonAmp = (size.height * 0.38) * avgEnergy * liveBlend;
      const samples = 56;

      final primaryWave = Path();
      final secondaryWave = Path();
      final ribbonFill = Path();
      final upperPoints = <Offset>[];
      final lowerPoints = <Offset>[];

      final speedA = isSpeaking ? 5.6 : 4.2;
      final speedB = isSpeaking ? 3.4 : 6.1;

      for (var s = 0; s <= samples; s++) {
        final t = s / samples;
        final x = startX + t * renderedWidth;
        final env = math.sin(t * math.pi);
        final y1 = centerY +
            math.sin(t * math.pi * 4.0 - phase * speedA) *
                maxRibbonAmp *
                env;
        final y2 = centerY +
            math.sin(t * math.pi * 3.0 + phase * speedB + 1.1) *
                (maxRibbonAmp * 0.68) *
                env;

        upperPoints.add(Offset(x, y1));
        lowerPoints.add(Offset(x, y2));

        if (s == 0) {
          primaryWave.moveTo(x, y1);
          secondaryWave.moveTo(x, y2);
        } else {
          primaryWave.lineTo(x, y1);
          secondaryWave.lineTo(x, y2);
        }
      }

      ribbonFill.moveTo(upperPoints.first.dx, upperPoints.first.dy);
      for (var i = 1; i < upperPoints.length; i++) {
        ribbonFill.lineTo(upperPoints[i].dx, upperPoints[i].dy);
      }
      for (var i = lowerPoints.length - 1; i >= 0; i--) {
        ribbonFill.lineTo(lowerPoints[i].dx, lowerPoints[i].dy);
      }
      ribbonFill.close();

      // Translucent silk ribbon interior fill
      canvas.drawPath(
        ribbonFill,
        Paint()
          ..style = PaintingStyle.fill
          ..shader = LinearGradient(
            colors: [
              spectrumColors[0].withValues(alpha: 0.0),
              spectrumColors[0].withValues(
                alpha: (isDark ? 0.22 : 0.14) * liveBlend,
              ),
              spectrumColors[1].withValues(
                alpha: (isDark ? 0.26 : 0.16) * liveBlend,
              ),
              spectrumColors[2].withValues(
                alpha: (isDark ? 0.20 : 0.12) * liveBlend,
              ),
              spectrumColors[2].withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
          ).createShader(gradientRect),
      );

      // Soft ribbon glow stroke
      canvas.drawPath(
        primaryWave,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0)
          ..shader = LinearGradient(
            colors: [
              spectrumColors[0].withValues(alpha: 0.0),
              spectrumColors[0].withValues(alpha: 0.55 * liveBlend),
              spectrumColors[1].withValues(alpha: 0.65 * liveBlend),
              spectrumColors[2].withValues(alpha: 0.55 * liveBlend),
              spectrumColors[2].withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.18, 0.5, 0.82, 1.0],
          ).createShader(gradientRect),
      );

      // Crisp harmonic primary silk line
      canvas.drawPath(
        primaryWave,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.65
          ..strokeCap = StrokeCap.round
          ..isAntiAlias = true
          ..shader = LinearGradient(
            colors: [
              spectrumColors[0].withValues(alpha: 0.0),
              Colors.white.withValues(alpha: (isDark ? 0.82 : 0.68) * liveBlend),
              spectrumColors[1].withValues(alpha: 0.90 * liveBlend),
              spectrumColors[2].withValues(alpha: 0.85 * liveBlend),
              spectrumColors[2].withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.22, 0.5, 0.8, 1.0],
          ).createShader(gradientRect),
      );

      // Counter-phase translucent secondary harmonic thread
      canvas.drawPath(
        secondaryWave,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..strokeCap = StrokeCap.round
          ..isAntiAlias = true
          ..shader = LinearGradient(
            colors: [
              spectrumColors[2].withValues(alpha: 0.0),
              spectrumColors[1].withValues(
                alpha: (isDark ? 0.52 : 0.36) * liveBlend,
              ),
              spectrumColors[0].withValues(
                alpha: (isDark ? 0.48 : 0.32) * liveBlend,
              ),
              spectrumColors[0].withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.32, 0.68, 1.0],
          ).createShader(gradientRect),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformBarsPainter oldDelegate) => true;
}
