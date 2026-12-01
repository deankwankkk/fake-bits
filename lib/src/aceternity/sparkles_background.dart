import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Smooth animated starfield and twinkling particle canvas with crisp soft glow
/// and subtle hover repulsion, faithful to Aceternity UI's Sparkles.
class SparklesCore extends StatefulWidget {
  const SparklesCore({
    super.key,
    this.particleDensity = 80,
    this.minSize = 0.6,
    this.maxSize = 2.0,
    this.speed = 1.0,
    this.particleColor = Colors.white,
    this.backgroundColor = Colors.transparent,
    this.enableHoverRepulse = true,
    this.child,
  });

  /// Number of twinkling sparkle particles rendered across the canvas.
  final int particleDensity;

  /// Minimum core radius (logical pixels) for the smallest sparkle dots.
  final double minSize;

  /// Maximum core radius (logical pixels) for the brightest sparkle dots.
  final double maxSize;

  /// Drift and twinkle animation speed multiplier.
  final double speed;

  /// Base color of the sparkling stars and their soft glow halos.
  final Color particleColor;

  /// Canvas backdrop color. Defaults to [Colors.transparent] for easy layering.
  final Color backgroundColor;

  /// Whether nearby sparkles gently repel away from the hovering pointer.
  final bool enableHoverRepulse;

  /// Optional foreground content layered above the sparkles canvas.
  final Widget? child;

  @override
  State<SparklesCore> createState() => _SparklesCoreState();
}

class _SparkleParticle {
  _SparkleParticle({
    required this.x,
    required this.y,
    required this.baseVx,
    required this.baseVy,
    required this.sizeFactor,
    required this.twinklePhase,
    required this.twinkleRate,
    required this.minOpacity,
    required this.maxOpacity,
  });

  /// Normalized coordinates in [0.0, 1.0] so resizing preserves distribution.
  double x;
  double y;

  /// Pixel-space base drift velocity (px/sec at speed == 1.0).
  double baseVx;
  double baseVy;

  /// Temporary velocity impulse from hover repulsion (decays smoothly to 0).
  double repulseVx = 0.0;
  double repulseVy = 0.0;

  /// Normalized size factor in [0.0, 1.0] mapped dynamically to [minSize, maxSize].
  double sizeFactor;

  /// Current sinusoidal twinkle phase in radians.
  double twinklePhase;

  /// Angular twinkle speed in rad/sec.
  double twinkleRate;

  double minOpacity;
  double maxOpacity;
}

class _SparklesCoreState extends State<SparklesCore>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final math.Random _rng = math.Random(90421);
  final List<_SparkleParticle> _particles = [];
  final ValueNotifier<int> _frameNotifier = ValueNotifier<int>(0);

  Size _canvasSize = Size.zero;
  Offset? _pointerPosition;
  Duration? _lastTick;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _syncParticleCount(widget.particleDensity.clamp(0, 600));
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(covariant SparklesCore oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextCount = widget.particleDensity.clamp(0, 600);
    if (nextCount != _particles.length) {
      _syncParticleCount(nextCount);
      _frameNotifier.value++;
    }
    if (!widget.enableHoverRepulse && _pointerPosition != null) {
      _pointerPosition = null;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frameNotifier.dispose();
    super.dispose();
  }

  void _syncParticleCount(int targetCount) {
    while (_particles.length < targetCount) {
      _particles.add(_createParticle());
    }
    if (_particles.length > targetCount) {
      _particles.removeRange(targetCount, _particles.length);
    }
  }

  _SparkleParticle _createParticle() {
    final angle = _rng.nextDouble() * math.pi * 2.0;
    final driftMagnitude = 4.0 + _rng.nextDouble() * 14.0;
    // Skew size distribution slightly toward fine dust with occasional bright stars
    final rawSize = _rng.nextDouble();
    final sizeFactor = rawSize * rawSize * 0.55 + rawSize * 0.45;
    return _SparkleParticle(
      x: _rng.nextDouble(),
      y: _rng.nextDouble(),
      baseVx: math.cos(angle) * driftMagnitude,
      baseVy: math.sin(angle) * driftMagnitude,
      sizeFactor: sizeFactor,
      twinklePhase: _rng.nextDouble() * math.pi * 2.0,
      twinkleRate: 1.1 + _rng.nextDouble() * 2.8,
      minOpacity: 0.08 + _rng.nextDouble() * 0.14,
      maxOpacity: 0.68 + _rng.nextDouble() * 0.32,
    );
  }

  void _onTick(Duration elapsed) {
    if (_reduceMotion) {
      _lastTick = elapsed;
      return;
    }

    final previous = _lastTick;
    _lastTick = elapsed;
    if (previous == null) return;

    final dt = ((elapsed - previous).inMicroseconds / 1e6).clamp(0.0, 0.05);
    final size = _canvasSize;
    if (size.width <= 1.0 || size.height <= 1.0 || _particles.isEmpty) return;

    final speed = widget.speed.clamp(0.0, 8.0);
    final pointer = widget.enableHoverRepulse ? _pointerPosition : null;
    const repulseRadius = 110.0;
    const repulseRadiusSq = repulseRadius * repulseRadius;
    final damping = math.exp(-4.2 * dt);

    for (var i = 0; i < _particles.length; i++) {
      final p = _particles[i];

      // Twinkle phase advance
      p.twinklePhase += p.twinkleRate * (0.45 + 0.55 * speed) * dt;
      if (p.twinklePhase > math.pi * 200.0) {
        p.twinklePhase -= math.pi * 200.0;
      }

      // Hover repulsion impulse
      if (pointer != null) {
        final px = p.x * size.width;
        final py = p.y * size.height;
        final dx = px - pointer.dx;
        final dy = py - pointer.dy;
        final distSq = dx * dx + dy * dy;
        if (distSq > 0.25 && distSq < repulseRadiusSq) {
          final dist = math.sqrt(distSq);
          final falloff = 1.0 - (dist / repulseRadius);
          final push = falloff * falloff * 340.0 * dt;
          p.repulseVx += (dx / dist) * push;
          p.repulseVy += (dy / dist) * push;
        }
      }

      // Smooth exponential damping on repulsion velocity
      p.repulseVx *= damping;
      p.repulseVy *= damping;

      // Advance normalized position and wrap cleanly across edges
      final totalVx = p.baseVx * speed + p.repulseVx;
      final totalVy = p.baseVy * speed + p.repulseVy;

      p.x += (totalVx * dt) / size.width;
      p.y += (totalVy * dt) / size.height;

      if (p.x < -0.02) {
        p.x += 1.04;
      } else if (p.x > 1.02) {
        p.x -= 1.04;
      }
      if (p.y < -0.02) {
        p.y += 1.04;
      } else if (p.y > 1.02) {
        p.y -= 1.04;
      }
    }

    _frameNotifier.value++;
  }

  @override
  Widget build(BuildContext context) {
    final minR = math.min(widget.minSize, widget.maxSize).clamp(0.1, 16.0);
    final maxR = math.max(widget.minSize, widget.maxSize).clamp(minR, 20.0);

    Widget content = LayoutBuilder(
      builder: (context, constraints) {
        final measured = constraints.biggest;
        if (measured.isFinite && measured.width > 0 && measured.height > 0) {
          _canvasSize = measured;
        }
        return Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _SparklesPainter(
                    frameNotifier: _frameNotifier,
                    particles: _particles,
                    minSize: minR,
                    maxSize: maxR,
                    particleColor: widget.particleColor,
                    onMeasureSize: (size) => _canvasSize = size,
                  ),
                ),
              ),
            ),
            if (widget.child != null) widget.child!,
          ],
        );
      },
    );

    if (widget.enableHoverRepulse) {
      content = MouseRegion(
        opaque: false,
        onHover: (event) => _pointerPosition = event.localPosition,
        onExit: (_) => _pointerPosition = null,
        child: content,
      );
    }

    return ColoredBox(
      color: widget.backgroundColor,
      child: ClipRect(child: content),
    );
  }
}

