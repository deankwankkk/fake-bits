import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Interactive fluid-paint / rainbow smoke trail effect reacting to pointer
/// velocity and click splashes, inspired by React Bits Splash Cursor.
///
/// Uses a high-FPS velocity-advected vortex particle and ribbon canvas painter
/// with curl-noise turbulence. Automatically stops its [Ticker] when all fluid
/// plumes dissipate.
class SplashCursor extends StatefulWidget {
  const SplashCursor({
    super.key,
    this.child,
    this.palette,
    this.rainbow = true,
    this.splatRadius = 34.0,
    this.splatForce = 1.0,
    this.dissipation = 0.97,
    this.curlStrength = 32.0,
    this.maxParticles = 240,
    this.clickSplashCount = 20,
    this.opacity = 0.85,
    this.blendMode,
    this.size = 1.0,
    this.swirl = 3.0,
    this.clickSplash = true,
  });

  /// Optional subtree wrapped by the fluid canvas.
  final Widget? child;

  /// Optional fixed palette for fluid hues. Used when [rainbow] is `false` or
  /// as accents if explicitly supplied.
  final List<Color>? palette;

  /// Continuously cycles vibrant spectrum hues when `true` and [palette] is null.
  final bool rainbow;

  /// Base radius of each fluid puff.
  final double splatRadius;

  /// Multiplier applied to injected pointer velocity.
  final double splatForce;

  /// Velocity & trail persistence retention factor per frame-step
  /// (`0.7`–`0.995`, higher = longer lasting trails).
  final double dissipation;

  /// Base intensity of swirling curl-noise vortex advection.
  final double curlStrength;

  /// Upper bound on live fluid puffs to preserve consistent frame rate.
  final int maxParticles;

  /// Number of radial fluid plumes emitted on click/tap.
  final int clickSplashCount;

  /// Overall opacity multiplier of the fluid effect.
  final double opacity;

  /// Optional blend mode; defaults to [BlendMode.screen] in dark mode and
  /// [BlendMode.srcOver] in light mode.
  final BlendMode? blendMode;

  /// Brush/plume radius multiplier applied to [splatRadius] (default `1.0`).
  final double size;

  /// Curl & vorticity swirl strength (`0.0` = laminar, `3.0` = default fluid
  /// swirl, higher = dramatic vortex curls).
  final double swirl;

  /// Emits a radial fluid ink burst on pointer click/tap when `true`.
  final bool clickSplash;

  @override
  State<SplashCursor> createState() => _SplashCursorState();
}

class _FluidPuff {
  _FluidPuff({
    required this.x,
    required this.y,
    required this.prevX,
    required this.prevY,
    required this.vx,
    required this.vy,
    required this.radius,
    required this.maxRadius,
    required this.color,
    required this.life,
    required this.maxLife,
    required this.spin,
    required this.seed,
  });

  double x;
  double y;
  double prevX;
  double prevY;
  double vx;
  double vy;
  double radius;
  double maxRadius;
  Color color;
  double life;
  double maxLife;
  double spin;
  double seed;
}

