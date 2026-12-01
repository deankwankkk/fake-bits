import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Active session mode for [BitsPomodoroWidget].
enum BitsPomodoroMode { focus, shortBreak }

/// Interactive circular Focus Timer micro-widget with an animated radial
/// progress ring, Focus (25:00) / Short Break (05:00) switcher, and live
/// countdown Start / Pause / Reset controls.
class BitsPomodoroWidget extends StatefulWidget {
  const BitsPomodoroWidget({
    super.key,
    this.focusDuration = const Duration(minutes: 25),
    this.shortBreakDuration = const Duration(minutes: 5),
    this.initialMode = BitsPomodoroMode.focus,
    this.onModeChanged,
    this.onComplete,
    this.ringSize = 148,
    this.width,
  });

  final Duration focusDuration;
  final Duration shortBreakDuration;
  final BitsPomodoroMode initialMode;
  final ValueChanged<BitsPomodoroMode>? onModeChanged;
  final ValueChanged<BitsPomodoroMode>? onComplete;
  final double ringSize;
  final double? width;

  @override
  State<BitsPomodoroWidget> createState() => _BitsPomodoroWidgetState();
}

class _BitsPomodoroWidgetState extends State<BitsPomodoroWidget> {
  late BitsPomodoroMode _mode;
  late Duration _remaining;
  bool _running = false;
  int _completedSessions = 0;
  Timer? _timer;

  Duration get _totalDuration => _mode == BitsPomodoroMode.focus
      ? widget.focusDuration
      : widget.shortBreakDuration;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _remaining = _totalDuration;
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remaining.inSeconds <= 1) {
        _timer?.cancel();
        _timer = null;
        final finishedMode = _mode;
        setState(() {
          _running = false;
          _remaining = Duration.zero;
          if (finishedMode == BitsPomodoroMode.focus) {
            _completedSessions = (_completedSessions + 1) % 5;
          }
        });
        widget.onComplete?.call(finishedMode);
      } else {
        setState(() {
          _remaining = Duration(seconds: _remaining.inSeconds - 1);
        });
      }
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    _timer = null;
    setState(() => _running = false);
  }

  void _toggleRun() {
    if (_running) {
      _pauseTimer();
    } else {
      if (_remaining == Duration.zero) {
        _remaining = _totalDuration;
      }
      _startTimer();
    }
  }

  void _reset() {
    _timer?.cancel();
    _timer = null;
    setState(() {
      _running = false;
      _remaining = _totalDuration;
    });
  }

  void _switchMode(BitsPomodoroMode next) {
    if (_mode == next) return;
    _timer?.cancel();
    _timer = null;
    setState(() {
      _mode = next;
      _running = false;
      _remaining = _totalDuration;
    });
    widget.onModeChanged?.call(next);
  }

  String _formattedClock(Duration d) {
    final secs = d.inSeconds.clamp(0, 35999);
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final totalSecs = math.max(1, _totalDuration.inSeconds);
    final targetProgress =
        ((totalSecs - _remaining.inSeconds) / totalSecs).clamp(0.0, 1.0);
    final ringColor = _mode == BitsPomodoroMode.focus
        ? theme.primary
        : theme.success;

    final statusLabel = _remaining == Duration.zero
        ? 'COMPLETE'
        : (_running
            ? (_mode == BitsPomodoroMode.focus ? 'FOCUSING' : 'RESTING')
            : (_remaining == _totalDuration ? 'READY' : 'PAUSED'));

    return LayoutBuilder(
      builder: (context, constraints) {
        final resolvedWidth = widget.width ??
            (constraints.maxWidth.isFinite ? null : 280.0);
        return Container(
          width: resolvedWidth,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: theme.borderRadiusLg,
            border: Border.all(color: theme.border, width: 1),
          ),
          child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Segmented Focus / Short Break switcher.
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: theme.surfaceElevated,
              borderRadius: theme.borderRadiusSm,
              border: Border.all(color: theme.border, width: 1),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _ModeTab(
                    label: 'Focus',
                    active: _mode == BitsPomodoroMode.focus,
                    theme: theme,
                    onTap: () => _switchMode(BitsPomodoroMode.focus),
                  ),
                ),
                const SizedBox(width: 3),
                Expanded(
                  child: _ModeTab(
                    label: 'Short Break',
                    active: _mode == BitsPomodoroMode.shortBreak,
                    theme: theme,
                    onTap: () => _switchMode(BitsPomodoroMode.shortBreak),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          // Radial studio ring.
          Center(
            child: SizedBox(
              width: widget.ringSize,
              height: widget.ringSize,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: targetProgress),
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                builder: (context, progress, child) {
                  return CustomPaint(
                    painter: _PomodoroRingPainter(
                      progress: progress,
                      trackColor: theme.border,
                      progressColor: ringColor,
                      tickColor: theme.mutedForeground.withValues(alpha: 0.25),
                      surfaceColor: theme.surface,
                    ),
                    child: child,
                  );
                },
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formattedClock(_remaining),
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -1.0,
                          height: 1.05,
                          color: theme.foreground,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        statusLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.1,
                          color: _running ? ringColor : theme.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          // Controls & session indicators.
          Row(
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ActionPillButton(
                        label: _running ? 'Pause' : 'Start',
                        icon: _running
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        primary: true,
                        theme: theme,
                        onTap: _toggleRun,
                      ),
                      const SizedBox(width: 8),
                      _ActionPillButton(
                        label: 'Reset',
                        icon: Icons.refresh_rounded,
                        primary: false,
                        theme: theme,
                        onTap: _reset,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // 4-dot cycle progress indicator.
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(4, (i) {
                  final filled = i < _completedSessions;
                  return Container(
                    width: 6,
                    height: 6,
                    margin: EdgeInsets.only(left: i == 0 ? 0 : 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? theme.primary : theme.borderStrong,
                    ),
                  );
                }),
              ),
            ],
          ),
        ],
      ),
        );
      },
    );
  }
}

