import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Full-width horizontal and vertical precision hairline guides intersecting at
/// the pointer with an optional live coordinate readout and subtle hover glow,
/// inspired by React Bits Crosshair.
///
/// Automatically fades out and stops its [Ticker] when the pointer leaves.
class CrosshairCursor extends StatefulWidget {
  const CrosshairCursor({
    super.key,
    this.child,
    this.color,
    this.accentColor,
    this.strokeWidth = 1.0,
    this.dashed = false,
    this.showCoordinates = true,
    this.showGlow = true,
    this.glowRadius = 56.0,
    this.centerGap = 8.0,
    this.smoothing = 0.24,
    this.hideSystemCursor = false,
    this.coordinateStyle,
  });

  /// Optional subtree wrapped beneath the precision crosshair guides.
  final Widget? child;

  /// Color of the horizontal and vertical hairline guides.
  final Color? color;

  /// Accent color for the intersection highlight glow and center ticks.
  final Color? accentColor;

  /// Thickness of the guide hairlines.
  final double strokeWidth;

  /// Whether to render the guide lines as crisp technical dashes.
  final bool dashed;

  /// Whether to show a sleek floating `(X, Y)` coordinate readout pill.
  final bool showCoordinates;

  /// Whether to render a soft radial hover glow at the crosshair intersection.
  final bool showGlow;

  /// Radius of the intersection hover glow.
  final double glowRadius;

  /// Open gap radius at the exact pointer intersection so underlying content stays readable.
  final double centerGap;

  /// Smoothing responsiveness from `0.05` (silky lag) to `1.0` (instant lock).
  final double smoothing;

  /// Whether to hide the native mouse cursor while hovering this region.
  final bool hideSystemCursor;

  /// Optional custom [TextStyle] for the coordinate readout label.
  final TextStyle? coordinateStyle;

  @override
  State<CrosshairCursor> createState() => _CrosshairCursorState();
}