class _SplashCursorState extends State<SplashCursor>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final List<_FluidPuff> _puffs = [];
  final math.Random _rng = math.Random();

  Duration _lastElapsed = Duration.zero;
  double _time = 0.0;
  double _hue = 260.0;
  Offset? _lastPointer;
  DateTime? _lastMoveTime;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void didUpdateWidget(covariant SplashCursor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_puffs.length > widget.maxParticles) {
      _puffs.removeRange(0, _puffs.length - widget.maxParticles);
    }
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

  Color _nextColor(BuildContext context, {double hueShift = 0.0}) {
    if (widget.palette != null && widget.palette!.isNotEmpty) {
      final index =
          ((_time * 3.0 + hueShift / 30.0).floor()) % widget.palette!.length;
      return widget.palette![index.abs()];
    }
    if (!widget.rainbow) {
      final theme = BitsTheme.of(context);
      return Color.lerp(theme.primary, theme.accent, _rng.nextDouble()) ??
          theme.primary;
    }
    final h = (_hue + hueShift) % 360.0;
    return HSVColor.fromAHSV(1.0, h < 0 ? h + 360.0 : h, 0.88, 1.0).toColor();
  }

  void _emitMove(Offset pos) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) return;

    final now = DateTime.now();
    final prev = _lastPointer;
    final dt = _lastMoveTime == null
        ? 0.016
        : (now.difference(_lastMoveTime!).inMicroseconds / 1e6)
            .clamp(0.004, 0.06);

    _lastPointer = pos;
    _lastMoveTime = now;

    if (prev == null) {
      _spawnPuff(pos, Offset.zero, radiusScale: 0.75);
      _ensureTicking();
      return;
    }

    final delta = pos - prev;
    final dist = delta.distance;
    if (dist < 1.5) return;

    final velocity = (delta / dt) * 0.22 * widget.splatForce;
    final clampedSpeed = velocity.distance.clamp(0.0, 520.0);
    final dir = velocity.distance > 0.001
        ? velocity / velocity.distance
        : Offset.zero;
    final clampedVel = dir * clampedSpeed;

    _hue = (_hue + dist * 0.38) % 360.0;

    final steps = (dist / 12.0).ceil().clamp(1, 6);
    for (int s = 0; s < steps; s++) {
      final t = (s + 1) / steps;
      final interp = Offset.lerp(prev, pos, t)!;
      final jitter = Offset(
        (_rng.nextDouble() - 0.5) * 6.0,
        (_rng.nextDouble() - 0.5) * 6.0,
      );
      _spawnPuff(
        interp + jitter,
        clampedVel * (0.75 + _rng.nextDouble() * 0.5),
        radiusScale: (0.65 + (clampedSpeed / 520.0) * 0.75),
        hueShift: s * 5.0,
      );
    }

    _ensureTicking();
  }

  void _emitClickSplash(Offset pos) {
    _lastPointer = pos;
    _lastMoveTime = DateTime.now();

    if (!widget.clickSplash) return;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) return;

    _hue = (_hue + 48.0) % 360.0;
    final count = widget.clickSplashCount;
    for (int i = 0; i < count; i++) {
      final angle =
          (math.pi * 2 * i) / count + (_rng.nextDouble() - 0.5) * 0.35;
      final speed =
          (120.0 + _rng.nextDouble() * 240.0) * widget.splatForce;
      final vel = Offset(math.cos(angle) * speed, math.sin(angle) * speed);
      _spawnPuff(
        pos + Offset(math.cos(angle) * 6.0, math.sin(angle) * 6.0),
        vel,
        radiusScale: 0.9 + _rng.nextDouble() * 0.75,
        lifeScale: 1.25,
        hueShift: i * (70.0 / math.max(1, count)),
      );
    }
    _ensureTicking();
  }

  void _spawnPuff(
    Offset pos,
    Offset vel, {
    double radiusScale = 1.0,
    double lifeScale = 1.0,
    double hueShift = 0.0,
  }) {
    if (_puffs.length >= widget.maxParticles) {
      _puffs.removeAt(0);
    }
    final sizeMul = widget.size.clamp(0.2, 4.0);
    final baseR = widget.splatRadius * sizeMul * radiusScale;

    // Map dissipation (0.70..0.995) cleanly to trail persistence duration.
    final dissipNorm = ((widget.dissipation.clamp(0.7, 0.995) - 0.7) / 0.295)
        .clamp(0.0, 1.0);
    final persistenceScale = 0.55 + dissipNorm * 1.15;
    final maxLife =
        (0.68 + _rng.nextDouble() * 0.50) * lifeScale * persistenceScale;

    _puffs.add(
      _FluidPuff(
        x: pos.dx,
        y: pos.dy,
        prevX: pos.dx - vel.dx * 0.016,
        prevY: pos.dy - vel.dy * 0.016,
        vx: vel.dx,
        vy: vel.dy,
        radius: baseR * 0.55,
        maxRadius: baseR * (1.7 + _rng.nextDouble() * 0.6),
        color: _nextColor(context, hueShift: hueShift),
        life: maxLife,
        maxLife: maxLife,
        spin: (_rng.nextBool() ? 1.0 : -1.0) * (1.2 + _rng.nextDouble() * 2.2),
        seed: _rng.nextDouble() * math.pi * 2,
      ),
    );
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 1 / 60.0
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.045);
    _lastElapsed = elapsed;
    _time += dt;

    final drag =
        math.pow(widget.dissipation.clamp(0.7, 0.995), dt * 60.0).toDouble();
    final swirlFactor = (widget.swirl / 3.0).clamp(0.0, 5.0);
    final curl = widget.curlStrength * swirlFactor;

    for (int i = _puffs.length - 1; i >= 0; i--) {
      final p = _puffs[i];
      p.life -= dt;
      if (p.life <= 0) {
        _puffs.removeAt(i);
        continue;
      }

      p.prevX = p.x;
      p.prevY = p.y;

      // Smooth pseudo-curl noise field so plumes swirl like real fluid.
      final nx = p.x * 0.011 + _time * 0.9 + p.seed;
      final ny = p.y * 0.011 - _time * 0.7;
      final curlX = math.sin(ny * 2.1 + math.cos(nx * 1.4)) * curl;
      final curlY = math.cos(nx * 2.1 - math.sin(ny * 1.4)) * curl;

      // Tangential vortex swirl proportional to current velocity and swirl.
      final swirlX = -p.vy * p.spin * 0.32 * swirlFactor;
      final swirlY = p.vx * p.spin * 0.32 * swirlFactor;

      p.vx = (p.vx + (curlX + swirlX) * dt) * drag;
      p.vy = (p.vy + (curlY + swirlY) * dt) * drag;

      p.x += p.vx * dt;
      p.y += p.vy * dt;

      final progress = 1.0 - (p.life / p.maxLife).clamp(0.0, 1.0);
      p.radius = p.radius +
          (p.maxRadius - p.radius) * (dt * 2.8 * (1.0 - progress * 0.5));
    }

    if (_puffs.isEmpty) {
      _ticker.stop();
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final resolvedBlend =
        widget.blendMode ?? (theme.isDark ? BlendMode.screen : BlendMode.srcOver);

    return MouseRegion(
      onHover: (e) => _emitMove(e.localPosition),
      onExit: (_) {
        _lastPointer = null;
        _lastMoveTime = null;
      },
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => _emitClickSplash(e.localPosition),
        onPointerMove: (e) => _emitMove(e.localPosition),
        onPointerUp: (_) {
          _lastPointer = null;
          _lastMoveTime = null;
        },
        onPointerCancel: (_) {
          _lastPointer = null;
          _lastMoveTime = null;
        },
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child ?? const SizedBox.expand(),
            if (_puffs.isNotEmpty)
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: ClipRect(
                      child: CustomPaint(
                        painter: _SplashFluidPainter(
                          puffs: _puffs,
                          opacity: widget.opacity,
                          blendMode: resolvedBlend,
                          isDark: theme.isDark,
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

class _SplashFluidPainter extends CustomPainter {
  const _SplashFluidPainter({
    required this.puffs,
    required this.opacity,
    required this.blendMode,
    required this.isDark,
  });

  final List<_FluidPuff> puffs;
  final double opacity;
  final BlendMode blendMode;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (puffs.isEmpty) return;

    final useLayer = blendMode != BlendMode.srcOver;
    if (useLayer) {
      canvas.saveLayer(
        Offset.zero & size,
        Paint()..blendMode = blendMode,
      );
    }

    final ribbonPaint = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (final p in puffs) {
      final norm = (p.life / p.maxLife).clamp(0.0, 1.0);
      // Fast attack, silky exponential fade.
      final fade = math.sin(norm * math.pi * 0.5) * norm;
      final alpha = (fade * opacity * (isDark ? 0.62 : 0.48)).clamp(0.0, 1.0);
      if (alpha <= 0.004) continue;

      final center = Offset(p.x, p.y);
      final prev = Offset(p.prevX, p.prevY);

      // Soft radial fluid bloom.
      final puffPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            p.color.withValues(alpha: alpha),
            p.color.withValues(alpha: alpha * 0.45),
            p.color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: p.radius));

      canvas.drawCircle(center, p.radius, puffPaint);

      // Velocity-stretched fluid ribbon filament for smooth silky streaks.
      final stretch = center - prev;
      if (stretch.distanceSquared > 1.2) {
        final tail = center - stretch * 3.2;
        ribbonPaint
          ..strokeWidth = (p.radius * 0.68).clamp(4.0, 42.0)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, p.radius * 0.28)
          ..color = p.color.withValues(alpha: (alpha * 0.55).clamp(0.0, 1.0));
        canvas.drawLine(tail, center, ribbonPaint);
      }
    }

    if (useLayer) {
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_SplashFluidPainter oldDelegate) => true;
}
