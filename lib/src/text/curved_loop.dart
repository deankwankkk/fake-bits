import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Base travel direction for [CurvedLoop].
enum CurvedLoopDirection { left, right }

/// Infinite marquee text flowing smoothly along a quadratic Bezier curved wave
/// path with optional drag-to-scrub speed and direction reversal, inspired by
/// React Bits Curved Loop.
class CurvedLoop extends StatefulWidget {
  const CurvedLoop(
    this.marqueeText, {
    super.key,
    this.style,
    this.speed = 68.0,
    this.curveAmount = 72.0,
    this.direction = CurvedLoopDirection.left,
    this.interactive = true,
    this.height = 180.0,
    this.separator = '   ✦   ',
  });

  final String marqueeText;
  final TextStyle? style;

  /// Base scroll speed in logical pixels per second.
  final double speed;

  /// Vertical curvature amplitude of the quadratic Bezier arch (positive dips
  /// downward in the center, negative arches upward).
  final double curveAmount;
  final CurvedLoopDirection direction;

  /// Allows horizontally dragging the curve to scrub speed and invert direction.
  final bool interactive;
  final double height;
  final String separator;

  @override
  State<CurvedLoop> createState() => _CurvedLoopState();
}

class _CurvedLoopState extends State<CurvedLoop>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  double _offset = 0.0;
  late double _directionSign;
  double _velocity = 0.0;
  bool _dragging = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _directionSign = widget.direction == CurvedLoopDirection.left ? -1.0 : 1.0;
    _velocity = _directionSign * widget.speed;
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      if (_ticker.isActive) _ticker.stop();
    } else if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(CurvedLoop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.direction != widget.direction) {
      _directionSign = widget.direction == CurvedLoopDirection.left ? -1.0 : 1.0;
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;

    if (!_dragging) {
      final targetVelocity = _directionSign * widget.speed;
      _velocity += (targetVelocity - _velocity) * (dt * 3.5).clamp(0.0, 1.0);
      _offset += _velocity * dt;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final effectiveStyle = widget.style ??
        TextStyle(
          color: theme.foreground,
          fontSize: 34,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.4,
        );

    final unitText = widget.marqueeText.trim().isEmpty
        ? ''
        : '${widget.marqueeText}${widget.separator}';

    final paintWidget = SizedBox(
      width: double.infinity,
      height: widget.height,
      child: ClipRect(
        child: CustomPaint(
          painter: _CurvedLoopPainter(
            text: unitText,
            style: effectiveStyle,
            offset: reduceMotion ? 0.0 : _offset,
            curveAmount: widget.curveAmount,
            textDirection: Directionality.of(context),
          ),
        ),
      ),
    );

    if (!widget.interactive || reduceMotion) {
      return paintWidget;
    }

    return MouseRegion(
      cursor: _dragging ? SystemMouseCursors.grabbing : SystemMouseCursors.grab,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) {
          setState(() => _dragging = true);
        },
        onHorizontalDragUpdate: (details) {
          final dx = details.delta.dx;
          if (dx.abs() > 0.2) {
            _directionSign = dx > 0 ? 1.0 : -1.0;
          }
          setState(() {
            _offset += dx;
          });
        },
        onHorizontalDragEnd: (details) {
          final vx = details.velocity.pixelsPerSecond.dx;
          if (vx.abs() > 20.0) {
            _directionSign = vx > 0 ? 1.0 : -1.0;
            _velocity = vx.clamp(-700.0, 700.0);
          } else {
            _velocity = _directionSign * widget.speed;
          }
          setState(() => _dragging = false);
        },
        onHorizontalDragCancel: () {
          setState(() => _dragging = false);
        },
        child: paintWidget,
      ),
    );
  }
}

class _CurvedLoopPainter extends CustomPainter {
  _CurvedLoopPainter({
    required this.text,
    required this.style,
    required this.offset,
    required this.curveAmount,
    required this.textDirection,
  });

  final String text;
  final TextStyle style;
  final double offset;
  final double curveAmount;
  final TextDirection textDirection;

  static const int _samples = 72;

