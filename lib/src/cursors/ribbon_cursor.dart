import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Multi-strand silky elastic ribbons trailing smoothly behind the cursor with
/// tapered stroke width and spring-chain physics, inspired by React Bits Ribbons.
///
/// Renders smooth tapered filled ribbons with optional neon glow, gracefully
/// retracts and fades out on pointer exit, and stops its [Ticker] when idle.
class RibbonCursor extends StatefulWidget {
  const RibbonCursor({
    super.key,
    this.child,
    this.colors,
    this.pointCount = 28,
    this.baseThickness = 15.0,
    this.spring = 0.28,
    this.friction = 0.76,
    this.enableFade = true,
    this.strandSpread = 7.0,
    this.glow = true,
    this.opacity = 0.9,
  }) : assert(pointCount >= 4, 'pointCount must be at least 4');

  /// Optional subtree wrapped beneath the elastic ribbons.
  final Widget? child;

  /// Colors of each ribbon strand. Defaults to a harmonious 3-strand palette
  /// derived from `BitsTheme.of(context)`.
  final List<Color>? colors;

  /// Number of physics nodes along each ribbon strand.
  final int pointCount;

  /// Maximum width of each ribbon near its leading edge.
  final double baseThickness;

  /// Spring attraction strength for the leading node (`0.05..0.8`).
  final double spring;

  /// Velocity retention factor (`0.4..0.95`).
  final double friction;

  /// Whether to smoothly fade the tail tip to transparent.
  final bool enableFade;

  /// Slight positional spread between multiple strands so they braid fluidly.
  final double strandSpread;

  /// Whether to add a subtle soft glow underneath each ribbon strand.
  final bool glow;

  /// Overall ribbon opacity multiplier.
  final double opacity;

  @override
  State<RibbonCursor> createState() => _RibbonCursorState();
}

class _RibbonStrand {
  _RibbonStrand({
    required this.points,
    required this.headVelocity,
    required this.springScale,
    required this.frictionScale,
    required this.thicknessScale,
    required this.offset,
  });

  final List<Offset> points;
  Offset headVelocity;
  final double springScale;
  final double frictionScale;
  final double thicknessScale;
  final Offset offset;
}

