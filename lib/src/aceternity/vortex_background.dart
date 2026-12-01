import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Real-time 2D/3D noise flow-field vortex rendering luminous swirling filament
/// particle streaks concentrated along a horizontal ribbon band, faithful to
/// Aceternity UI's Vortex background.
class VortexBackground extends StatefulWidget {
  const VortexBackground({
    super.key,
    this.particleCount = 180,
    this.rangeY = 110.0,
    this.baseHue = 220.0,
    this.hueRange = 90.0,
    this.baseSpeed = 0.8,
    this.rangeSpeed = 1.5,
    this.baseRadius = 1.4,
    this.backgroundColor = const Color(0xFF000000),
    this.child,
  });

  /// Number of luminous swirling filament particles in the flow field.
  final int particleCount;

  /// Vertical spread half-height (logical pixels) around the horizontal ribbon
  /// centerline where particles spawn.
  final double rangeY;

  /// Starting HSL hue angle in degrees (`0.0`–`360.0`). Defaults to `220.0`
  /// (Aceternity UI's electric cobalt-blue base).
  final double baseHue;

  /// Hue variation range in degrees added to [baseHue] per particle.
  final double hueRange;

  /// Minimum particle travel speed along the flow field.
  final double baseSpeed;

  /// Additional random speed variance added to [baseSpeed].
  final double rangeSpeed;

  /// Base stroke/glow radius of each swirling filament particle.
  final double baseRadius;

  /// Deep backdrop color behind the luminous vortex filaments.
  final Color backgroundColor;

  /// Optional foreground content layered above the vortex background.
  final Widget? child;

  @override
  State<VortexBackground> createState() => _VortexBackgroundState();
}

const int _kTrailCapacity = 16;

class _VortexParticle {
  _VortexParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.ttl,
    required this.speedFactor,
    required this.radiusFactor,
    required this.hueFactor,
  }) : trailX = List<double>.filled(_kTrailCapacity, x),
       trailY = List<double>.filled(_kTrailCapacity, y);

  double x;
  double y;
  double vx;
  double vy;
  double life;
  double ttl;
  double speedFactor;
  double radiusFactor;
  double hueFactor;

  final List<double> trailX;
  final List<double> trailY;
  int trailCount = 1;
  int trailHead = 0;

  void resetTrail(double nx, double ny) {
    trailX[0] = nx;
    trailY[0] = ny;
    trailHead = 0;
    trailCount = 1;
  }

  void pushTrail(double nx, double ny) {
    trailHead = (trailHead + 1) % _kTrailCapacity;
    trailX[trailHead] = nx;
    trailY[trailHead] = ny;
    if (trailCount < _kTrailCapacity) {
      trailCount++;
    }
  }
}

/// Fast deterministic 3D smooth gradient noise for organic curling flow fields.
class _FlowNoise3D {
  _FlowNoise3D(int seed) {
    final p = List<int>.generate(256, (i) => i);
    final rng = math.Random(seed);
    for (var i = 255; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final tmp = p[i];
      p[i] = p[j];
      p[j] = tmp;
    }
    _perm = List<int>.generate(512, (i) => p[i & 255]);
  }

  late final List<int> _perm;

  double noise(double x, double y, double z) {
    final xi = x.floor();
    final yi = y.floor();
    final zi = z.floor();

    final x0 = xi & 255;
    final y0 = yi & 255;
    final z0 = zi & 255;

    final xf = x - xi;
    final yf = y - yi;
    final zf = z - zi;

    final u = _fade(xf);
    final v = _fade(yf);
    final w = _fade(zf);

    final aaa = _perm[_perm[_perm[x0] + y0] + z0];
    final aba = _perm[_perm[_perm[x0] + y0 + 1] + z0];
    final aab = _perm[_perm[_perm[x0] + y0] + z0 + 1];
    final abb = _perm[_perm[_perm[x0] + y0 + 1] + z0 + 1];
    final baa = _perm[_perm[_perm[x0 + 1] + y0] + z0];
    final bba = _perm[_perm[_perm[x0 + 1] + y0 + 1] + z0];
    final bab = _perm[_perm[_perm[x0 + 1] + y0] + z0 + 1];
    final bbb = _perm[_perm[_perm[x0 + 1] + y0 + 1] + z0 + 1];

    final x1 = _lerp(_grad(aaa, xf, yf, zf), _grad(baa, xf - 1, yf, zf), u);
    final x2 = _lerp(
      _grad(aba, xf, yf - 1, zf),
      _grad(bba, xf - 1, yf - 1, zf),
      u,
    );
    final y1 = _lerp(x1, x2, v);

    final x3 = _lerp(
      _grad(aab, xf, yf, zf - 1),
      _grad(bab, xf - 1, yf, zf - 1),
      u,
    );
    final x4 = _lerp(
      _grad(abb, xf, yf - 1, zf - 1),
      _grad(bbb, xf - 1, yf - 1, zf - 1),
      u,
    );
    final y2 = _lerp(x3, x4, v);

    return _lerp(y1, y2, w);
  }

