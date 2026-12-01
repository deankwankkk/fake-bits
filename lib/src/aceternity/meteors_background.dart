import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Smooth `Ticker`-driven diagonal shooting meteors with glowing pinpoint heads
/// and tapering translucent gradient tails, faithful to Aceternity UI's Meteors.
class MeteorsBackground extends StatefulWidget {
  const MeteorsBackground({
    super.key,
    this.child,
    this.count = 20,
    this.speed = 1.0,
    this.angle = 215.0,
    this.meteorColor = const Color(0xFF94A3B8),
    this.tailLength = 90.0,
    this.backgroundColor,
  });

  /// Optional foreground content layered above the meteor shower.
  final Widget? child;

  /// Number of shooting meteors active in the shower.
  final int count;

  /// Speed multiplier for meteor travel velocity.
  final double speed;

  /// Meteor orientation angle in degrees. Defaults to `215.0`, matching
  /// Aceternity UI's iconic diagonal top-left to bottom-right streak.
  final double angle;

  /// Base color of each meteor's luminous halo and tapering tail.
  final Color meteorColor;

  /// Base pixel length of each meteor's gradient tail.
  final double tailLength;

  /// Optional solid backdrop color. Defaults to transparent so it can overlay
  /// cards or custom backgrounds seamlessly.
  final Color? backgroundColor;

  @override
  State<MeteorsBackground> createState() => _MeteorsBackgroundState();
}

class _Meteor {
  _Meteor({
    required this.lane,
    required this.progress,
    required this.speedScale,
    required this.lengthScale,
    required this.headRadius,
    required this.brightness,
    required this.delay,
  });

  double lane;
  double progress;
  double speedScale;
  double lengthScale;
  double headRadius;
  double brightness;
  double delay;
}

class _MeteorsBackgroundState extends State<MeteorsBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final math.Random _rng = math.Random(1337);
  final List<_Meteor> _meteors = [];
  Duration? _lastTick;

  @override
  void initState() {
    super.initState();
    _syncMeteorCount(widget.count.clamp(1, 120), initial: true);
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(covariant MeteorsBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextCount = widget.count.clamp(1, 120);
    if (nextCount != _meteors.length) {
      _syncMeteorCount(nextCount, initial: false);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _syncMeteorCount(int targetCount, {required bool initial}) {
    while (_meteors.length < targetCount) {
      _meteors.add(_createMeteor(stagger: initial));
    }
    if (_meteors.length > targetCount) {
      _meteors.removeRange(targetCount, _meteors.length);
    }
  }

  _Meteor _createMeteor({required bool stagger}) {
    return _Meteor(
      lane: _rng.nextDouble() * 2.0 - 1.0,
      progress: stagger ? _rng.nextDouble() : 0.0,
      speedScale: 0.55 + _rng.nextDouble() * 0.95,
      lengthScale: 0.65 + _rng.nextDouble() * 0.75,
      headRadius: 1.3 + _rng.nextDouble() * 1.15,
      brightness: 0.65 + _rng.nextDouble() * 0.35,
      delay: stagger ? 0.0 : _rng.nextDouble() * 0.85,
    );
  }

  void _respawnMeteor(_Meteor m) {
    m.lane = _rng.nextDouble() * 2.0 - 1.0;
    m.progress = 0.0;
    m.speedScale = 0.55 + _rng.nextDouble() * 0.95;
    m.lengthScale = 0.65 + _rng.nextDouble() * 0.75;
    m.headRadius = 1.3 + _rng.nextDouble() * 1.15;
    m.brightness = 0.65 + _rng.nextDouble() * 0.35;
    m.delay = 0.1 + _rng.nextDouble() * 0.9;
  }

  void _onTick(Duration elapsed) {
    final dtRaw = _lastTick == null
        ? 1 / 60.0
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastTick = elapsed;

    final speedMul = widget.speed.clamp(0.05, 6.0);
    final dt = dtRaw * speedMul;

    for (final m in _meteors) {
      if (m.delay > 0.0) {
        m.delay -= dt;
        continue;
      }
      // Average meteor crosses the full diagonal span in ~3.0 seconds at speed=1.
      m.progress += dt * 0.32 * m.speedScale;
      if (m.progress >= 1.0) {
        _respawnMeteor(m);
      }
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final content = ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _MeteorsPainter(
                meteors: _meteors,
                angleDegrees: widget.angle,
                meteorColor: widget.meteorColor,
                tailLength: widget.tailLength.clamp(12.0, 420.0),
                reduceMotion: reduceMotion,
              ),
            ),
          ),
          if (widget.child != null) widget.child!,
        ],
      ),
    );

    if (widget.backgroundColor != null) {
      return ColoredBox(color: widget.backgroundColor!, child: content);
    }
    return content;
  }
}

