import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Interactive constellation & particle field that reacts smoothly to cursor
/// proximity with gentle repulsion and glowing proximity links, inspired by
/// React Bits Particles & Dot Grid.
class ParticlesBackground extends StatefulWidget {
  const ParticlesBackground({
    super.key,
    this.child,
    this.particleCount = 65,
    this.particleColor = const Color(0xFF9F7AEA),
    this.linkColor = const Color(0xFF6366F1),
    this.backgroundColor = const Color(0xFF060010),
    this.speed = 1.0,
    this.linkDistance = 120.0,
    this.interactionRadius = 150.0,
    this.enableLinks = true,
  });

  final Widget? child;
  final int particleCount;
  final Color particleColor;
  final Color linkColor;
  final Color backgroundColor;
  final double speed;
  final double linkDistance;
  final double interactionRadius;
  final bool enableLinks;

  @override
  State<ParticlesBackground> createState() => _ParticlesBackgroundState();
}

class _Particle {
  _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.radius,
    required this.alpha,
  });

  double x;
  double y;
  double vx;
  double vy;
  final double radius;
  final double alpha;
}

class _ParticlesBackgroundState extends State<ParticlesBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final List<_Particle> _particles = [];
  final math.Random _rng = math.Random(42);
  Size _lastSize = Size.zero;
  Offset? _pointer;
  Duration? _lastTick;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(ParticlesBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.particleCount != widget.particleCount &&
        !_lastSize.isEmpty) {
      _syncParticles(_lastSize);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _syncParticles(Size size) {
    while (_particles.length < widget.particleCount) {
      final angle = _rng.nextDouble() * math.pi * 2;
      final spd = 14.0 + _rng.nextDouble() * 28.0;
      _particles.add(
        _Particle(
          x: _rng.nextDouble() * size.width,
          y: _rng.nextDouble() * size.height,
          vx: math.cos(angle) * spd,
          vy: math.sin(angle) * spd,
          radius: 1.4 + _rng.nextDouble() * 2.2,
          alpha: 0.35 + _rng.nextDouble() * 0.65,
        ),
      );
    }
    if (_particles.length > widget.particleCount) {
      _particles.removeRange(widget.particleCount, _particles.length);
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == null
        ? 1 / 60.0
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;

    if (_lastSize.isEmpty) return;

    final w = _lastSize.width;
    final h = _lastSize.height;
    final ptr = _pointer;
    final ir = widget.interactionRadius;

    for (final p in _particles) {
      if (ptr != null) {
        final dx = p.x - ptr.dx;
        final dy = p.y - ptr.dy;
        final distSq = dx * dx + dy * dy;
        if (distSq > 1.0 && distSq < ir * ir) {
          final dist = math.sqrt(distSq);
          final force = (1.0 - dist / ir) * 240.0 * dt;
          p.vx += (dx / dist) * force;
          p.vy += (dy / dist) * force;
        }
      }

      // Gentle velocity damping back to cruising speed
      final speedSq = p.vx * p.vx + p.vy * p.vy;
      if (speedSq > 2400) {
        p.vx *= 0.96;
        p.vy *= 0.96;
      }

      p.x += p.vx * dt * widget.speed;
      p.y += p.vy * dt * widget.speed;

      if (p.x < 0) p.x += w;
      if (p.x > w) p.x -= w;
      if (p.y < 0) p.y += h;
      if (p.y > h) p.y -= h;
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: widget.backgroundColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          if (!size.isEmpty &&
              (_lastSize.isEmpty || _particles.length != widget.particleCount)) {
            _lastSize = size;
            _syncParticles(size);
          } else {
            _lastSize = size;
          }

          return MouseRegion(
            onHover: (e) => _pointer = e.localPosition,
            onExit: (_) => _pointer = null,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _ParticlesPainter(
                      particles: _particles,
                      pointer: _pointer,
                      particleColor: widget.particleColor,
                      linkColor: widget.linkColor,
                      linkDistance: widget.linkDistance,
                      interactionRadius: widget.interactionRadius,
                      enableLinks: widget.enableLinks,
                    ),
                  ),
                ),
                if (widget.child != null) widget.child!,
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ParticlesPainter extends CustomPainter {
  const _ParticlesPainter({
    required this.particles,
    required this.pointer,
    required this.particleColor,
    required this.linkColor,
    required this.linkDistance,
    required this.interactionRadius,
    required this.enableLinks,
  });

  final List<_Particle> particles;
  final Offset? pointer;
  final Color particleColor;
  final Color linkColor;
  final double linkDistance;
  final double interactionRadius;
  final bool enableLinks;

  @override
  void paint(Canvas canvas, Size size) {
    final linkDistSq = linkDistance * linkDistance;
    final linePaint = Paint()..strokeWidth = 0.9;
    final dotPaint = Paint();

    if (enableLinks) {
      for (int i = 0; i < particles.length; i++) {
        final a = particles[i];
        for (int j = i + 1; j < particles.length; j++) {
          final b = particles[j];
          final dx = a.x - b.x;
          final dy = a.y - b.y;
          final d2 = dx * dx + dy * dy;
          if (d2 < linkDistSq) {
            final t = 1.0 - math.sqrt(d2) / linkDistance;
            linePaint.color = linkColor.withValues(alpha: (t * 0.32).clamp(0.0, 1.0));
            canvas.drawLine(Offset(a.x, a.y), Offset(b.x, b.y), linePaint);
          }
        }
        if (pointer != null) {
          final dx = a.x - pointer!.dx;
          final dy = a.y - pointer!.dy;
          final d2 = dx * dx + dy * dy;
          if (d2 < interactionRadius * interactionRadius) {
            final t = 1.0 - math.sqrt(d2) / interactionRadius;
            linePaint.color = particleColor.withValues(alpha: (t * 0.45).clamp(0.0, 1.0));
            canvas.drawLine(Offset(a.x, a.y), pointer!, linePaint);
          }
        }
      }
    }

    for (final p in particles) {
      dotPaint.color = particleColor.withValues(alpha: p.alpha);
      canvas.drawCircle(Offset(p.x, p.y), p.radius, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_ParticlesPainter oldDelegate) => true;
}
