import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Cyberpunk 3D perspective warp-speed highway light trails streaking past the
/// viewer, accelerating into hyper-boost when holding the pointer or touching.
class HyperspeedBackground extends StatefulWidget {
  const HyperspeedBackground({
    super.key,
    this.child,
    this.leftLaneColor = const Color(0xFFD856BF),
    this.rightLaneColor = const Color(0xFF03B3C3),
    this.roadColor = const Color(0xFF0A0816),
    this.backgroundColor = const Color(0xFF05020C),
    this.speed = 1.0,
    this.boostMultiplier = 2.8,
    this.trailCount = 52,
    this.enableHoldBoost = true,
  });

  final Widget? child;
  final Color leftLaneColor;
  final Color rightLaneColor;
  final Color roadColor;
  final Color backgroundColor;
  final double speed;
  final double boostMultiplier;
  final int trailCount;
  final bool enableHoldBoost;

  @override
  State<HyperspeedBackground> createState() => _HyperspeedBackgroundState();
}

class _LightTrail {
  _LightTrail({
    required this.laneX,
    required this.z,
    required this.length,
    required this.speedScale,
    required this.isLeft,
    required this.thickness,
    required this.hueVariant,
  });

  double laneX;
  double z; // 0.02 (near camera) .. 1.0 (horizon)
  double length;
  double speedScale;
  bool isLeft;
  double thickness;
  double hueVariant;
}

class _HyperspeedBackgroundState extends State<HyperspeedBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final math.Random _rng = math.Random(1337);
  final List<_LightTrail> _trails = [];
  double _time = 0.0;
  double _roadTravel = 0.0;
  double _boostCurrent = 0.0;
  bool _isHolding = false;
  Duration? _lastTick;

  @override
  void initState() {
    super.initState();
    _initTrails();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(HyperspeedBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trailCount != widget.trailCount) {
      _initTrails();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _initTrails() {
    _trails.clear();
    final count = widget.trailCount.clamp(12, 120);
    for (int i = 0; i < count; i++) {
      final isLeft = i.isEven;
      final laneOffset = (isLeft ? -1.0 : 1.0) * (0.22 + _rng.nextDouble() * 0.72);
      _trails.add(
        _LightTrail(
          laneX: laneOffset,
          z: 0.04 + _rng.nextDouble() * 0.96,
          length: 0.05 + _rng.nextDouble() * 0.14,
          speedScale: 0.65 + _rng.nextDouble() * 0.85,
          isLeft: isLeft,
          thickness: 1.5 + _rng.nextDouble() * 2.6,
          hueVariant: _rng.nextDouble(),
        ),
      );
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == null
        ? 1 / 60.0
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;

    final targetBoost = (_isHolding && widget.enableHoldBoost) ? 1.0 : 0.0;
    _boostCurrent =
        ui.lerpDouble(_boostCurrent, targetBoost, (dt * 6.5).clamp(0.0, 1.0))!;

    final speedFactor = widget.speed *
        ui.lerpDouble(1.0, widget.boostMultiplier, _boostCurrent)!;
    _time += dt * speedFactor;
    _roadTravel += dt * speedFactor * 1.8;

    for (final trail in _trails) {
      // Left lane oncoming (moves toward camera faster), right lane receding/passing
      final directionSpeed = trail.isLeft ? 0.62 : 0.44;
      trail.z -= dt * speedFactor * directionSpeed * trail.speedScale;
      if (trail.z + trail.length < 0.02) {
        trail.z = 1.0 + _rng.nextDouble() * 0.25;
        trail.laneX =
            (trail.isLeft ? -1.0 : 1.0) * (0.20 + _rng.nextDouble() * 0.74);
      }
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return ColoredBox(
      color: widget.backgroundColor,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) {
          if (widget.enableHoldBoost) _isHolding = true;
        },
        onPointerUp: (_) => _isHolding = false,
        onPointerCancel: (_) => _isHolding = false,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                painter: _HyperspeedPainter(
                  trails: _trails,
                  time: reduceMotion ? 1.2 : _time,
                  roadTravel: reduceMotion ? 0.0 : _roadTravel,
                  boost: reduceMotion ? 0.0 : _boostCurrent,
                  leftLaneColor: widget.leftLaneColor,
                  rightLaneColor: widget.rightLaneColor,
                  roadColor: widget.roadColor,
                  backgroundColor: widget.backgroundColor,
                ),
              ),
            ),
            if (widget.child != null) widget.child!,
          ],
        ),
      ),
    );
  }
}