class _MeteorsPainter extends CustomPainter {
  const _MeteorsPainter({
    required this.meteors,
    required this.angleDegrees,
    required this.meteorColor,
    required this.tailLength,
    required this.reduceMotion,
  });

  final List<_Meteor> meteors;
  final double angleDegrees;
  final Color meteorColor;
  final double tailLength;
  final bool reduceMotion;

  static double _smoothstep(double edge0, double edge1, double x) {
    final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || meteors.isEmpty) return;

    // 215 deg matches Aceternity's CSS rotate-[215deg] translateX(-500px),
    // travelling at 35 deg below horizontal (top-left -> bottom-right).
    final travelRad = (angleDegrees - 180.0) * math.pi / 180.0;
    final ux = math.cos(travelRad);
    final uy = math.sin(travelRad);
    final vx = -uy;
    final vy = ux;

    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final maxTail = tailLength * 1.4;
    final halfU =
        0.5 * (size.width * ux.abs() + size.height * uy.abs()) + maxTail + 16.0;
    final halfV = 0.5 * (size.width * vx.abs() + size.height * vy.abs()) + 16.0;

    final headHot =
        Color.lerp(meteorColor, Colors.white, 0.78) ?? Colors.white;
    final tailMid =
        Color.lerp(meteorColor, Colors.white, 0.22) ?? meteorColor;

    final haloPaint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5);
    final headPaint = Paint();
    final tailPaint = Paint()..style = PaintingStyle.fill;

    for (final m in meteors) {
      if (!reduceMotion && m.delay > 0.0) continue;

      final p = m.progress.clamp(0.0, 1.0);
      final fadeIn = _smoothstep(0.0, 0.12, p);
      final fadeOut = 1.0 - _smoothstep(0.84, 1.0, p);
      final alpha = (fadeIn * fadeOut * m.brightness).clamp(0.0, 1.0);
      if (alpha <= 0.01) continue;

      final uCoord = (-1.0 + 2.0 * p) * halfU;
      final vCoord = m.lane * halfV;

      final headX = cx + vx * vCoord + ux * uCoord;
      final headY = cy + vy * vCoord + uy * uCoord;
      final len = tailLength * m.lengthScale;
      final tailX = headX - ux * len;
      final tailY = headY - uy * len;

      // Skip meteors wholly outside the viewport.
      final minX = math.min(headX, tailX);
      final maxX = math.max(headX, tailX);
      final minY = math.min(headY, tailY);
      final maxY = math.max(headY, tailY);
      if (maxX < -12 || minX > size.width + 12 || maxY < -12 || minY > size.height + 12) {
        continue;
      }

      final head = Offset(headX, headY);
      final tail = Offset(tailX, tailY);

      // Tapered ribbon polygon for a sleek needle-like meteor tail.
      final halfWHead = m.headRadius * 0.72;
      final path = Path()
        ..moveTo(headX + vx * halfWHead, headY + vy * halfWHead)
        ..lineTo(tailX, tailY)
        ..lineTo(headX - vx * halfWHead, headY - vy * halfWHead)
        ..close();

      final gradientRect = Rect.fromPoints(head, tail).inflate(1.0);
      tailPaint.shader = LinearGradient(
        begin: Alignment(
          headX < tailX ? -1.0 : (headX > tailX ? 1.0 : 0.0),
          headY < tailY ? -1.0 : (headY > tailY ? 1.0 : 0.0),
        ),
        end: Alignment(
          tailX < headX ? -1.0 : (tailX > headX ? 1.0 : 0.0),
          tailY < headY ? -1.0 : (tailY > headY ? 1.0 : 0.0),
        ),
        colors: [
          headHot.withValues(alpha: (0.92 * alpha).clamp(0.0, 1.0)),
          tailMid.withValues(alpha: (0.48 * alpha).clamp(0.0, 1.0)),
          meteorColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.28, 1.0],
      ).createShader(gradientRect);
      canvas.drawPath(path, tailPaint);

      // Soft outer glow halo around the meteor head.
      haloPaint.color = meteorColor.withValues(alpha: (0.65 * alpha).clamp(0.0, 1.0));
      canvas.drawCircle(head, m.headRadius * 2.4, haloPaint);

      // Crisp bright pinpoint head.
      headPaint.color = headHot.withValues(alpha: (0.98 * alpha).clamp(0.0, 1.0));
      canvas.drawCircle(head, m.headRadius, headPaint);
    }
  }

  @override
  bool shouldRepaint(_MeteorsPainter oldDelegate) => true;
}