class _RibbonCursorState extends State<RibbonCursor>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final List<_RibbonStrand> _strands = [];
  Duration _lastElapsed = Duration.zero;
  Offset? _target;
  bool _pointerActive = false;
  double _visibility = 0.0;
  int _lastStrandCount = 0;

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

  void _ensureStrands(int count, Offset seed) {
    if (_strands.length == count &&
        _strands.isNotEmpty &&
        _strands.first.points.length == widget.pointCount) {
      return;
    }
    _strands.clear();
    _lastStrandCount = count;
    for (int i = 0; i < count; i++) {
      final t = count == 1 ? 0.0 : (i / (count - 1)) - 0.5;
      final angle = i * (math.pi * 2 / math.max(1, count));
      _strands.add(
        _RibbonStrand(
          points: List<Offset>.filled(widget.pointCount, seed, growable: false),
          headVelocity: Offset.zero,
          springScale: 1.0 - i * 0.12,
          frictionScale: 1.0 + i * 0.03,
          thicknessScale: 1.0 - (i * 0.14).clamp(0.0, 0.45),
          offset: count == 1
              ? Offset.zero
              : Offset(
                  math.cos(angle) * widget.strandSpread * (0.6 + t.abs()),
                  math.sin(angle) * widget.strandSpread * (0.6 + t.abs()),
                ),
        ),
      );
    }
  }

  void _ensureTicking() {
    if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  void _handlePointer(Offset pos, {bool snap = false}) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) return;

    final strandCount =
        (widget.colors != null && widget.colors!.isNotEmpty) ? widget.colors!.length : 3;
    final wasHidden = !_pointerActive && _visibility <= 0.01;
    _ensureStrands(strandCount, pos);

    if (snap || wasHidden) {
      for (final strand in _strands) {
        final seeded = pos + strand.offset;
        for (int i = 0; i < strand.points.length; i++) {
          strand.points[i] = seeded;
        }
        strand.headVelocity = Offset.zero;
      }
    }

    _target = pos;
    _pointerActive = true;
    _ensureTicking();
  }

  void _handleExit() {
    _pointerActive = false;
    if (_visibility > 0.0) {
      _ensureTicking();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 1 / 60.0
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.04);
    _lastElapsed = elapsed;

    final stepScale = (dt * 60.0).clamp(0.25, 2.2);
    final targetVis = _pointerActive ? 1.0 : 0.0;
    final fadeSpeed = _pointerActive ? 12.0 : 4.2;
    _visibility += (targetVis - _visibility) * (1.0 - math.exp(-fadeSpeed * dt));
    if ((_visibility - targetVis).abs() < 0.004) {
      _visibility = targetVis;
    }

    bool anyMotion = (_visibility - targetVis).abs() > 0.004;
    final anchor = _target;

    if (anchor != null) {
      for (final strand in _strands) {
        final goal = anchor + strand.offset;
        final k = (widget.spring * strand.springScale).clamp(0.05, 0.85);
        final fric = (widget.friction * strand.frictionScale).clamp(0.45, 0.94);

        // Elastic spring head.
        final force = (goal - strand.points[0]) * k;
        strand.headVelocity =
            (strand.headVelocity + force * stepScale) * math.pow(fric, stepScale).toDouble();
        strand.points[0] = strand.points[0] + strand.headVelocity * stepScale;

        if ((goal - strand.points[0]).distanceSquared > 0.16 ||
            strand.headVelocity.distanceSquared > 0.16) {
          anyMotion = true;
        }

        // Smooth chain follow for trailing nodes.
        final follow = (0.46 * stepScale).clamp(0.12, 0.72);
        for (int i = 1; i < strand.points.length; i++) {
          final prev = strand.points[i - 1];
          final curr = strand.points[i];
          final next = Offset.lerp(curr, prev, follow)!;
          if ((prev - curr).distanceSquared > 0.2) {
            anyMotion = true;
          }
          strand.points[i] = next;
        }
      }
    }

    if (!_pointerActive && _visibility <= 0.004 && !anyMotion) {
      _visibility = 0.0;
      _ticker.stop();
    } else if (_pointerActive && !anyMotion && _visibility >= 0.996) {
      _visibility = 1.0;
      _ticker.stop();
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final palette = (widget.colors != null && widget.colors!.isNotEmpty)
        ? widget.colors!
        : [
            theme.primary,
            theme.accent,
            const Color(0xFFEC4899),
          ];

    if (_lastStrandCount != palette.length && _target != null) {
      _ensureStrands(palette.length, _target!);
    }

    return MouseRegion(
      onEnter: (e) => _handlePointer(e.localPosition, snap: true),
      onHover: (e) => _handlePointer(e.localPosition),
      onExit: (_) => _handleExit(),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => _handlePointer(e.localPosition, snap: true),
        onPointerMove: (e) => _handlePointer(e.localPosition),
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
            if (_visibility > 0.002 && _strands.isNotEmpty)
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: ClipRect(
                      child: CustomPaint(
                        painter: _RibbonPainter(
                          strands: _strands,
                          colors: palette,
                          baseThickness: widget.baseThickness,
                          enableFade: widget.enableFade,
                          glow: widget.glow,
                          opacity: widget.opacity * _visibility,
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

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter({
    required this.strands,
    required this.colors,
    required this.baseThickness,
    required this.enableFade,
    required this.glow,
    required this.opacity,
  });

  final List<_RibbonStrand> strands;
  final List<Color> colors;
  final double baseThickness;
  final bool enableFade;
  final bool glow;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0.002) return;

    for (int s = strands.length - 1; s >= 0; s--) {
      final strand = strands[s];
      final pts = strand.points;
      if (pts.length < 3) continue;

      final color = colors[s % colors.length];
      final maxHalfWidth = baseThickness * strand.thicknessScale * 0.5;

      // Build smooth left & right tapered edges.
      final leftEdge = <Offset>[];
      final rightEdge = <Offset>[];

      for (int i = 0; i < pts.length; i++) {
        final t = i / (pts.length - 1);
        // Smooth teardrop taper: rounded head -> full body -> fine silk tip.
        final headEase = i == 0 ? 0.35 : (i == 1 ? 0.85 : 1.0);
        final tailEase = math.pow(1.0 - t, 1.35).toDouble();
        final halfW = maxHalfWidth * headEase * tailEase;

        final Offset tangent;
        if (i == 0) {
          tangent = pts[1] - pts[0];
        } else if (i == pts.length - 1) {
          tangent = pts[i] - pts[i - 1];
        } else {
          tangent = pts[i + 1] - pts[i - 1];
        }

        final len = tangent.distance;
        final normal = len > 0.001
            ? Offset(-tangent.dy / len, tangent.dx / len)
            : const Offset(0, 1);

        leftEdge.add(pts[i] + normal * halfW);
        rightEdge.add(pts[i] - normal * halfW);
      }

      final path = Path()..moveTo(leftEdge.first.dx, leftEdge.first.dy);
      for (int i = 1; i < leftEdge.length - 1; i++) {
        final mid = Offset.lerp(leftEdge[i], leftEdge[i + 1], 0.5)!;
        path.quadraticBezierTo(
          leftEdge[i].dx,
          leftEdge[i].dy,
          mid.dx,
          mid.dy,
        );
      }
      path.lineTo(pts.last.dx, pts.last.dy);
      for (int i = rightEdge.length - 2; i >= 1; i--) {
        final mid = Offset.lerp(rightEdge[i], rightEdge[i - 1], 0.5)!;
        path.quadraticBezierTo(
          rightEdge[i].dx,
          rightEdge[i].dy,
          mid.dx,
          mid.dy,
        );
      }
      path.close();

      final head = pts.first;
      final tail = pts.last;
      final spanSq = (head - tail).distanceSquared;

      if (glow) {
        final glowPaint = Paint()
          ..color = color.withValues(alpha: (opacity * 0.32).clamp(0.0, 1.0))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9.0);
        canvas.drawPath(path, glowPaint);
      }

      final fillPaint = Paint()..style = PaintingStyle.fill;
      if (enableFade && spanSq > 4.0) {
        fillPaint.shader = _headToTailShader(head, tail, color, opacity);
      } else {
        fillPaint.color = color.withValues(alpha: opacity.clamp(0.0, 1.0));
      }

      canvas.drawPath(path, fillPaint);
    }
  }

  Shader _headToTailShader(
    Offset head,
    Offset tail,
    Color color,
    double alpha,
  ) {
    final highlight = Color.lerp(color, Colors.white, 0.2)!;
    return ui.Gradient.linear(
      head,
      tail,
      [
        highlight.withValues(alpha: alpha.clamp(0.0, 1.0)),
        color.withValues(alpha: (alpha * 0.82).clamp(0.0, 1.0)),
        color.withValues(alpha: 0.0),
      ],
      const [0.0, 0.55, 1.0],
    );
  }

  @override
  bool shouldRepaint(_RibbonPainter oldDelegate) => true;
}
