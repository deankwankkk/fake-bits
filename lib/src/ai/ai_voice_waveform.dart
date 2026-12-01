import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Audio activity state rendered by [AiVoiceWaveform].
enum AiVoiceState {
  idle,
  listening,
  speaking,
}

/// Live animated multi-bar voice recording / AI audio speaking visualizer with
/// an interactive mic toggle and smooth frequency bar interpolation.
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

  /// Controlled voice state. When `null`, tapping the mic button toggles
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
        target = 0.12 + 0.05 * envelope;
      } else if (state == AiVoiceState.listening) {
        final wave1 = math.sin(_timeSeconds * 6.4 + i * 0.52);
        final wave2 = math.sin(_timeSeconds * 10.7 - i * 0.85);
        final wave3 = math.cos(_timeSeconds * 3.8 + i * 0.31);
        final combined = (0.45 * wave1 + 0.35 * wave2 + 0.20 * wave3) * 0.5 + 0.5;
        target = 0.14 + (0.84 * combined * (0.28 + 0.72 * envelope));
      } else {
        // Speaking: smoother, slightly more rhythmic vocal cadence.
        final cadence = 0.55 + 0.45 * math.sin(_timeSeconds * 3.2);
        final wave1 = math.sin(_timeSeconds * 8.2 - i * 0.44);
        final wave2 = math.sin(_timeSeconds * 5.1 + i * 0.68);
        final combined = (0.6 * wave1 + 0.4 * wave2) * 0.5 + 0.5;
        target = 0.16 + (0.82 * combined * cadence * (0.32 + 0.68 * envelope));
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

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final state = _activeState;
    final liveColor = widget.activeColor ??
        (state == AiVoiceState.speaking ? theme.accent : theme.primary);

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
                ? 0.15 + 0.06 * env
                : 0.24 + 0.62 * env;
          })
        : _currentBars;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: theme.borderRadiusLg,
        border: Border.all(
          color: _isLive
              ? liveColor.withValues(alpha: theme.isDark ? 0.45 : 0.35)
              : theme.border,
        ),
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
                      : const Duration(milliseconds: 160),
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _isLive
                        ? liveColor
                        : (_micHovered
                            ? theme.surfaceHover
                            : theme.surfaceElevated),
                    borderRadius: BorderRadius.circular(theme.radiusMd),
                    border: Border.all(
                      color: _isLive
                          ? theme.border.withValues(alpha: 0.0)
                          : (_micHovered ? theme.borderStrong : theme.border),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    state == AiVoiceState.listening
                        ? Icons.stop_rounded
                        : state == AiVoiceState.speaking
                            ? Icons.graphic_eq_rounded
                            : Icons.mic_none_rounded,
                    size: 18,
                    color: _isLive ? theme.primaryForeground : theme.foreground,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.showStatusLabel || widget.showTimer)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.showStatusLabel) ...[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: _isLive ? liveColor : theme.mutedForeground,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            statusText,
                            style: TextStyle(
                              color: _isLive
                                  ? theme.foreground
                                  : theme.mutedForeground,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                        if (widget.showTimer && _isLive) ...[
                          const SizedBox(width: 10),
                          Text(
                            _formatClock(_elapsedSeconds),
                            style: TextStyle(
                              color: theme.mutedForeground,
                              fontSize: 11,
                              fontFamily: 'monospace',
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                SizedBox(
                  height: widget.height,
                  width: (widget.barCount * widget.barWidth) +
                      ((widget.barCount - 1) * widget.barGap),
                  child: CustomPaint(
                    painter: _WaveformBarsPainter(
                      bars: displayBars,
                      barWidth: widget.barWidth,
                      barGap: widget.barGap,
                      activeColor: liveColor,
                      idleColor: theme.mutedForeground.withValues(alpha: 0.4),
                      isLive: _isLive,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WaveformBarsPainter extends CustomPainter {
  const _WaveformBarsPainter({
    required this.bars,
    required this.barWidth,
    required this.barGap,
    required this.activeColor,
    required this.idleColor,
    required this.isLive,
  });

  final List<double> bars;
  final double barWidth;
  final double barGap;
  final Color activeColor;
  final Color idleColor;
  final bool isLive;

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty) return;
    final centerY = size.height / 2;
    final maxBarHeight = size.height - 4;
    final totalWidth = (bars.length * barWidth) + ((bars.length - 1) * barGap);
    final startX = math.max(0.0, (size.width - totalWidth) / 2);

    final paint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < bars.length; i++) {
      final level = bars[i].clamp(0.08, 1.0);
      final h = math.max(barWidth, maxBarHeight * level);
      final x = startX + i * (barWidth + barGap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, centerY - h / 2, barWidth, h),
        Radius.circular(barWidth / 2),
      );

      paint.color = isLive
          ? activeColor.withValues(alpha: (0.45 + 0.55 * level).clamp(0.0, 1.0))
          : idleColor;
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformBarsPainter oldDelegate) => true;
}