class _HyperspeedPainter extends CustomPainter {
  const _HyperspeedPainter({
    required this.trails,
    required this.time,
    required this.roadTravel,
    required this.boost,
    required this.leftLaneColor,
    required this.rightLaneColor,
    required this.roadColor,
    required this.backgroundColor,
  });

  final List<_LightTrail> trails;
  final double time;
  final double roadTravel;
  final double boost;
  final Color leftLaneColor;
  final Color rightLaneColor;
  final Color roadColor;
  final Color backgroundColor;

  // Project 3D road coordinate (laneX in -1.5..1.5, z in 0.03..1.0) to 2D canvas
  Offset _project(Size size, double laneX, double z, double yOffset) {
    final safeZ = z.clamp(0.025, 1.4);
    final fov = 1.0 + boost * 0.28;
    final invZ = (1.0 / safeZ) * fov;

    // Gentle highway S-curve sweeping toward horizon
    final curve = math.sin(time * 0.38) * 0.16 * (safeZ * safeZ);
    final horizonX = size.width * (0.5 + curve);
    final horizonY = size.height * (0.43 - boost * 0.02);

    // Subtle warp vibration during hyper-boost
    final shakeX = boost * math.sin(time * 42.0) * 1.4;
    final shakeY = boost * math.cos(time * 37.0) * 1.1;

    final roadHalfWidth = size.width * 0.135;
    final sx = horizonX + (laneX * roadHalfWidth) * invZ + shakeX;
    final sy = horizonY + (size.height * 0.095 + yOffset) * invZ + shakeY;
    return Offset(sx, sy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final rect = Offset.zero & size;
    final horizonCenter = _project(size, 0.0, 1.0, 0.0);

    // 1. Horizon cyberpunk glow
    final skyGlow = Paint()
      ..shader = RadialGradient(
        center: Alignment(
          (horizonCenter.dx / size.width) * 2.0 - 1.0,
          (horizonCenter.dy / size.height) * 2.0 - 1.0,
        ),
        radius: 0.72 + boost * 0.18,
        colors: [
          Color.lerp(leftLaneColor, rightLaneColor, 0.5)!
              .withValues(alpha: 0.34 + boost * 0.18),
          leftLaneColor.withValues(alpha: 0.12),
          Colors.transparent,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, skyGlow);

    // 2. Curved perspective highway deck
    const steps = 24;
    final roadPath = Path();
    final leftEdge = <Offset>[];
    final rightEdge = <Offset>[];
    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final z = ui.lerpDouble(0.035, 1.0, t)!;
      leftEdge.add(_project(size, -1.15, z, 0.0));
      rightEdge.add(_project(size, 1.15, z, 0.0));
    }
    roadPath.moveTo(leftEdge.first.dx, leftEdge.first.dy);
    for (int i = 1; i <= steps; i++) {
      roadPath.lineTo(leftEdge[i].dx, leftEdge[i].dy);
    }
    for (int i = steps; i >= 0; i--) {
      roadPath.lineTo(rightEdge[i].dx, rightEdge[i].dy);
    }
    roadPath.close();
    canvas.drawPath(roadPath, Paint()..color = roadColor);

    // 3. Road edge neon rails & rushing lane dividers
    final leftRailPaint = Paint()
      ..color = leftLaneColor.withValues(alpha: 0.38)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final rightRailPaint = Paint()
      ..color = rightLaneColor.withValues(alpha: 0.38)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    final leftRail = Path()..moveTo(leftEdge.first.dx, leftEdge.first.dy);
    final rightRail = Path()..moveTo(rightEdge.first.dx, rightEdge.first.dy);
    for (int i = 1; i <= steps; i++) {
      leftRail.lineTo(leftEdge[i].dx, leftEdge[i].dy);
      rightRail.lineTo(rightEdge[i].dx, rightEdge[i].dy);
    }
    canvas.drawPath(leftRail, leftRailPaint);
    canvas.drawPath(rightRail, rightRailPaint);

    // Center median dashed neon stripes
    final dashPaint = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.22)
      ..strokeCap = StrokeCap.round;
    const dashCount = 14;
    for (int i = 0; i < dashCount; i++) {
      final phase = ((i / dashCount) - (roadTravel * 0.28 % 1.0) + 1.0) % 1.0;
      final zNear = 0.04 + phase * phase * 0.92;
      final zFar = (zNear + 0.045 * (0.4 + phase)).clamp(0.05, 1.0);
      final p1 = _project(size, 0.0, zNear, 0.0);
      final p2 = _project(size, 0.0, zFar, 0.0);
      dashPaint.strokeWidth = (2.8 * (1.0 - phase)).clamp(0.4, 3.0);
      canvas.drawLine(p1, p2, dashPaint);
    }

    // 4. Overhead neon light-arch pylons streaking past
    const pylonCount = 9;
    final pylonPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < pylonCount; i++) {
      final phase = ((i / pylonCount) - (roadTravel * 0.22 % 1.0) + 1.0) % 1.0;
      final z = 0.05 + phase * phase * 0.94;
      final fade = ((1.0 - phase) * 0.55).clamp(0.0, 0.55);

      final lFoot = _project(size, -1.25, z, 0.0);
      final lTop = _project(size, -1.25, z, -size.height * 0.14);
      final rFoot = _project(size, 1.25, z, 0.0);
      final rTop = _project(size, 1.25, z, -size.height * 0.14);

      pylonPaint
        ..strokeWidth = (2.6 * (1.0 - phase)).clamp(0.5, 2.8)
        ..color = leftLaneColor.withValues(alpha: fade);
      canvas.drawLine(lFoot, lTop, pylonPaint);

      pylonPaint.color = rightLaneColor.withValues(alpha: fade);
      canvas.drawLine(rFoot, rTop, pylonPaint);
    }

