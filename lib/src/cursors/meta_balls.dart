import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Organic liquid metaballs that smoothly merge, stretch, and split around the
/// cursor, inspired by React Bits Meta Balls.
///
/// Uses a GPU-accelerated smooth scalar radial field composited through an
/// anti-aliased alpha-threshold [ColorFilter.matrix] with a glossy inner liquid
/// highlight pass so blobs fuse with buttery, resolution-independent edges.
class MetaBalls extends StatefulWidget {
  const MetaBalls({
    super.key,
    this.child,
    this.color,
    this.cursorBallColor,
    this.ballCount = 10,
    this.ballSize = 36.0,
    this.cursorBallSize = 44.0,
    this.speed = 0.65,
    this.clumpFactor = 0.62,
    this.hoverSmoothness = 0.16,
    this.enableMouseInteraction = true,
    this.glossy = true,
    this.animate = true,
    this.backgroundColor,
  }) : assert(ballCount >= 2, 'ballCount must be at least 2');

  /// Optional foreground widget layered above the liquid metaballs.
  final Widget? child;

  /// Primary fill color of the ambient liquid metaballs.
  /// Defaults to `BitsTheme.of(context).primary`.
  final Color? color;

  /// Optional distinct tint for the cursor-driven metaball (blends smoothly
  /// into [color] across merged liquid bridges).
  final Color? cursorBallColor;

  /// Number of ambient floating metaballs.
  final int ballCount;

  /// Base radius of ambient metaballs in logical pixels.
  final double ballSize;

  /// Radius of the interactive cursor-tracking metaball.
  final double cursorBallSize;

  /// Orbital speed multiplier for ambient metaballs.
  final double speed;

  /// Controls how tightly ambient metaballs cluster near the center (`0.2..1.0`).
  final double clumpFactor;

  /// Smoothing responsiveness of the cursor metaball (`0.05..1.0`).
  final double hoverSmoothness;

  /// Whether the pointer drives an interactive merging metaball.
  final bool enableMouseInteraction;

  /// Whether to layer a subtle glossy specular liquid core highlight.
  final bool glossy;

  /// Whether ambient metaballs orbit continuously.
  final bool animate;

  /// Optional solid backdrop color behind the metaballs.
  final Color? backgroundColor;

  @override
  State<MetaBalls> createState() => _MetaBallsState();
}

class _MetaOrbSpec {
  const _MetaOrbSpec({
    required this.angleOffset,
    required this.freqX,
    required this.freqY,
    required this.orbitScale,
    required this.radiusScale,
    required this.phase,
  });

  final double angleOffset;
  final double freqX;
  final double freqY;
  final double orbitScale;
  final double radiusScale;
  final double phase;
}

