import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Raining luminous gradient beams that explode into glowing gravity-driven
/// spark bursts when colliding with the bottom edge, faithful to Aceternity UI's
/// Background Beams With Collision.
class BackgroundBeamsCollision extends StatefulWidget {
  const BackgroundBeamsCollision({
    super.key,
    this.child,
    this.beamCount = 7,
    this.speed = 1.0,
    this.beamColors = const [
      Color(0xFF6366F1),
      Color(0xFFA855F7),
      Color(0xFFEC4899),
    ],
    this.angle = 0.0,
    this.enableExplosion = true,
    this.backgroundColor,
  });

  /// Optional foreground content layered above the colliding beams.
  final Widget? child;

  /// Number of concurrent raining beams.
  final int beamCount;

  /// Animation speed multiplier for beams and explosions.
  final double speed;

  /// Gradient colors applied from tail to leading head of each beam.
  final List<Color> beamColors;

  /// Beam fall tilt angle in degrees (`0.0` = straight vertical rain, positive
  /// tilts down-right, negative tilts down-left; clamped to `-60`..`60`).
  final double angle;

  /// Whether beams trigger a glowing horizontal flash and spark burst on impact.
  final bool enableExplosion;

  /// Optional solid backdrop color. Defaults to an adaptive [BitsTheme] surface.
  final Color? backgroundColor;

  @override
  State<BackgroundBeamsCollision> createState() =>
      _BackgroundBeamsCollisionState();
}

class _CollisionBeam {
  _CollisionBeam({
    required this.laneIndex,
    required this.laneJitter,
    required this.length,
    required this.width,
    required this.speedScale,
    required this.distance,
    required this.cooldown,
  });

  int laneIndex;
  double laneJitter;
  double length;
  double width;
  double speedScale;
  double distance;
  double cooldown;
}

class _CollisionSpark {
  _CollisionSpark({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.radius,
    required this.color,
    required this.age,
    required this.maxAge,
  });

  double x;
  double y;
  double vx;
  double vy;
  double radius;
  Color color;
  double age;
  double maxAge;
}

class _ImpactFlash {
  _ImpactFlash({
    required this.x,
    required this.y,
    required this.age,
    required this.maxAge,
    required this.maxWidth,
    required this.color,
  });

  double x;
  double y;
  double age;
  double maxAge;
  double maxWidth;
  Color color;
}

