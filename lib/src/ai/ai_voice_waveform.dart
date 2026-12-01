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

/// Symmetric Spatial Acoustic Studio voice visualizer featuring a centered
/// focal holographic [AiPrismOrb] with expanding sonar shockwave rings, left &
/// right mirrored dual-layer spectrum wings, a continuous glowing harmonic
/// aurora silk ribbon flowing behind the orb, a live acoustic telemetry strip
/// (status pill, animated dB & frequency readout, and clock), and an optional
/// live transcript caption bar.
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
    this.transcript,
    this.showTelemetry = true,
    this.sampleRateLabel = '48 kHz',
  });

  /// Controlled voice state. When `null`, tapping the focal orb toggles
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

  /// Optional live caption / transcript displayed in a frosted strip below the
  /// acoustic telemetry readout.
  final String? transcript;

  /// Whether to render the live animated dB & sample-rate telemetry pill.
  final bool showTelemetry;

  /// Sample-rate string rendered in the acoustic telemetry pill.
  final String sampleRateLabel;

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

  int _computeDbReadout(List<double> bars, double blend) {
    if (blend < 0.05 || bars.isEmpty) return -60;
    double sum = 0;
    for (final v in bars) {
      sum += v;
    }
    final avg = (sum / bars.length).clamp(0.05, 1.0);
    final liveDb = (-30.0 + avg * 26.0).round().clamp(-32, -3);
    return (-60 + (liveDb + 60) * blend).round();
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
    final effectiveLiveBlend =
        disableAnimations ? (_isLive ? 1.0 : 0.0) : _liveBlend;

    final stateTint = widget.activeColor ?? (isSpeaking ? ai.violet : ai.cyan);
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
    final idealStageWidth = math.max(
      300.0,
      barNaturalWidth + (widget.showMicButton ? 118.0 : 28.0),
    );
    final stageHeight = math.max(widget.height + 36.0, 82.0);
    final dbValue = _computeDbReadout(displayBars, effectiveLiveBlend);

    final borderProgress =
        disableAnimations ? 0.12 : (_timeSeconds * 0.22) % 1.0;
    final pulse = disableAnimations
        ? 0.75
        : 0.5 + 0.5 * math.sin(_timeSeconds * (isSpeaking ? 5.2 : 3.6));

    final surfaceBase = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark
          ? (0.48 + 0.38 * effectiveLiveBlend)
          : (0.36 + 0.34 * effectiveLiveBlend),
    )!;

    final haloBorderColor = _isLive
        ? stateTint.withValues(alpha: theme.isDark ? 0.65 : 0.50)
        : (_micHovered
            ? ai.cyan.withValues(alpha: theme.isDark ? 0.50 : 0.42)
            : theme.border);

    final haloFill = _isLive
        ? stateTint.withValues(alpha: theme.isDark ? 0.18 : 0.12)
        : (_micHovered
            ? ai.cyan.withValues(alpha: theme.isDark ? 0.12 : 0.08)
            : theme.surfaceElevated);

    final hasTelemetryRow =
        widget.showStatusLabel || widget.showTelemetry || (widget.showTimer && _isLive);
    final hasTranscript =
        widget.transcript != null && widget.transcript!.trim().isNotEmpty;

    return LayoutBuilder(
      builder: (context, constraints) {
        final resolvedWidth = constraints.maxWidth.isFinite
            ? math.min(constraints.maxWidth, math.max(idealStageWidth + 28, 380.0))
            : idealStageWidth + 28;

        return RepaintBoundary(
          child: SizedBox(
            width: resolvedWidth,
            child: CustomPaint(
              foregroundPainter: AiNeuralBorderPainter(
                progress: borderProgress,
                colors: widget.activeColor != null
                    ? [
                        widget.activeColor!,
                        ai.violet,
                        ai.emerald,
                        widget.activeColor!,
                      ]
                    : ai.spectrum,
                radius: theme.borderRadiusLg,
                strokeWidth: 1.5,
                intensity: effectiveLiveBlend * (theme.isDark ? 0.85 : 0.68),
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: surfaceBase,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(
                        surfaceBase,
                        stateTint,
                        (theme.isDark ? 0.09 : 0.05) *
                            (0.35 + 0.65 * effectiveLiveBlend),
                      )!,
                      surfaceBase,
                      Color.lerp(
                        surfaceBase,
                        isSpeaking ? ai.cyan : ai.violet,
                        (theme.isDark ? 0.08 : 0.05) *
                            (0.35 + 0.65 * effectiveLiveBlend),
                      )!,
                    ],
                  ),
                  borderRadius: theme.borderRadiusLg,
                  border: Border.all(
                    color: _isLive
                        ? stateTint.withValues(alpha: theme.isDark ? 0.26 : 0.20)
                        : theme.border,
                  ),
                  boxShadow: _isLive
                      ? [
                          BoxShadow(
                            color: stateTint.withValues(
                              alpha: (theme.isDark ? 0.20 : 0.11) *
                                  effectiveLiveBlend,
                            ),
                            blurRadius: 26,
                            spreadRadius: -4,
                          ),
                        ]
                      : null,
                ),
                child: ClipRRect(
                  borderRadius: theme.borderRadiusLg,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Symmetric Spatial Acoustic Stage:
                      //    Aurora silk ribbon + Sonar shockwave rings +
                      //    Mirrored L/R Spectrum Wings + Centered Focal Orb
                      SizedBox(
                        height: stageHeight,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _SpatialAcousticStagePainter(
                                  bars: displayBars,
                                  barWidth: widget.barWidth,
                                  barGap: widget.barGap,
                                  ai: ai,
                                  customActiveColor: widget.activeColor,
                                  idleColor: theme.mutedForeground
                                      .withValues(alpha: 0.36),
                                  isLive: _isLive,
                                  isSpeaking: isSpeaking,
                                  isDark: theme.isDark,
                                  phase: disableAnimations ? 0.0 : _timeSeconds,
                                  liveBlend: effectiveLiveBlend,
                                  centerClearanceRadius:
                                      widget.showMicButton ? 40.0 : 0.0,
                                ),
                              ),
                            ),
                            if (widget.showMicButton)
                              MouseRegion(
                                cursor: SystemMouseCursors.click,
                                onEnter: (_) =>
                                    setState(() => _micHovered = true),
                                onExit: (_) =>
                                    setState(() => _micHovered = false),
                                child: GestureDetector(
                                  onTap: _handleMicTap,
                                  behavior: HitTestBehavior.opaque,
                                  child: AnimatedContainer(
                                    duration: disableAnimations
                                        ? Duration.zero
                                        : const Duration(milliseconds: 180),
                                    width: 60,
                                    height: 60,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: haloFill,
                                      border: Border.all(
                                        color: haloBorderColor,
                                        width: _isLive ? 1.5 : 1.0,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: stateTint.withValues(
                                            alpha: _isLive
                                                ? (theme.isDark
                                                    ? 0.28 + 0.16 * pulse
                                                    : 0.18 + 0.10 * pulse)
                                                : (_micHovered
                                                    ? (theme.isDark ? 0.18 : 0.12)
                                                    : 0.0),
                                          ),
                                          blurRadius: _isLive ? 22 : 14,
                                          spreadRadius: _isLive ? 1.5 : 0,
                                        ),
                                      ],
                                    ),
                                    alignment: Alignment.center,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      clipBehavior: Clip.none,
                                      children: [
                                        AiPrismOrb(
                                          size: 48,
                                          active: _isLive,
                                          speaking: isSpeaking,
                                        ),
                                        Positioned(
                                          right: 0,
                                          bottom: 0,
                                          child: Container(
                                            width: 18,
                                            height: 18,
                                            decoration: BoxDecoration(
                                              color: theme.isDark
                                                  ? const Color(0xFF0E1117)
                                                  : theme.surface,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: _isLive
                                                    ? stateTint.withValues(
                                                        alpha: 0.85,
                                                      )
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
                                              color: _isLive
                                                  ? readableTint
                                                  : theme.foreground,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                      // 2. Live Acoustic Telemetry & Transcript Strip
                      if (hasTelemetryRow || hasTranscript)
                        Container(
                          padding: const EdgeInsets.fromLTRB(14, 9, 14, 11),
                          decoration: BoxDecoration(
                            color: Color.lerp(
                              theme.surfaceElevated,
                              ai.surfaceTint,
                              theme.isDark ? 0.60 : 0.45,
                            )!
                                .withValues(alpha: theme.isDark ? 0.56 : 0.68),
                            border: Border(
                              top: BorderSide(
                                color: _isLive
                                    ? stateTint.withValues(
                                        alpha: theme.isDark ? 0.24 : 0.18,
                                      )
                                    : theme.border.withValues(
                                        alpha: theme.isDark ? 0.55 : 0.65,
                                      ),
                              ),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (hasTelemetryRow)
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    if (widget.showStatusLabel)
                                      Wrap(
                                        spacing: 7,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7.5,
                                              vertical: 2.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _isLive
                                                  ? stateTint.withValues(
                                                      alpha: theme.isDark
                                                          ? 0.18
                                                          : 0.12,
                                                    )
                                                  : theme.surfaceElevated,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: _isLive
                                                    ? stateTint.withValues(
                                                        alpha: theme.isDark
                                                            ? 0.46
                                                            : 0.36,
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
                                                              color: stateTint
                                                                  .withValues(
                                                                alpha: 0.45 +
                                                                    0.4 * pulse,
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
                                          Text(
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
                                        ],
                                      ),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        if (widget.showTelemetry)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: theme.surface.withValues(
                                                alpha:
                                                    theme.isDark ? 0.65 : 0.88,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: Border.all(
                                                color: _isLive
                                                    ? stateTint.withValues(
                                                        alpha: 0.30,
                                                      )
                                                    : theme.border,
                                              ),
                                            ),
                                            child: Text(
                                              '$dbValue dB · ${widget.sampleRateLabel}',
                                              style: TextStyle(
                                                color: _isLive
                                                    ? theme.foreground
                                                    : theme.mutedForeground,
                                                fontSize: 10,
                                                fontFamily: 'monospace',
                                                fontWeight: FontWeight.w600,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ),
                                        if (widget.showTimer && _isLive)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6.5,
                                              vertical: 2.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: theme.surfaceElevated,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: Border.all(
                                                color: stateTint.withValues(
                                                  alpha: 0.28,
                                                ),
                                              ),
                                            ),
                                            child: Text(
                                              _formatClock(_elapsedSeconds),
                                              style: TextStyle(
                                                color: readableTint,
                                                fontSize: 10,
                                                fontFamily: 'monospace',
                                                fontWeight: FontWeight.w700,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              if (hasTranscript) ...[
                                if (hasTelemetryRow) const SizedBox(height: 8),
                                _LiveTranscriptCaptionBar(
                                  transcript: widget.transcript!,
                                  accent: stateTint,
                                  isLive: _isLive,
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LiveTranscriptCaptionBar extends StatelessWidget {
  const _LiveTranscriptCaptionBar({
    required this.transcript,
    required this.accent,
    required this.isLive,
  });

  final String transcript;
  final Color accent;
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: theme.surface.withValues(alpha: theme.isDark ? 0.65 : 0.88),
        borderRadius: theme.borderRadiusSm,
        border: Border.all(
          color: isLive
              ? accent.withValues(alpha: theme.isDark ? 0.30 : 0.22)
              : theme.border,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.subtitles_outlined,
            size: 13,
            color: isLive ? accent : theme.mutedForeground,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) {
                return const LinearGradient(
                  colors: [
                    Color(0x66FFFFFF),
                    Color(0xFFFFFFFF),
                    Color(0xFFFFFFFF),
                    Color(0x88FFFFFF),
                  ],
                  stops: [0.0, 0.05, 0.92, 1.0],
                ).createShader(bounds);
              },
              child: Text(
                transcript,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.foreground,
                  fontSize: 12,
                  height: 1.4,
                  letterSpacing: -0.05,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpatialAcousticStagePainter extends CustomPainter {
  const _SpatialAcousticStagePainter({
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
    required this.centerClearanceRadius,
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
  final double centerClearanceRadius;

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

    final center = Offset(size.width / 2, size.height / 2);
    final centerY = center.dy;
    final spectrumColors = _gradientColors;
    final fullRect = Offset.zero & size;

    // 0. Radial studio glow behind focal orb
    if (liveBlend > 0.02) {
      final glowRadius = math.min(size.width * 0.42, size.height * 1.15);
      canvas.drawCircle(
        center,
        glowRadius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              spectrumColors[0].withValues(
                alpha: (isDark ? 0.22 : 0.13) * liveBlend,
              ),
              spectrumColors[1].withValues(
                alpha: (isDark ? 0.10 : 0.06) * liveBlend,
              ),
              spectrumColors[1].withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: glowRadius)),
      );
    }

    // 1. Expanding sonar shockwave rings radiating outward from focal orb
    if (centerClearanceRadius > 0 && liveBlend > 0.04) {
      const ringCount = 3;
      final maxRingRadius = math.min(size.width * 0.34, size.height * 0.68);
      final minRingRadius = centerClearanceRadius * 0.78;
      final speed = isSpeaking ? 0.65 : 0.48;

      for (var r = 0; r < ringCount; r++) {
        final progress = (phase * speed + r / ringCount) % 1.0;
        final radius =
            minRingRadius + (maxRingRadius - minRingRadius) * progress;
        final fade = math.pow(1.0 - progress, 1.5).toDouble() * liveBlend;
        final ringColor =
            Color.lerp(spectrumColors[0], spectrumColors[1], progress)!;

        canvas.drawCircle(
          center,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4 * (1.0 - progress * 0.4)
            ..color = ringColor.withValues(
              alpha: (isDark ? 0.48 : 0.34) * fade,
            ),
        );
      }
    }

    // 2. Subtle hairline acoustic horizon across the studio stage
    canvas.drawLine(
      Offset(12, centerY),
      Offset(size.width - 12, centerY),
      Paint()
        ..shader = LinearGradient(
          colors: [
            spectrumColors[0].withValues(alpha: 0.0),
            (isLive ? spectrumColors[0] : idleColor).withValues(
              alpha: isLive ? (isDark ? 0.24 : 0.16) : 0.20,
            ),
            (isLive ? spectrumColors[1] : idleColor).withValues(
              alpha: isLive ? (isDark ? 0.24 : 0.16) : 0.20,
            ),
            spectrumColors[2].withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.22, 0.78, 1.0],
        ).createShader(fullRect)
        ..strokeWidth = 1.0,
    );

    // 3. Continuous glowing harmonic aurora silk ribbon flowing behind the orb
    double energySum = 0;
    for (final v in bars) {
      energySum += v.clamp(0.08, 1.0);
    }
    final avgEnergy = (energySum / bars.length).clamp(0.16, 1.0);
    final ribbonBlend = math.max(liveBlend, 0.18);
    final maxRibbonAmp =
        (size.height * 0.34) * (isLive ? avgEnergy : 0.24) * ribbonBlend;

    const samples = 64;
    final primaryWave = Path();
    final secondaryWave = Path();
    final ribbonFill = Path();
    final upperPoints = <Offset>[];
    final lowerPoints = <Offset>[];

    final speedA = isSpeaking ? 5.2 : 3.8;
    final speedB = isSpeaking ? 3.2 : 5.4;

    for (var s = 0; s <= samples; s++) {
      final t = s / samples;
      final x = 10 + t * (size.width - 20);
      final env = math.sin(t * math.pi);
      final y1 = centerY +
          math.sin(t * math.pi * 4.0 - phase * speedA) * maxRibbonAmp * env;
      final y2 = centerY +
          math.sin(t * math.pi * 3.0 + phase * speedB + 1.2) *
              (maxRibbonAmp * 0.66) *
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

    canvas.drawPath(
      ribbonFill,
      Paint()
        ..style = PaintingStyle.fill
        ..shader = LinearGradient(
          colors: [
            spectrumColors[0].withValues(alpha: 0.0),
            spectrumColors[0].withValues(
              alpha: (isDark ? 0.20 : 0.13) * ribbonBlend,
            ),
            spectrumColors[1].withValues(
              alpha: (isDark ? 0.24 : 0.15) * ribbonBlend,
            ),
            spectrumColors[2].withValues(
              alpha: (isDark ? 0.18 : 0.11) * ribbonBlend,
            ),
            spectrumColors[2].withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
        ).createShader(fullRect),
    );

    if (liveBlend > 0.04) {
      canvas.drawPath(
        primaryWave,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.2)
          ..shader = LinearGradient(
            colors: [
              spectrumColors[0].withValues(alpha: 0.0),
              spectrumColors[0].withValues(alpha: 0.50 * liveBlend),
              spectrumColors[1].withValues(alpha: 0.62 * liveBlend),
              spectrumColors[2].withValues(alpha: 0.50 * liveBlend),
              spectrumColors[2].withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.18, 0.5, 0.82, 1.0],
          ).createShader(fullRect),
      );
    }

    canvas.drawPath(
      primaryWave,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isLive ? 1.6 : 1.0
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true
        ..shader = LinearGradient(
          colors: [
            spectrumColors[0].withValues(alpha: 0.0),
            (isLive ? Colors.white : spectrumColors[0]).withValues(
              alpha: (isDark ? 0.78 : 0.62) * ribbonBlend,
            ),
            spectrumColors[1].withValues(alpha: 0.84 * ribbonBlend),
            spectrumColors[2].withValues(alpha: 0.78 * ribbonBlend),
            spectrumColors[2].withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.22, 0.5, 0.8, 1.0],
        ).createShader(fullRect),
    );

    canvas.drawPath(
      secondaryWave,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true
        ..shader = LinearGradient(
          colors: [
            spectrumColors[2].withValues(alpha: 0.0),
            spectrumColors[1].withValues(
              alpha: (isDark ? 0.46 : 0.32) * ribbonBlend,
            ),
            spectrumColors[0].withValues(
              alpha: (isDark ? 0.42 : 0.28) * ribbonBlend,
            ),
            spectrumColors[0].withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.32, 0.68, 1.0],
        ).createShader(fullRect),
    );

    // 4. Symmetric Left & Right Mirrored Dual-Layer Spectrum Wings
    final halfCount = math.max(1, (bars.length / 2).floor());
    final sidePadding = 16.0;
    final wingAvailableWidth = math.max(
      12.0,
      (size.width / 2) - centerClearanceRadius - sidePadding,
    );
    final rawWingWidth =
        (halfCount * barWidth) + (math.max(0, halfCount - 1) * barGap);
    final scale =
        rawWingWidth > wingAvailableWidth ? wingAvailableWidth / rawWingWidth : 1.0;
    final effectiveBarW = math.max(1.8, barWidth * scale);
    final effectiveGap = math.max(1.4, barGap * scale);
    final maxBarHeight = math.max(8.0, size.height - 20.0);

    final leftWingRect = Rect.fromLTWH(
      sidePadding,
      0,
      wingAvailableWidth,
      size.height,
    );
    final rightWingRect = Rect.fromLTWH(
      center.dx + centerClearanceRadius,
      0,
      wingAvailableWidth,
      size.height,
    );

    final leftShader = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [spectrumColors[2], spectrumColors[1], spectrumColors[0]],
    ).createShader(leftWingRect);

    final rightShader = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [spectrumColors[0], spectrumColors[1], spectrumColors[2]],
    ).createShader(rightWingRect);

    final glowPaint = Paint()
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.2);
    final barPaint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final capPaint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    for (var i = 0; i < halfCount; i++) {
      // Sample from center outward so highest acoustic energy hugs the focal orb
      final normWing = halfCount <= 1 ? 0.0 : i / (halfCount - 1);
      final wingTaper = 1.0 - 0.38 * normWing;
      final sampleIdx =
          ((0.5 - normWing * 0.45) * (bars.length - 1)).round().clamp(
                0,
                bars.length - 1,
              );
      final mirrorIdx = (bars.length - 1 - sampleIdx).clamp(0, bars.length - 1);
      final leftLevel = (bars[sampleIdx].clamp(0.08, 1.0) * wingTaper).clamp(
        0.08,
        1.0,
      );
      final rightLevel = (bars[mirrorIdx].clamp(0.08, 1.0) * wingTaper).clamp(
        0.08,
        1.0,
      );

      final offsetFromCenter =
          centerClearanceRadius + 6.0 + i * (effectiveBarW + effectiveGap);
      final leftX = center.dx - offsetFromCenter - effectiveBarW;
      final rightX = center.dx + offsetFromCenter;

      if (leftX >= sidePadding - 2) {
        _paintBar(
          canvas: canvas,
          x: leftX,
          centerY: centerY,
          barW: effectiveBarW,
          maxBarHeight: maxBarHeight,
          level: leftLevel,
          shader: leftShader,
          glowPaint: glowPaint,
          barPaint: barPaint,
          capPaint: capPaint,
          capColor: spectrumColors[0],
        );
      }

      if (rightX + effectiveBarW <= size.width - sidePadding + 2) {
        _paintBar(
          canvas: canvas,
          x: rightX,
          centerY: centerY,
          barW: effectiveBarW,
          maxBarHeight: maxBarHeight,
          level: rightLevel,
          shader: rightShader,
          glowPaint: glowPaint,
          barPaint: barPaint,
          capPaint: capPaint,
          capColor: spectrumColors[0],
        );
      }
    }
  }

  void _paintBar({
    required Canvas canvas,
    required double x,
    required double centerY,
    required double barW,
    required double maxBarHeight,
    required double level,
    required Shader shader,
    required Paint glowPaint,
    required Paint barPaint,
    required Paint capPaint,
    required Color capColor,
  }) {
    final h = math.max(barW * 1.4, maxBarHeight * level);
    final top = centerY - h / 2;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, top, barW, h),
      Radius.circular(barW / 2),
    );

    if (liveBlend > 0.05) {
      if (level > 0.22) {
        glowPaint
          ..shader = shader
          ..color = Colors.white.withValues(
            alpha: (liveBlend * (isDark ? 0.52 : 0.28) * level).clamp(0.0, 1.0),
          );
        canvas.drawRRect(rrect, glowPaint);
      }

      barPaint
        ..shader = shader
        ..color = Colors.white.withValues(
          alpha: (0.44 + 0.56 * level).clamp(0.0, 1.0),
        );
      canvas.drawRRect(rrect, barPaint);

      // Luminous specular peak dot above tall active bars
      if (level > 0.36 && h > 16) {
        capPaint.color = (isDark ? Colors.white : capColor).withValues(
          alpha: (0.65 * liveBlend * level).clamp(0.0, 1.0),
        );
        canvas.drawCircle(
          Offset(x + barW / 2, top - 3.2),
          barW * 0.42,
          capPaint,
        );
      }
    } else {
      barPaint
        ..shader = null
        ..color = idleColor;
      canvas.drawRRect(rrect, barPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpatialAcousticStagePainter oldDelegate) => true;
}