class _ModeTab extends StatefulWidget {
  const _ModeTab({
    required this.label,
    required this.active,
    required this.theme,
    required this.onTap,
  });

  final String label;
  final bool active;
  final BitsThemeData theme;
  final VoidCallback onTap;

  @override
  State<_ModeTab> createState() => _ModeTabState();
}

class _ModeTabState extends State<_ModeTab> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.active
                ? widget.theme.surface
                : (_hovered
                    ? widget.theme.surfaceHover
                    : widget.theme.surfaceHover.withValues(alpha: 0.0)),
            borderRadius: BorderRadius.circular(
              math.max(2, widget.theme.radiusSm - 2),
            ),
            border: widget.active
                ? Border.all(color: widget.theme.border, width: 1)
                : null,
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: widget.active ? FontWeight.w600 : FontWeight.w500,
              color: widget.active
                  ? widget.theme.foreground
                  : widget.theme.mutedForeground,
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionPillButton extends StatefulWidget {
  const _ActionPillButton({
    required this.label,
    required this.icon,
    required this.primary,
    required this.theme,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool primary;
  final BitsThemeData theme;
  final VoidCallback onTap;

  @override
  State<_ActionPillButton> createState() => _ActionPillButtonState();
}

class _ActionPillButtonState extends State<_ActionPillButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.primary
        ? (_hovered
            ? widget.theme.primary.withValues(alpha: 0.88)
            : widget.theme.primary)
        : (_hovered ? widget.theme.surfaceHover : widget.theme.surfaceElevated);
    final fg = widget.primary
        ? widget.theme.primaryForeground
        : widget.theme.foreground;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: widget.theme.borderRadiusSm,
            border: widget.primary
                ? null
                : Border.all(
                    color: _hovered
                        ? widget.theme.borderStrong
                        : widget.theme.border,
                    width: 1,
                  ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 14, color: fg),
              const SizedBox(width: 5),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PomodoroRingPainter extends CustomPainter {
  const _PomodoroRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.tickColor,
    required this.surfaceColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;
  final Color tickColor;
  final Color surfaceColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = math.min(size.width, size.height) / 2;
    final ringR = outerR - 11;

    // Subtle precision outer tick marks (36 ticks).
    final tickPaint = Paint()
      ..color = tickColor
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 36; i++) {
      final a = (i / 36.0) * math.pi * 2 - math.pi / 2;
      final isMajor = i % 9 == 0;
      final inner = outerR - (isMajor ? 5.5 : 3.5);
      canvas.drawLine(
        Offset(center.dx + math.cos(a) * inner, center.dy + math.sin(a) * inner),
        Offset(center.dx + math.cos(a) * outerR, center.dy + math.sin(a) * outerR),
        tickPaint,
      );
    }

    // Track ring.
    canvas.drawCircle(
      center,
      ringR,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0,
    );

    // Active progress arc.
    if (progress > 0.001) {
      final sweep = progress.clamp(0.0, 1.0) * math.pi * 2;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: ringR),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = progressColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.0
          ..strokeCap = StrokeCap.round,
      );

      // End indicator pin.
      final endAngle = -math.pi / 2 + sweep;
      final tip = Offset(
        center.dx + math.cos(endAngle) * ringR,
        center.dy + math.sin(endAngle) * ringR,
      );
      canvas.drawCircle(tip, 4.0, Paint()..color = progressColor);
      canvas.drawCircle(tip, 1.6, Paint()..color = surfaceColor);
    }
  }

  @override
  bool shouldRepaint(_PomodoroRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}