    // 5. High-speed glowing neon light trails
    final glowPaint = Paint()
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    final corePaint = Paint()..strokeCap = StrokeCap.round;

    for (final trail in trails) {
      final zHead = trail.z.clamp(0.03, 1.0);
      final stretch = trail.length * (1.0 + boost * 1.45);
      final zTail = (trail.z + stretch).clamp(0.04, 1.02);
      if (zHead >= 0.99) continue;

      final pHead = _project(size, trail.laneX, zHead, -2.5);
      final pTail = _project(size, trail.laneX, zTail, -2.5);

      final depthScale = (1.0 - zHead).clamp(0.08, 1.0);
      final baseCol = trail.isLeft ? leftLaneColor : rightLaneColor;
      final col = Color.lerp(baseCol, Colors.white, trail.hueVariant * 0.28)!;

      final width = trail.thickness * (0.45 + depthScale * 1.65);

      glowPaint
        ..strokeWidth = width * 2.8
        ..shader = ui.Gradient.linear(
          pHead,
          pTail,
          [
            col.withValues(alpha: (0.72 * depthScale).clamp(0.0, 0.85)),
            col.withValues(alpha: 0.0),
          ],
        );
      canvas.drawLine(pHead, pTail, glowPaint);

      corePaint
        ..strokeWidth = width
        ..shader = ui.Gradient.linear(
          pHead,
          pTail,
          [
            Colors.white.withValues(alpha: (0.95 * depthScale).clamp(0.0, 1.0)),
            col.withValues(alpha: (0.85 * depthScale).clamp(0.0, 0.95)),
            col.withValues(alpha: 0.0),
          ],
          const [0.0, 0.28, 1.0],
        );
      canvas.drawLine(pHead, pTail, corePaint);
    }

    // 6. Horizon atmospheric mist band to blend distant trails cleanly
    final mist = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          backgroundColor.withValues(alpha: 0.72),
          Colors.transparent,
          Colors.transparent,
          backgroundColor.withValues(alpha: 0.55),
        ],
        stops: const [0.0, 0.36, 0.82, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, mist);
  }

  @override
  bool shouldRepaint(_HyperspeedPainter oldDelegate) => true;
}