class _MetaBallsState extends State<MetaBalls>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late List<_MetaOrbSpec> _specs;

  Duration _lastElapsed = Duration.zero;
  double _time = 0.0;
  Offset? _pointerTarget;
  Offset _cursorPos = Offset.zero;
  bool _pointerActive = false;
  double _cursorPresence = 0.0;

  @override
  void initState() {
    super.initState();
    _specs = _buildSpecs(widget.ballCount);
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(MetaBalls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ballCount != widget.ballCount) {
      _specs = _buildSpecs(widget.ballCount);
    }
    _syncTicker();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  List<_MetaOrbSpec> _buildSpecs(int count) {
    final rng = math.Random(42);
    return List<_MetaOrbSpec>.generate(count, (i) {
      final t = i / math.max(1, count);
      return _MetaOrbSpec(
        angleOffset: t * math.pi * 2,
        freqX: 0.55 + rng.nextDouble() * 0.75,
        freqY: 0.5 + rng.nextDouble() * 0.8,
        orbitScale: 0.35 + rng.nextDouble() * 0.65,
        radiusScale: 0.68 + rng.nextDouble() * 0.62,
        phase: rng.nextDouble() * math.pi * 2,
      );
    });
  }

  void _syncTicker() {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final needsAmbient = widget.animate && !reduceMotion;
    final needsCursor =
        widget.enableMouseInteraction && (_pointerActive || _cursorPresence > 0.004);
    if ((needsAmbient || needsCursor) && !_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    } else if (!needsAmbient && !needsCursor && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _updatePointer(Offset pos, {bool snap = false}) {
    if (!widget.enableMouseInteraction) return;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final wasHidden = !_pointerActive && _cursorPresence <= 0.01;
    _pointerTarget = pos;
    _pointerActive = true;

    if (reduceMotion) {
      _cursorPos = pos;
      _cursorPresence = 1.0;
      setState(() {});
      return;
    }

    if (snap || wasHidden) {
      _cursorPos = pos;
    }
    _syncTicker();
  }

  void _handleExit() {
    _pointerActive = false;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _cursorPresence = 0.0;
      setState(() {});
      return;
    }
    _syncTicker();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 1 / 60.0
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.045);
    _lastElapsed = elapsed;

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.animate && !reduceMotion) {
      _time += dt * widget.speed;
    }

    final targetPresence = _pointerActive ? 1.0 : 0.0;
    _cursorPresence +=
        (targetPresence - _cursorPresence) * (1.0 - math.exp(-8.5 * dt));
    if ((_cursorPresence - targetPresence).abs() < 0.004) {
      _cursorPresence = targetPresence;
    }

    bool cursorMoving = (_cursorPresence - targetPresence).abs() > 0.004;
    if (_pointerTarget != null) {
      final rate = widget.hoverSmoothness.clamp(0.05, 1.0);
      final factor = 1.0 - math.pow(1.0 - rate, dt * 60.0).toDouble();
      _cursorPos = Offset.lerp(_cursorPos, _pointerTarget!, factor)!;
      if ((_pointerTarget! - _cursorPos).distanceSquared > 0.16) {
        cursorMoving = true;
      } else {
        _cursorPos = _pointerTarget!;
      }
    }

    final keepRunning = (widget.animate && !reduceMotion) ||
        cursorMoving ||
        (_pointerActive && _cursorPresence < 0.996);
    if (!keepRunning) {
      _ticker.stop();
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final baseColor = widget.color ?? theme.primary;
    final cursorColor = widget.cursorBallColor ?? theme.accent;

    return MouseRegion(
      onEnter: (e) => _updatePointer(e.localPosition, snap: true),
      onHover: (e) => _updatePointer(e.localPosition),
      onExit: (_) => _handleExit(),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => _updatePointer(e.localPosition, snap: true),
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
            Positioned.fill(
              child: RepaintBoundary(
                child: ClipRect(
                  child: CustomPaint(
                    painter: _MetaBallsPainter(
                      specs: _specs,
                      time: _time,
                      ballSize: widget.ballSize,
                      cursorBallSize: widget.cursorBallSize,
                      clumpFactor: widget.clumpFactor,
                      color: baseColor,
                      cursorBallColor: cursorColor,
                      cursorPos: _cursorPos,
                      cursorPresence:
                          widget.enableMouseInteraction ? _cursorPresence : 0.0,
                      glossy: widget.glossy,
                      backgroundColor: widget.backgroundColor,
                    ),
                  ),
                ),
              ),
            ),
            widget.child ?? const SizedBox.expand(),
          ],
        ),
      ),
    );
  }
}

class _MetaBallInstance {
  const _MetaBallInstance({
    required this.center,
    required this.radius,
    required this.color,
  });

  final Offset center;
  final double radius;
  final Color color;
}

class _MetaBallsPainter extends CustomPainter {
  const _MetaBallsPainter({
    required this.specs,
    required this.time,
    required this.ballSize,
    required this.cursorBallSize,
    required this.clumpFactor,
    required this.color,
    required this.cursorBallColor,
    required this.cursorPos,
    required this.cursorPresence,
    required this.glossy,
    required this.backgroundColor,
  });