  static double _fade(double t) => t * t * t * (t * (t * 6.0 - 15.0) + 10.0);

  static double _lerp(double a, double b, double t) => a + t * (b - a);

  static double _grad(int hash, double x, double y, double z) {
    final h = hash & 15;
    final u = h < 8 ? x : y;
    final v = h < 4 ? y : (h == 12 || h == 14 ? x : z);
    return ((h & 1) == 0 ? u : -u) + ((h & 2) == 0 ? v : -v);
  }
}

class _VortexBackgroundState extends State<VortexBackground>
    with SingleTickerProviderStateMixin {
  static const double _xOff = 0.00145;
  static const double _yOff = 0.00145;
  static const double _zOff = 0.00055;
  static const double _noiseSteps = 3.2;

  late final Ticker _ticker;
  final math.Random _rng = math.Random(42420);
  final _FlowNoise3D _noise = _FlowNoise3D(7719);
  final List<_VortexParticle> _particles = [];
  final ValueNotifier<int> _frameNotifier = ValueNotifier<int>(0);

  Size _canvasSize = Size.zero;
  double _noiseTime = 0.0;
  Duration? _lastTick;
  bool _initializedForSize = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(covariant VortexBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_initializedForSize) {
      final target = widget.particleCount.clamp(1, 500);
      if (target != _particles.length) {
        _syncParticles(target, _canvasSize, stagger: false);
        _frameNotifier.value++;
      }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frameNotifier.dispose();
    super.dispose();
  }

  void _ensureInitialized(Size size) {
    if (size.isEmpty) return;
    final prev = _canvasSize;
    _canvasSize = size;

    if (!_initializedForSize) {
      _initializedForSize = true;
      _syncParticles(widget.particleCount.clamp(1, 500), size, stagger: true);
      // Warm up trail geometry for 14 steps so initial frame is immediately lush
      for (var step = 0; step < 14; step++) {
        _stepSimulation(1.0 / 60.0);
      }
    } else if ((prev.width - size.width).abs() > 2.0 ||
        (prev.height - size.height).abs() > 2.0) {
      // Scale existing particle positions proportionally to preserve continuity
      if (prev.width > 1.0 && prev.height > 1.0) {
        final sx = size.width / prev.width;
        final sy = size.height / prev.height;
        for (final p in _particles) {
          p.x *= sx;
          p.y *= sy;
          for (var k = 0; k < _kTrailCapacity; k++) {
            p.trailX[k] *= sx;
            p.trailY[k] *= sy;
          }
        }
      }
    }
  }

  void _syncParticles(int targetCount, Size size, {required bool stagger}) {
    while (_particles.length < targetCount) {
      _particles.add(_spawnParticle(size, stagger: stagger));
    }
    if (_particles.length > targetCount) {
      _particles.removeRange(targetCount, _particles.length);
    }
  }

  _VortexParticle _spawnParticle(Size size, {required bool stagger}) {
    final x = _rng.nextDouble() * size.width;
    final spreadY = widget.rangeY.clamp(4.0, size.height);
    final y = size.height * 0.5 + (_rng.nextDouble() * 2.0 - 1.0) * spreadY;
    final ttl = 1.4 + _rng.nextDouble() * 2.8;
    return _VortexParticle(
      x: x,
      y: y,
      vx: 0.0,
      vy: 0.0,
      life: stagger ? _rng.nextDouble() * ttl : 0.0,
      ttl: ttl,
      speedFactor: _rng.nextDouble(),
      radiusFactor: 0.65 + _rng.nextDouble() * 1.15,
      hueFactor: _rng.nextDouble(),
    );
  }

  void _respawn(_VortexParticle p, Size size) {
    final spreadY = widget.rangeY.clamp(4.0, size.height);
    p.x = _rng.nextDouble() * size.width;
    p.y = size.height * 0.5 + (_rng.nextDouble() * 2.0 - 1.0) * spreadY;
    p.vx = 0.0;
    p.vy = 0.0;
    p.life = 0.0;
    p.ttl = 1.4 + _rng.nextDouble() * 2.8;
    p.speedFactor = _rng.nextDouble();
    p.radiusFactor = 0.65 + _rng.nextDouble() * 1.15;
    p.hueFactor = _rng.nextDouble();
    p.resetTrail(p.x, p.y);
  }

  void _onTick(Duration elapsed) {
    if (_reduceMotion) {
      _lastTick = elapsed;
      return;
    }

    final previous = _lastTick;
    _lastTick = elapsed;
    if (previous == null || !_initializedForSize) return;

    final dt = ((elapsed - previous).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _stepSimulation(dt);
    _frameNotifier.value++;
  }

  void _stepSimulation(double dt) {
    final size = _canvasSize;
    if (size.isEmpty || _particles.isEmpty) return;

    // 60fps-normalized step scale so motion matches Aceternity's per-frame step
    final frameScale = dt * 60.0;
    _noiseTime += frameScale;

    final baseSpd = widget.baseSpeed.clamp(0.0, 12.0);
    final rngSpd = widget.rangeSpeed.clamp(0.0, 12.0);
    final z = _noiseTime * _zOff;
    final lerpFactor = (1.0 - math.pow(0.5, frameScale)).toDouble();

    for (var i = 0; i < _particles.length; i++) {
      final p = _particles[i];
      p.life += dt;

      final n =
          _noise.noise(p.x * _xOff, p.y * _yOff, z) *
          _noiseSteps *
          math.pi *
          2.0;

      p.vx = p.vx + (math.cos(n) - p.vx) * lerpFactor;
      p.vy = p.vy + (math.sin(n) - p.vy) * lerpFactor;

      final speed = (baseSpd + p.speedFactor * rngSpd) * frameScale * 1.55;
      p.x += p.vx * speed;
      p.y += p.vy * speed;
      p.pushTrail(p.x, p.y);

      final outOfBounds =
          p.x < -36.0 ||
          p.x > size.width + 36.0 ||
          p.y < -36.0 ||
          p.y > size.height + 36.0;
      if (outOfBounds || p.life >= p.ttl) {
        _respawn(p, size);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkBackdrop =
        ThemeData.estimateBrightnessForColor(widget.backgroundColor) ==
        Brightness.dark;

    return ColoredBox(
      color: widget.backgroundColor,
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final measured = constraints.biggest;
            if (measured.isFinite && measured.width > 0 && measured.height > 0) {
              _ensureInitialized(measured);
            }
            return Stack(
              fit: StackFit.passthrough,
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _VortexPainter(
                        frameNotifier: _frameNotifier,
                        particles: _particles,
                        baseHue: widget.baseHue,
                        hueRange: widget.hueRange,
                        baseRadius: widget.baseRadius.clamp(0.3, 8.0),
                        rangeY: widget.rangeY,
                        isDarkBackdrop: isDarkBackdrop,
                        onMeasureSize: _ensureInitialized,
                      ),
                    ),
                  ),
                ),
                if (widget.child != null) widget.child!,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _VortexPainter extends CustomPainter {
  _VortexPainter({
    required this.frameNotifier,
    required this.particles,
    required this.baseHue,
    required this.hueRange,
    required this.baseRadius,
    required this.rangeY,
    required this.isDarkBackdrop,
    required this.onMeasureSize,
  }) : super(repaint: frameNotifier);

  final ValueNotifier<int> frameNotifier;
  final List<_VortexParticle> particles;
  final double baseHue;
  final double hueRange;
  final double baseRadius;
  final double rangeY;
  final bool isDarkBackdrop;
  final ValueChanged<Size> onMeasureSize;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    onMeasureSize(size);

    final blend = isDarkBackdrop ? BlendMode.plus : BlendMode.srcOver;

    // 1. Subtle atmospheric bloom along the horizontal vortex ribbon band
    final bandHue = ((baseHue + hueRange * 0.45) % 360.0 + 360.0) % 360.0;
    final bandColor = HSLColor.fromAHSL(
      1.0,
      bandHue,
      0.95,
      isDarkBackdrop ? 0.52 : 0.42,
    ).toColor();

    final ribbonHalfH = (rangeY * 1.45).clamp(48.0, size.height * 0.75);
    final ribbonRadiusX = math.max(1.0, size.width * 0.58);
    final ribbonScaleY = (ribbonHalfH / ribbonRadiusX).clamp(0.12, 1.0);
    final ribbonPaint = Paint()
      ..blendMode = blend
      ..shader = ui.Gradient.radial(
        Offset.zero,
        ribbonRadiusX,
        [
          bandColor.withValues(alpha: isDarkBackdrop ? 0.14 : 0.08),
          bandColor.withValues(alpha: isDarkBackdrop ? 0.05 : 0.03),
          bandColor.withValues(alpha: 0.0),
        ],
        const [0.0, 0.52, 1.0],
      );
    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.5);
    canvas.scale(1.0, ribbonScaleY);
    canvas.drawCircle(Offset.zero, ribbonRadiusX, ribbonPaint);
    canvas.restore();

    // 2. Draw luminous swirling particle filament trails
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..blendMode = blend;

    final corePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..blendMode = blend;

    final headPaint = Paint()
      ..style = PaintingStyle.fill
      ..blendMode = blend;

    final lightness = isDarkBackdrop ? 0.62 : 0.44;
    final hotLightness = isDarkBackdrop ? 0.84 : 0.56;

    for (var i = 0; i < particles.length; i++) {
      final p = particles[i];
      if (p.trailCount < 2) continue;

      // Smooth fade-in and fade-out over particle lifetime (Aceternity fadeInOut)
      final halfTtl = p.ttl * 0.5;
      final lifeFade =
          (1.0 - ((p.life - halfTtl).abs() / math.max(0.001, halfTtl))).clamp(
            0.0,
            1.0,
          );
      if (lifeFade <= 0.01) continue;

      final hue = ((baseHue + p.hueFactor * hueRange) % 360.0 + 360.0) % 360.0;
      final baseColor = HSLColor.fromAHSL(1.0, hue, 1.0, lightness).toColor();
      final headColor = HSLColor.fromAHSL(
        1.0,
        hue,
        0.95,
        hotLightness,
      ).toColor();

      final radius = baseRadius * p.radiusFactor;
      final segments = p.trailCount - 1;
      final oldestIndex =
          (p.trailHead - segments + _kTrailCapacity) % _kTrailCapacity;

      // Build trail path and draw tapered segments
      for (var s = 0; s < segments; s++) {
        final idxA = (oldestIndex + s) % _kTrailCapacity;
        final idxB = (idxA + 1) % _kTrailCapacity;
        final pA = Offset(p.trailX[idxA], p.trailY[idxA]);
        final pB = Offset(p.trailX[idxB], p.trailY[idxB]);

        final progress = (s + 1) / segments; // 0 at tail -> 1 at head
        final segAlpha = lifeFade * progress * progress;

        // Soft outer luminous bloom stroke
        glowPaint
          ..strokeWidth = radius * (2.2 + 2.6 * progress)
          ..color = baseColor.withValues(
            alpha: (segAlpha * (isDarkBackdrop ? 0.22 : 0.14)).clamp(0.0, 1.0),
          );
        canvas.drawLine(pA, pB, glowPaint);

        // Crisp electric filament core
        corePaint
          ..strokeWidth = radius * (0.45 + 0.9 * progress)
          ..color = baseColor.withValues(
            alpha: (segAlpha * (isDarkBackdrop ? 0.88 : 0.72)).clamp(0.0, 1.0),
          );
        canvas.drawLine(pA, pB, corePaint);
      }

      // Luminous pinpoint tip at the leading head of the filament
      final headPos = Offset(p.trailX[p.trailHead], p.trailY[p.trailHead]);
      headPaint.color = headColor.withValues(
        alpha: (lifeFade * (isDarkBackdrop ? 0.85 : 0.65)).clamp(0.0, 1.0),
      );
      canvas.drawCircle(headPos, radius * 0.95, headPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _VortexPainter oldDelegate) {
    return oldDelegate.baseHue != baseHue ||
        oldDelegate.hueRange != hueRange ||
        oldDelegate.baseRadius != baseRadius ||
        oldDelegate.rangeY != rangeY ||
        oldDelegate.isDarkBackdrop != isDarkBackdrop;
  }
}