  Offset _evalBezier(Offset p0, Offset p1, Offset p2, double t) {
    final u = 1.0 - t;
    return Offset(
      u * u * p0.dx + 2.0 * u * t * p1.dx + t * t * p2.dx,
      u * u * p0.dy + 2.0 * u * t * p1.dy + t * t * p2.dy,
    );
  }

  Offset _evalTangent(Offset p0, Offset p1, Offset p2, double t) {
    final u = 1.0 - t;
    return Offset(
      2.0 * u * (p1.dx - p0.dx) + 2.0 * t * (p2.dx - p1.dx),
      2.0 * u * (p1.dy - p0.dy) + 2.0 * t * (p2.dy - p1.dy),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (text.isEmpty || size.width <= 0 || size.height <= 0) return;

    final chars = text.characters.toList();
    final painters = <TextPainter>[];
    final advances = <double>[];
    double unitLength = 0.0;

    for (final ch in chars) {
      final tp = TextPainter(
        text: TextSpan(text: ch, style: style),
        textDirection: textDirection,
      )..layout();
      painters.add(tp);
      final adv = tp.width;
      advances.add(adv);
      unitLength += adv;
    }

    if (unitLength <= 1.0) return;

    final midY = size.height * 0.5;
    final padX = 48.0;
    final p0 = Offset(-padX, midY - curveAmount * 0.45);
    final p1 = Offset(size.width * 0.5, midY + curveAmount * 0.95);
    final p2 = Offset(size.width + padX, midY - curveAmount * 0.45);

    // Build arc-length lookup table along the quadratic Bezier curve.
    final arcLengths = List<double>.filled(_samples + 1, 0.0);
    Offset prev = p0;
    for (int i = 1; i <= _samples; i++) {
      final t = i / _samples;
      final pt = _evalBezier(p0, p1, p2, t);
      arcLengths[i] = arcLengths[i - 1] + (pt - prev).distance;
      prev = pt;
    }
    final totalArcLength = arcLengths.last;
    if (totalArcLength <= 1.0) return;

    double tForArcLength(double s) {
      if (s <= 0.0) return 0.0;
      if (s >= totalArcLength) return 1.0;
      int lo = 0;
      int hi = _samples;
      while (lo < hi) {
        final mid = (lo + hi) >> 1;
        if (arcLengths[mid] < s) {
          lo = mid + 1;
        } else {
          hi = mid;
        }
      }
      final idx = lo.clamp(1, _samples);
      final s0 = arcLengths[idx - 1];
      final s1 = arcLengths[idx];
      final frac = s1 > s0 ? (s - s0) / (s1 - s0) : 0.0;
      return ((idx - 1) + frac) / _samples;
    }

    // Normalize starting scroll position into [-unitLength, 0).
    double startS = offset % unitLength;
    if (startS > 0) startS -= unitLength;

    double cursorS = startS;
    int safety = 0;
    while (cursorS < totalArcLength + unitLength && safety < 1200) {
      for (int i = 0; i < painters.length; i++) {
        final adv = advances[i];
        final midS = cursorS + adv * 0.5;
        if (midS >= 0.0 && midS <= totalArcLength) {
          final t = tForArcLength(midS);
          final pos = _evalBezier(p0, p1, p2, t);
          final tan = _evalTangent(p0, p1, p2, t);
          final angle = math.atan2(tan.dy, tan.dx);
          final tp = painters[i];

          canvas.save();
          canvas.translate(pos.dx, pos.dy);
          canvas.rotate(angle);
          tp.paint(canvas, Offset(-tp.width * 0.5, -tp.height * 0.5));
          canvas.restore();
        }
        cursorS += adv;
        safety++;
        if (cursorS > totalArcLength + adv) break;
      }
    }
  }

  @override
  bool shouldRepaint(_CurvedLoopPainter oldDelegate) {
    return oldDelegate.offset != offset ||
        oldDelegate.text != text ||
        oldDelegate.style != style ||
        oldDelegate.curveAmount != curveAmount ||
        oldDelegate.textDirection != textDirection;
  }
}
