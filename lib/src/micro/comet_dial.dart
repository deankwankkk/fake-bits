import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// A precision machined rotary knob with radial ticks, an indicator notch,
/// and a luminous comet-tail arc following the active angle. Supports both
/// circular and vertical dragging.
class CometDial extends StatefulWidget {
  const CometDial({
    super.key,
    required this.value,
    this.onChanged,
    this.size = 124,
    this.accentColor,
    this.ticks = 24,
    this.label,
    this.showPercentage = true,
  });

  /// Normalized knob value in `0.0..1.0`.
  final double value;

  /// Fired as the user turns the dial.
  final ValueChanged<double>? onChanged;

  /// Diameter of the dial assembly.
  final double size;

  /// Accent color for active ticks, comet arc, and indicator dot.
  final Color? accentColor;

  /// Number of machined radial tick marks along the 270-degree sweep.
  final int ticks;

  /// Optional caption rendered beneath the dial.
  final String? label;

  /// Whether to render the live tabular percentage inside the knob center.
  final bool showPercentage;

  @override
  State<CometDial> createState() => _CometDialState();
}

class _CometDialState extends State<CometDial>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  late double _displayValue;
  double _vel = 0.0;
  bool _isDragging = false;
  bool _isHovered = false;
  bool _useCircularDrag = false;

  // Classic 270° instrument sweep: 135° (bottom-left) clockwise to 405° (bottom-right)
  static const double _startAngle = 0.75 * math.pi;
  static const double _sweepAngle = 1.5 * math.pi;

  @override
  void initState() {
    super.initState();
    _displayValue = widget.value.clamp(0.0, 1.0);
    _ticker = createTicker(_onTick);
  }

  @override
  void didUpdateWidget(CometDial oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.value - widget.value).abs() > 1e-6) {
      if (_reduceMotion) {
        _displayValue = widget.value.clamp(0.0, 1.0);
      } else {
        _ensureTicking();
      }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  bool get _enabled => widget.onChanged != null;

  void _ensureTicking() {
    if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? (1.0 / 60.0)
        : ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;

    final target = widget.value.clamp(0.0, 1.0);
    const stiffness = 360.0;
    const damping = 28.0;
    final force = (target - _displayValue) * stiffness;
    _vel = (_vel + force * dt) * (1.0 - (damping * dt).clamp(0.0, 0.9));
    _displayValue = (_displayValue + _vel * dt).clamp(0.0, 1.0);

    if ((_displayValue - target).abs() < 0.0004 && _vel.abs() < 0.002) {
      _displayValue = target;
      _vel = 0.0;
      _ticker.stop();
    }

    setState(() {});
  }

  double _angleToValue(Offset localPosition) {
    final center = Offset(widget.size / 2, widget.size / 2);
    final v = localPosition - center;
    var angle = math.atan2(v.dy, v.dx); // -pi..pi
    if (angle < 0) angle += math.pi * 2; // 0..2pi
    // Offset relative to startAngle (135°)
    var rel = angle - _startAngle;
    if (rel < 0) rel += math.pi * 2;
    // Dead zone is between 270° (1.5pi) and 360° (2pi)
    if (rel > _sweepAngle) {
      final midDead = _sweepAngle + (math.pi * 2 - _sweepAngle) * 0.5;
      return rel < midDead ? 1.0 : 0.0;
    }
    return (rel / _sweepAngle).clamp(0.0, 1.0);
  }

  void _onPanStart(DragStartDetails details) {
    if (!_enabled) return;
    final center = Offset(widget.size / 2, widget.size / 2);
    final dist = (details.localPosition - center).distance;
    // Outer ring prefers circular angle tracking; inner cap prefers vertical scrub
    _useCircularDrag = dist > widget.size * 0.28;
    setState(() => _isDragging = true);
    if (_useCircularDrag) {
      final next = _angleToValue(details.localPosition);
      widget.onChanged?.call(next);
      _ensureTicking();
    }
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (!_enabled || !_isDragging) return;
    final double next;
    if (_useCircularDrag) {
      next = _angleToValue(details.localPosition);
    } else {
      final delta = (-details.delta.dy + details.delta.dx * 0.35) / 140.0;
      next = (widget.value + delta).clamp(0.0, 1.0);
    }
    if ((next - widget.value).abs() > 1e-4) {
      widget.onChanged?.call(next);
      _ensureTicking();
    }
  }

  void _onPanEnd(DragEndDetails details) {
    if (!_isDragging) return;
    setState(() => _isDragging = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final accent = widget.accentColor ?? theme.primary;
    final pct = (_displayValue * 100).round();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MouseRegion(
          cursor: _enabled
              ? (_isDragging
                  ? SystemMouseCursors.grabbing
                  : SystemMouseCursors.grab)
              : SystemMouseCursors.basic,
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            onPanCancel: () => setState(() => _isDragging = false),
            child: Opacity(
              opacity: _enabled ? 1.0 : 0.45,
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: CustomPaint(
                  painter: _CometDialPainter(
                    value: _displayValue,
                    accent: accent,
                    ticks: widget.ticks.clamp(6, 60),
                    theme: theme,
                    isActive: _isDragging || _isHovered,
                    startAngle: _startAngle,
                    sweepAngle: _sweepAngle,
                  ),
                  child: widget.showPercentage
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$pct%',
                                style: TextStyle(
                                  color: theme.foreground,
                                  fontSize: (widget.size * 0.145)
                                      .clamp(12.0, 22.0),
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                  height: 1.0,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ),
        ),
        if (widget.label != null) ...[
          const SizedBox(height: 8),
          Text(
            widget.label!,
            style: TextStyle(
              color: theme.mutedForeground,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ],
    );
  }
}

class _CometDialPainter extends CustomPainter {
  const _CometDialPainter({
    required this.value,
    required this.accent,
    required this.ticks,
    required this.theme,
    required this.isActive,
    required this.startAngle,
    required this.sweepAngle,
  });

  final double value;
  final Color accent;
  final int ticks;
  final BitsThemeData theme;
  final bool isActive;
  final double startAngle;
  final double sweepAngle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width * 0.48;
    final trackR = size.width * 0.39;
    final knobR = size.width * 0.30;
    final activeAngle = startAngle + value * sweepAngle;

    // 1. Radial machined perimeter ticks
    for (var i = 0; i <= ticks; i++) {
      final frac = i / ticks;
      final angle = startAngle + frac * sweepAngle;
      final isMajor = i % 4 == 0 || i == ticks;
      final isLit = frac <= value + 0.005;

      final innerLen = isMajor ? outerR - 6.0 : outerR - 3.6;
      final p1 = center + Offset(math.cos(angle), math.sin(angle)) * innerLen;
      final p2 = center + Offset(math.cos(angle), math.sin(angle)) * outerR;

      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = isLit
              ? accent.withValues(alpha: isMajor ? 0.95 : 0.72)
              : theme.borderStrong.withValues(alpha: isMajor ? 0.85 : 0.45)
          ..strokeWidth = isMajor ? 1.5 : 1.0
          ..strokeCap = StrokeCap.round,
      );
    }

    // 2. Recessed base track arc
    final trackRect = Rect.fromCircle(center: center, radius: trackR);
    canvas.drawArc(
      trackRect,
      startAngle,
      sweepAngle,
      false,
      Paint()
        ..color = theme.border.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );

    // 3. Glowing comet-tail arc following the active angle
    if (value > 0.004) {
      final activeSweep = value * sweepAngle;
      final tailSpan = math.min(activeSweep, sweepAngle * 0.55);
      final tailStart = activeAngle - tailSpan;

      // Subtle full active base arc
      canvas.drawArc(
        trackRect,
        startAngle,
        activeSweep,
        false,
        Paint()
          ..color = accent.withValues(alpha: 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );

      // Luminous comet gradient tail
      final cometShader = SweepGradient(
        startAngle: 0.0,
        endAngle: math.max(0.05, tailSpan),
        colors: [
          accent.withValues(alpha: 0.08),
          accent.withValues(alpha: 0.75),
          accent,
        ],
        stops: const [0.0, 0.7, 1.0],
        transform: GradientRotation(tailStart),
      ).createShader(trackRect);

      // Soft bloom pass
      canvas.drawArc(
        trackRect,
        tailStart,
        tailSpan,
        false,
        Paint()
          ..shader = cometShader
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.5
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
      );

      // Crisp core comet arc
      canvas.drawArc(
        trackRect,
        tailStart,
        tailSpan,
        false,
        Paint()
          ..shader = cometShader
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round,
      );
    }

    // Comet head star dot
    final headPos =
        center + Offset(math.cos(activeAngle), math.sin(activeAngle)) * trackR;
    canvas.drawCircle(
      headPos,
      4.2,
      Paint()
        ..color = accent.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
    );
    canvas.drawCircle(
      headPos,
      2.6,
      Paint()..color = theme.isDark ? const Color(0xFFFFFFFF) : accent,
    );

    // 4. Center machined metallic dial cap
    final capRect = Rect.fromCircle(center: center, radius: knobR);
    canvas.drawCircle(
      center + const Offset(0, 3),
      knobR,
      Paint()
        ..color = const Color(0xFF000000).withValues(
          alpha: theme.isDark ? 0.48 : 0.12,
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0),
    );
    canvas.drawCircle(
      center,
      knobR,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: theme.isDark
              ? [theme.surfaceHover, theme.surface]
              : [const Color(0xFFFFFFFF), theme.surfaceElevated],
        ).createShader(capRect),
    );
    canvas.drawCircle(
      center,
      knobR,
      Paint()
        ..color = isActive ? accent.withValues(alpha: 0.65) : theme.borderStrong
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // 5. Machined indicator notch on the rotating cap rim
    final notchStart =
        center + Offset(math.cos(activeAngle), math.sin(activeAngle)) * (knobR * 0.64);
    final notchEnd =
        center + Offset(math.cos(activeAngle), math.sin(activeAngle)) * (knobR * 0.90);
    canvas.drawLine(
      notchStart,
      notchEnd,
      Paint()
        ..color = accent
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_CometDialPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.accent != accent ||
      oldDelegate.ticks != ticks ||
      oldDelegate.theme != theme ||
      oldDelegate.isActive != isActive;
}