  final List<_MetaOrbSpec> specs;
  final double time;
  final double ballSize;
  final double cursorBallSize;
  final double clumpFactor;
  final Color color;
  final Color cursorBallColor;
  final Offset cursorPos;
  final double cursorPresence;
  final bool glossy;
  final Color? backgroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    if (backgroundColor != null) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = backgroundColor!,
      );
    }

    final center = Offset(size.width * 0.5, size.height * 0.5);
    final minDim = math.min(size.width, size.height);
    final spread = minDim * 0.34 * clumpFactor.clamp(0.18, 1.2);

    // Compute live positions of all ambient metaballs.
    final balls = <_MetaBallInstance>[];
    for (final spec in specs) {
      final t = time;
      final ox = math.cos(t * spec.freqX + spec.angleOffset) *
          spread *
          spec.orbitScale;
      final oy = math.sin(t * spec.freqY + spec.phase) *
          spread *
          spec.orbitScale;

      var pos = center + Offset(ox, oy);

      // Gentle magnetic pull toward cursor when nearby so liquid stretches to meet it.
      if (cursorPresence > 0.01) {
        final toCursor = cursorPos - pos;
        final dist = toCursor.distance;
        final pullRange = math.max(110.0, cursorBallSize * 3.4);
        if (dist > 1.0 && dist < pullRange) {
          final strength = (1.0 - dist / pullRange) * cursorPresence * 0.24;
          pos = pos + toCursor * strength;
        }
      }

      balls.add(
        _MetaBallInstance(
          center: pos,
          radius: ballSize * spec.radiusScale,
          color: color,
        ),
      );
    }

    if (cursorPresence > 0.01) {
      balls.add(
        _MetaBallInstance(
          center: cursorPos,
          radius: cursorBallSize * (0.35 + 0.65 * cursorPresence),
          color: cursorBallColor,
        ),
      );
    }

    // 1. Subtle soft ambient aura beneath the liquid silhouette.
    for (final ball in balls) {
      final auraR = ball.radius * 1.9;
      final auraPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            ball.color.withValues(alpha: 0.22),
            ball.color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: ball.center, radius: auraR));
      canvas.drawCircle(ball.center, auraR, auraPaint);
    }

    // 2. Primary liquid metaball scalar field + sharp anti-aliased alpha threshold.
    const slope = 24.0;
    const threshold = 0.44;
    final gooeyPaint = Paint()
      ..colorFilter = const ColorFilter.matrix(<double>[
        1, 0, 0, 0, 0,
        0, 1, 0, 0, 0,
        0, 0, 1, 0, 0,
        0, 0, 0, slope, -threshold * slope * 255.0,
      ]);

    canvas.saveLayer(Offset.zero & size, gooeyPaint);
    for (final ball in balls) {
      final fieldRadius = ball.radius * 1.95;
      final fieldPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            ball.color.withValues(alpha: 1.0),
            ball.color.withValues(alpha: 0.72),
            ball.color.withValues(alpha: 0.34),
            ball.color.withValues(alpha: 0.11),
            ball.color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.34, 0.62, 0.84, 1.0],
        ).createShader(Rect.fromCircle(center: ball.center, radius: fieldRadius));
      canvas.drawCircle(ball.center, fieldRadius, fieldPaint);
    }
    canvas.restore();

    // 3. Optional glossy inner liquid core highlight for 3D mercury/gel depth.
    if (glossy) {
      const innerSlope = 22.0;
      const innerThreshold = 0.68;
      final highlightPaint = Paint()
        ..colorFilter = const ColorFilter.matrix(<double>[
          1, 0, 0, 0, 0,
          0, 1, 0, 0, 0,
          0, 0, 1, 0, 0,
          0, 0, 0, innerSlope, -innerThreshold * innerSlope * 255.0,
        ]);

      canvas.saveLayer(Offset.zero & size, highlightPaint);
      for (final ball in balls) {
        final offsetCenter = ball.center - Offset(ball.radius * 0.16, ball.radius * 0.2);
        final fieldRadius = ball.radius * 1.5;
        final shineColor = Color.lerp(ball.color, Colors.white, 0.55)!;
        final shinePaint = Paint()
          ..shader = RadialGradient(
            colors: [
              shineColor.withValues(alpha: 0.92),
              shineColor.withValues(alpha: 0.48),
              shineColor.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.52, 1.0],
          ).createShader(
            Rect.fromCircle(center: offsetCenter, radius: fieldRadius),
          );
        canvas.drawCircle(offsetCenter, fieldRadius, shinePaint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_MetaBallsPainter oldDelegate) => true;
}