class _BackgroundBeamsCollisionState extends State<BackgroundBeamsCollision>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final math.Random _rng = math.Random(42);
  final List<_CollisionBeam> _beams = [];
  final List<_CollisionSpark> _sparks = [];
  final List<_ImpactFlash> _flashes = [];

  Duration? _lastTick;
  Size _viewportSize = Size.zero;

  @override
  void initState() {
    super.initState();
    _syncBeamCount(widget.beamCount.clamp(1, 32), initial: true);
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(covariant BackgroundBeamsCollision oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextCount = widget.beamCount.clamp(1, 32);
    if (nextCount != _beams.length) {
      _syncBeamCount(nextCount, initial: false);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  List<Color> get _resolvedColors {
    if (widget.beamColors.isEmpty) {
      return const [
        Color(0xFF6366F1),
        Color(0xFFA855F7),
        Color(0xFFEC4899),
      ];
    }
    if (widget.beamColors.length == 1) {
      final c = widget.beamColors.first;
      return [c.withValues(alpha: 0.4), c, c];
    }
    return widget.beamColors;
  }

  void _syncBeamCount(int targetCount, {required bool initial}) {
    while (_beams.length < targetCount) {
      final idx = _beams.length;
      _beams.add(_createBeam(idx, stagger: initial));
    }
    if (_beams.length > targetCount) {
      _beams.removeRange(targetCount, _beams.length);
    }
    for (int i = 0; i < _beams.length; i++) {
      _beams[i].laneIndex = i;
    }
  }

  _CollisionBeam _createBeam(int laneIndex, {bool stagger = false}) {
    final len = 54.0 + _rng.nextDouble() * 84.0;
    return _CollisionBeam(
      laneIndex: laneIndex,
      laneJitter: (_rng.nextDouble() - 0.5) * 0.65,
      length: len,
      width: 1.5 + _rng.nextDouble() * 1.5,
      speedScale: 0.72 + _rng.nextDouble() * 0.66,
      distance: stagger ? _rng.nextDouble() * 340.0 : -len,
      cooldown: stagger ? _rng.nextDouble() * 1.2 : 0.25 + _rng.nextDouble() * 1.6,
    );
  }

  void _resetBeam(_CollisionBeam beam) {
    beam.laneJitter = (_rng.nextDouble() - 0.5) * 0.65;
    beam.length = 54.0 + _rng.nextDouble() * 84.0;
    beam.width = 1.5 + _rng.nextDouble() * 1.5;
    beam.speedScale = 0.72 + _rng.nextDouble() * 0.66;
    beam.distance = -beam.length;
    beam.cooldown = 0.22 + _rng.nextDouble() * 1.65;
  }

  void _spawnExplosion(double hitX, double hitY) {
    final palette = _resolvedColors;
    final flashColor = palette[palette.length ~/ 2];

    _flashes.add(
      _ImpactFlash(
        x: hitX,
        y: hitY,
        age: 0.0,
        maxAge: 0.42,
        maxWidth: 68.0 + _rng.nextDouble() * 44.0,
        color: flashColor,
      ),
    );

    final sparkCount = 18 + _rng.nextInt(7);
    for (int i = 0; i < sparkCount; i++) {
      // Fan upward & outward across upper hemisphere (-165deg to -15deg).
      final theta = -math.pi * (0.08 + _rng.nextDouble() * 0.84);
      final launchSpeed = 55.0 + _rng.nextDouble() * 165.0;
      final color = palette[_rng.nextInt(palette.length)];
      _sparks.add(
        _CollisionSpark(
          x: hitX + (_rng.nextDouble() - 0.5) * 6.0,
          y: hitY - 1.5,
          vx: math.cos(theta) * launchSpeed,
          vy: math.sin(theta) * launchSpeed,
          radius: 1.3 + _rng.nextDouble() * 1.9,
          color: color,
          age: 0.0,
          maxAge: 0.50 + _rng.nextDouble() * 0.55,
        ),
      );
    }

    // Cap particle budget to guarantee smooth 60/120fps under high beam counts.
    if (_sparks.length > 360) {
      _sparks.removeRange(0, _sparks.length - 360);
    }
  }

  void _onTick(Duration elapsed) {
    final dtRaw = _lastTick == null
        ? 1 / 60.0
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastTick = elapsed;

    final size = _viewportSize;
    if (size.isEmpty) return;

    final speedMul = widget.speed.clamp(0.05, 5.0);
    final dt = dtRaw * speedMul;

    final clampedAngle = widget.angle.clamp(-60.0, 60.0);
    final rad = clampedAngle * math.pi / 180.0;
    final dirX = math.sin(rad);
    final dirY = math.cos(rad);
    final travelLimit = (size.height / dirY) + 4.0;
    final baseSpeed = math.max(220.0, size.height * 0.62);
    final count = math.max(1, _beams.length);

    for (final beam in _beams) {
      if (beam.cooldown > 0.0) {
        beam.cooldown -= dt;
        continue;
      }

      beam.distance += baseSpeed * beam.speedScale * dt;

      if (beam.distance >= travelLimit) {
        if (widget.enableExplosion) {
          final laneWidth = size.width / count;
          final originX =
              (beam.laneIndex + 0.5 + beam.laneJitter * 0.5) * laneWidth -
                  dirX * size.height * 0.35;
          final hitX = originX + dirX * travelLimit;
          if (hitX >= -24.0 && hitX <= size.width + 24.0) {
            _spawnExplosion(hitX.clamp(4.0, size.width - 4.0), size.height - 1.5);
          }
        }
        _resetBeam(beam);
      }
    }

    // Integrate sparks with gravity and subtle aerodynamic drag.
    const gravity = 360.0;
    final drag = math.pow(0.965, dtRaw * 60.0).toDouble();
    for (int i = _sparks.length - 1; i >= 0; i--) {
      final s = _sparks[i];
      s.age += dtRaw * (0.75 + 0.25 * speedMul);
      if (s.age >= s.maxAge) {
        _sparks.removeAt(i);
        continue;
      }
      s.vy += gravity * dtRaw;
      s.vx *= drag;
      s.vy *= drag;
      s.x += s.vx * dtRaw;
      s.y += s.vy * dtRaw;
    }

    // Update impact flashes.
    for (int i = _flashes.length - 1; i >= 0; i--) {
      final f = _flashes[i];
      f.age += dtRaw;
      if (f.age >= f.maxAge) {
        _flashes.removeAt(i);
      }
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final colors = _resolvedColors;

    return LayoutBuilder(
      builder: (context, constraints) {
        _viewportSize = constraints.biggest;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: widget.backgroundColor,
            gradient: widget.backgroundColor == null
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: theme.isDark
                        ? const [Color(0xFF0A0B14), Color(0xFF04050B)]
                        : const [Color(0xFFF8FAFC), Color(0xFFEEF2F6)],
                  )
                : null,
          ),
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _BeamsCollisionPainter(
                      beams: _beams,
                      sparks: reduceMotion ? const [] : _sparks,
                      flashes: reduceMotion ? const [] : _flashes,
                      beamColors: colors,
                      angleDegrees: widget.angle.clamp(-60.0, 60.0),
                      isDark: theme.isDark,
                      reduceMotion: reduceMotion,
                    ),
                  ),
                ),
                if (widget.child != null) widget.child!,
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BeamsCollisionPainter extends CustomPainter {
  const _BeamsCollisionPainter({
    required this.beams,
    required this.sparks,
    required this.flashes,
    required this.beamColors,
    required this.angleDegrees,
    required this.isDark,
    required this.reduceMotion,
  });

  final List<_CollisionBeam> beams;
  final List<_CollisionSpark> sparks;
  final List<_ImpactFlash> flashes;
  final List<Color> beamColors;
  final double angleDegrees;
  final bool isDark;
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final rad = angleDegrees * math.pi / 180.0;
    final dirX = math.sin(rad);
    final dirY = math.cos(rad);
    final count = math.max(1, beams.length);
    final laneWidth = size.width / count;

    // Subtle bottom collision floor hairline.
    final floorY = size.height - 1.0;
    final floorPaint = Paint()
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          beamColors.first.withValues(alpha: isDark ? 0.22 : 0.16),
          beamColors.last.withValues(alpha: isDark ? 0.22 : 0.16),
          Colors.transparent,
        ],
        stops: const [0.0, 0.25, 0.75, 1.0],
      ).createShader(Rect.fromLTWH(0, floorY - 1, size.width, 2));
    canvas.drawLine(Offset(0, floorY), Offset(size.width, floorY), floorPaint);

    // Paint falling beams.
    final gradientColors = <Color>[
      beamColors.first.withValues(alpha: 0.0),
      ...beamColors,
      Color.lerp(beamColors.last, Colors.white, isDark ? 0.55 : 0.25) ??
          beamColors.last,
    ];

    for (int i = 0; i < beams.length; i++) {
      final beam = beams[i];
      if (!reduceMotion && beam.cooldown > 0.0) continue;

      final dist = reduceMotion
          ? size.height * (0.25 + (i % 4) * 0.18)
          : beam.distance;
      final originX =
          (beam.laneIndex + 0.5 + beam.laneJitter * 0.5) * laneWidth -
              dirX * size.height * 0.35;

      final head = Offset(originX + dirX * dist, dirY * dist);
      final tail = Offset(
        head.dx - dirX * beam.length,
        head.dy - dirY * beam.length,
      );

      if (head.dy < -10.0 && tail.dy < -10.0) continue;

      final shaderRect = Rect.fromPoints(tail, head).inflate(2.0);
      final beamShader = LinearGradient(
        begin: Alignment(
          tail.dx < head.dx ? -1.0 : (tail.dx > head.dx ? 1.0 : 0.0),
          -1.0,
        ),
        end: Alignment(
          head.dx > tail.dx ? 1.0 : (head.dx < tail.dx ? -1.0 : 0.0),
          1.0,
        ),
        colors: gradientColors,
      ).createShader(shaderRect);

      // Soft luminous outer aura.
      final glowPaint = Paint()
        ..shader = beamShader
        ..strokeWidth = beam.width * 3.0
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.0)
        ..color = Colors.white.withValues(alpha: isDark ? 0.55 : 0.35);
      canvas.drawLine(tail, head, glowPaint);

      // Crisp inner beam core.
      final corePaint = Paint()
        ..shader = beamShader
        ..strokeWidth = beam.width
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(tail, head, corePaint);

      // Tiny glowing tip specular bead.
      canvas.drawCircle(
        head,
        beam.width * 0.9,
        Paint()
          ..color = (Color.lerp(beamColors.last, Colors.white, 0.72) ??
                  Colors.white)
              .withValues(alpha: isDark ? 0.92 : 0.75)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.0),
      );
    }

    // Paint collision horizontal flashes along the floor.
    for (final flash in flashes) {
      final t = (flash.age / flash.maxAge).clamp(0.0, 1.0);
      final fade = math.sin((1.0 - t) * math.pi * 0.5);
      final halfW = (flash.maxWidth * (0.35 + 0.65 * Curves.easeOut.transform(t))) * 0.5;
      final start = Offset(flash.x - halfW, flash.y);
      final end = Offset(flash.x + halfW, flash.y);
      final rect = Rect.fromLTRB(start.dx, flash.y - 6, end.dx, flash.y + 6);

      final haloPaint = Paint()
        ..strokeWidth = 5.0
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0)
        ..shader = LinearGradient(
          colors: [
            flash.color.withValues(alpha: 0.0),
            flash.color.withValues(alpha: (0.9 * fade).clamp(0.0, 1.0)),
            flash.color.withValues(alpha: 0.0),
          ],
        ).createShader(rect);
      canvas.drawLine(start, end, haloPaint);

      final coreFlashPaint = Paint()
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: (0.95 * fade).clamp(0.0, 1.0)),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(rect);
      canvas.drawLine(start, end, coreFlashPaint);
    }

    // Paint collision sparks arcing outward under gravity.
    for (final spark in sparks) {
      final t = (spark.age / spark.maxAge).clamp(0.0, 1.0);
      final alpha = ((1.0 - t) * (1.0 - t * 0.35)).clamp(0.0, 1.0);
      if (alpha <= 0.01) continue;

      final pos = Offset(spark.x, spark.y);
      final r = spark.radius * (1.0 - t * 0.55);

      // Subtle velocity streak behind each spark.
      final trail = Offset(spark.x - spark.vx * 0.025, spark.y - spark.vy * 0.025);
      canvas.drawLine(
        trail,
        pos,
        Paint()
          ..color = spark.color.withValues(alpha: alpha * 0.55)
          ..strokeWidth = r * 1.1
          ..strokeCap = StrokeCap.round,
      );

      // Outer glow + bright core dot.
      canvas.drawCircle(
        pos,
        r * 2.1,
        Paint()
          ..color = spark.color.withValues(alpha: alpha * 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
      );
      canvas.drawCircle(
        pos,
        r,
        Paint()
          ..color = (Color.lerp(spark.color, Colors.white, 0.55) ?? spark.color)
              .withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_BeamsCollisionPainter oldDelegate) => true;
}