class _SparklesPainter extends CustomPainter {
  _SparklesPainter({
    required this.frameNotifier,
    required this.particles,
    required this.minSize,
    required this.maxSize,
    required this.particleColor,
    required this.onMeasureSize,
  }) : super(repaint: frameNotifier);

  final ValueNotifier<int> frameNotifier;
  final List<_SparkleParticle> particles;
  final double minSize;
  final double maxSize;
  final Color particleColor;
  final ValueChanged<Size> onMeasureSize;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    onMeasureSize(size);

    final corePaint = Paint()..style = PaintingStyle.fill;
    final haloPaint = Paint()..style = PaintingStyle.fill;
    final glintPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..strokeCap = StrokeCap.round;

    final span = maxSize - minSize;

    for (var i = 0; i < particles.length; i++) {
      final p = particles[i];
      final cx = p.x * size.width;
      final cy = p.y * size.height;

      // Smooth cosine wave in [0, 1] for organic starlight shimmer
      final wave = 0.5 + 0.5 * math.sin(p.twinklePhase);
      final smoothWave = wave * wave * (3.0 - 2.0 * wave);
      final alpha =
          (p.minOpacity + (p.maxOpacity - p.minOpacity) * smoothWave).clamp(
            0.0,
            1.0,
          );

      final radius = minSize + span * p.sizeFactor;
      final center = Offset(cx, cy);

      // Soft ambient outer glow
      haloPaint.color = particleColor.withValues(alpha: alpha * 0.22);
      canvas.drawCircle(center, radius * 2.5, haloPaint);

      // Mid crisp halo
      haloPaint.color = particleColor.withValues(alpha: alpha * 0.42);
      canvas.drawCircle(center, radius * 1.45, haloPaint);

      // Crisp pinpoint star core
      corePaint.color = particleColor.withValues(alpha: alpha);
      canvas.drawCircle(center, radius, corePaint);

      // Subtle 4-point starlight cross glint on the brightest, largest particles
      if (p.sizeFactor > 0.76 && smoothWave > 0.65) {
        final glintAlpha = ((smoothWave - 0.65) / 0.35) * alpha * 0.55;
        final arm = radius * 3.1;
        glintPaint.color = particleColor.withValues(alpha: glintAlpha);
        canvas.drawLine(
          Offset(cx - arm, cy),
          Offset(cx + arm, cy),
          glintPaint,
        );
        canvas.drawLine(
          Offset(cx, cy - arm),
          Offset(cx, cy + arm),
          glintPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SparklesPainter oldDelegate) {
    return oldDelegate.minSize != minSize ||
        oldDelegate.maxSize != maxSize ||
        oldDelegate.particleColor != particleColor;
  }
}