class _CrosshairCursorState extends State<CrosshairCursor>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  Offset? _target;
  Offset _position = Offset.zero;
  bool _pointerActive = false;
  double _visibility = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _ensureTicking() {
    if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  void _updatePointer(Offset pos, {bool snap = false}) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final wasHidden = !_pointerActive && _visibility <= 0.01;
    _target = pos;
    _pointerActive = true;

    if (reduceMotion || widget.smoothing >= 0.99) {
      _position = pos;
      _visibility = 1.0;
      setState(() {});
      return;
    }

    if (snap || wasHidden) {
      _position = pos;
    }
    _ensureTicking();
  }

  void _handleExit() {
    _pointerActive = false;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _visibility = 0.0;
      setState(() {});
      return;
    }
    if (_visibility > 0.0) {
      _ensureTicking();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 1 / 60.0
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.045);
    _lastElapsed = elapsed;

    final targetVis = _pointerActive ? 1.0 : 0.0;
    _visibility += (targetVis - _visibility) * (1.0 - math.exp(-12.0 * dt));
    if ((_visibility - targetVis).abs() < 0.004) {
      _visibility = targetVis;
    }

    bool moving = (_visibility - targetVis).abs() > 0.004;
    if (_target != null) {
      final rate = widget.smoothing.clamp(0.05, 1.0);
      final alpha = 1.0 - math.pow(1.0 - rate, dt * 60.0).toDouble();
      _position = Offset.lerp(_position, _target!, alpha)!;
      if ((_target! - _position).distanceSquared > 0.09) {
        moving = true;
      } else {
        _position = _target!;
      }
    }

    if (!moving) {
      _ticker.stop();
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final lineColor = widget.color ??
        theme.foreground.withValues(alpha: theme.isDark ? 0.34 : 0.28);
    final accent = widget.accentColor ?? theme.primary;

    return MouseRegion(
      cursor: widget.hideSystemCursor
          ? SystemMouseCursors.none
          : MouseCursor.defer,
      onEnter: (e) => _updatePointer(e.localPosition, snap: true),
      onHover: (e) => _updatePointer(e.localPosition),
      onExit: (_) => _handleExit(),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => _updatePointer(e.localPosition),
        onPointerMove: (e) => _updatePointer(e.localPosition),
        onPointerUp: (e) {
          if (e.kind != PointerDeviceKind.mouse) {
            _handleExit();
          }
        },
        onPointerCancel: (_) => _handleExit(),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child ?? const SizedBox.expand(),
            if (_visibility > 0.002)
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: ClipRect(
                      child: CustomPaint(
                        painter: _CrosshairPainter(
                          position: _position,
                          visibility: _visibility,
                          color: lineColor,
                          accentColor: accent,
                          strokeWidth: widget.strokeWidth,
                          dashed: widget.dashed,
                          showCoordinates: widget.showCoordinates,
                          showGlow: widget.showGlow,
                          glowRadius: widget.glowRadius,
                          centerGap: widget.centerGap,
                          theme: theme,
                          coordinateStyle: widget.coordinateStyle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CrosshairPainter extends CustomPainter {
  const _CrosshairPainter({
    required this.position,
    required this.visibility,
    required this.color,
    required this.accentColor,
    required this.strokeWidth,
    required this.dashed,
    required this.showCoordinates,
    required this.showGlow,
    required this.glowRadius,
    required this.centerGap,
    required this.theme,
    required this.coordinateStyle,
  });

  final Offset position;
  final double visibility;
  final Color color;
  final Color accentColor;
  final double strokeWidth;
  final bool dashed;
  final bool showCoordinates;
  final bool showGlow;
  final double glowRadius;
  final double centerGap;
  final BitsThemeData theme;
  final TextStyle? coordinateStyle;

  @override
  void paint(Canvas canvas, Size size) {
    if (visibility <= 0.002) return;

    final x = position.dx.clamp(0.0, size.width);
    final y = position.dy.clamp(0.0, size.height);
    final center = Offset(x, y);

    // 1. Soft intersection radial hover glow.
    if (showGlow && glowRadius > 0) {
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            accentColor.withValues(alpha: (0.24 * visibility).clamp(0.0, 1.0)),
            accentColor.withValues(alpha: (0.07 * visibility).clamp(0.0, 1.0)),
            accentColor.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: glowRadius));
      canvas.drawCircle(center, glowRadius, glowPaint);
    }

    // 2. Full-width horizontal and vertical precision hairlines.
    final baseAlpha = (color.a * visibility).clamp(0.0, 1.0);
    final linePaint = Paint()
      ..color = color.withValues(alpha: baseAlpha)
      ..strokeWidth = strokeWidth;

    final gap = math.max(0.0, centerGap);
    if (dashed) {
      _drawDashedLine(canvas, Offset(0, y), Offset(math.max(0, x - gap), y), linePaint);
      _drawDashedLine(canvas, Offset(math.min(size.width, x + gap), y), Offset(size.width, y), linePaint);
      _drawDashedLine(canvas, Offset(x, 0), Offset(x, math.max(0, y - gap)), linePaint);
      _drawDashedLine(canvas, Offset(x, math.min(size.height, y + gap)), Offset(x, size.height), linePaint);
    } else {
      if (x - gap > 0) {
        canvas.drawLine(Offset(0, y), Offset(x - gap, y), linePaint);
      }
      if (x + gap < size.width) {
        canvas.drawLine(Offset(x + gap, y), Offset(size.width, y), linePaint);
      }
      if (y - gap > 0) {
        canvas.drawLine(Offset(x, 0), Offset(x, y - gap), linePaint);
      }
      if (y + gap < size.height) {
        canvas.drawLine(Offset(x, y + gap), Offset(x, size.height), linePaint);
      }
    }

    // 3. Subtle accent ticks hugging the intersection gap.
    final accentPaint = Paint()
      ..color = accentColor.withValues(alpha: (0.9 * visibility).clamp(0.0, 1.0))
      ..strokeWidth = strokeWidth + 0.5;
    const tickLen = 5.0;
    canvas.drawLine(Offset(x - gap - tickLen, y), Offset(x - gap, y), accentPaint);
    canvas.drawLine(Offset(x + gap, y), Offset(x + gap + tickLen, y), accentPaint);
    canvas.drawLine(Offset(x, y - gap - tickLen), Offset(x, y - gap), accentPaint);
    canvas.drawLine(Offset(x, y + gap), Offset(x, y + gap + tickLen), accentPaint);

    // Tiny center point.
    canvas.drawCircle(
      center,
      1.8,
      Paint()..color = accentColor.withValues(alpha: (0.85 * visibility).clamp(0.0, 1.0)),
    );

    // 4. Floating coordinate readout pill (auto-flips near viewport edges).
    if (showCoordinates) {
      final label = 'X ${x.round()}  Y ${y.round()}';
      final style = (coordinateStyle ??
              TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
                letterSpacing: 0.4,
                color: theme.foreground,
              ))
          .copyWith(
        color: (coordinateStyle?.color ?? theme.foreground)
            .withValues(alpha: (0.92 * visibility).clamp(0.0, 1.0)),
      );

      final tp = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: TextDirection.ltr,
      )..layout();

      const padH = 7.0;
      const padV = 3.5;
      final pillW = tp.width + padH * 2;
      final pillH = tp.height + padV * 2;
      const offset = 14.0;

      double px = x + offset;
      double py = y + offset;
      if (px + pillW > size.width - 8) {
        px = x - offset - pillW;
      }
      if (py + pillH > size.height - 8) {
        py = y - offset - pillH;
      }

      final pillRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(px, py, pillW, pillH),
        const Radius.circular(6.0),
      );
      canvas.drawRRect(
        pillRect,
        Paint()
          ..color = theme.surfaceElevated
              .withValues(alpha: (0.86 * visibility).clamp(0.0, 1.0)),
      );
      canvas.drawRRect(
        pillRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = theme.borderStrong
              .withValues(alpha: (0.75 * visibility).clamp(0.0, 1.0)),
      );

      tp.paint(canvas, Offset(px + padH, py + padV));
    }
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    final delta = end - start;
    final length = delta.distance;
    if (length <= 0.5) return;
    final dir = delta / length;
    const dash = 5.0;
    const space = 5.0;
    double d = 0.0;
    while (d < length) {
      final segEnd = math.min(d + dash, length);
      canvas.drawLine(start + dir * d, start + dir * segEnd, paint);
      d += dash + space;
    }
  }

  @override
  bool shouldRepaint(_CrosshairPainter oldDelegate) => true;
}
