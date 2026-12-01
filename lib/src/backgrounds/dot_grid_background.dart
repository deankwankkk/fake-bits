import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Interactive uniform dot matrix background that swells, shifts color, and
/// ripples radially away from the cursor and click shockwaves.
class DotGridBackground extends StatefulWidget {
  const DotGridBackground({
    super.key,
    this.child,
    this.dotSize = 3.2,
    this.gap = 26.0,
    this.baseColor,
    this.activeColor,
    this.proximity = 145.0,
    this.shockRadius = 260.0,
    this.shockStrength = 16.0,
    this.backgroundColor,
  });

  final Widget? child;
  final double dotSize;
  final double gap;
  final Color? baseColor;
  final Color? activeColor;
  final double proximity;
  final double shockRadius;
  final double shockStrength;
  final Color? backgroundColor;

  @override
  State<DotGridBackground> createState() => _DotGridBackgroundState();
}

class _Shockwave {
  _Shockwave({
    required this.origin,
    required this.age,
  });

  final Offset origin;
  double age;
}

class _DotGridBackgroundState extends State<DotGridBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final List<_Shockwave> _shockwaves = [];
  Offset? _pointerTarget;
  Offset? _pointerSmooth;
  double _pointerPresence = 0.0;
  Duration? _lastTick;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == null
        ? 1 / 60.0
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;

    bool needsRepaint = false;

    if (_pointerTarget != null) {
      if (_pointerSmooth == null) {
        _pointerSmooth = _pointerTarget;
      } else {
        final f = (dt * 14.0).clamp(0.0, 1.0);
        final next = Offset(
          _pointerSmooth!.dx + (_pointerTarget!.dx - _pointerSmooth!.dx) * f,
          _pointerSmooth!.dy + (_pointerTarget!.dy - _pointerSmooth!.dy) * f,
        );
        if ((next - _pointerSmooth!).distanceSquared > 0.01) {
          _pointerSmooth = next;
          needsRepaint = true;
        }
      }
      if (_pointerPresence < 1.0) {
        _pointerPresence = (_pointerPresence + dt * 6.0).clamp(0.0, 1.0);
        needsRepaint = true;
      }
    } else if (_pointerPresence > 0.0) {
      _pointerPresence = (_pointerPresence - dt * 4.5).clamp(0.0, 1.0);
      if (_pointerPresence == 0.0) {
        _pointerSmooth = null;
      }
      needsRepaint = true;
    }

    if (_shockwaves.isNotEmpty) {
      for (final wave in _shockwaves) {
        wave.age += dt;
      }
      _shockwaves.removeWhere((w) => w.age > 1.15);
      needsRepaint = true;
    }

    if (needsRepaint && mounted) {
      setState(() {});
    }
  }

  void _spawnShockwave(Offset position) {
    _shockwaves.add(_Shockwave(origin: position, age: 0.0));
    if (_shockwaves.length > 6) {
      _shockwaves.removeAt(0);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final bg = widget.backgroundColor ?? theme.background;
    final baseCol = widget.baseColor ??
        (theme.isDark
            ? const Color(0xFF2B2446)
            : const Color(0xFFCBC5E0));
    final activeCol = widget.activeColor ?? theme.primary;

    return ColoredBox(
      color: bg,
      child: MouseRegion(
        onHover: (e) {
          _pointerTarget = e.localPosition;
        },
        onExit: (_) {
          _pointerTarget = null;
        },
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) {
            _pointerTarget = e.localPosition;
            if (!reduceMotion) {
              _spawnShockwave(e.localPosition);
            }
          },
          onPointerMove: (e) {
            _pointerTarget = e.localPosition;
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: CustomPaint(
                  painter: _DotGridPainter(
                    dotSize: widget.dotSize,
                    gap: widget.gap,
                    baseColor: baseCol,
                    activeColor: activeCol,
                    proximity: widget.proximity,
                    shockRadius: widget.shockRadius,
                    shockStrength: widget.shockStrength,
                    pointer: reduceMotion ? null : _pointerSmooth,
                    pointerPresence: reduceMotion ? 0.0 : _pointerPresence,
                    shockwaves: reduceMotion ? const [] : _shockwaves,
                  ),
                ),
              ),
              if (widget.child != null) widget.child!,
            ],
          ),
        ),
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter({
    required this.dotSize,
    required this.gap,
    required this.baseColor,
    required this.activeColor,
    required this.proximity,
    required this.shockRadius,
    required this.shockStrength,
    required this.pointer,
    required this.pointerPresence,
    required this.shockwaves,
  });

  final double dotSize;
  final double gap;
  final Color baseColor;
  final Color activeColor;
  final double proximity;
  final double shockRadius;
  final double shockStrength;
  final Offset? pointer;
  final double pointerPresence;
  final List<_Shockwave> shockwaves;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || gap <= 2.0) return;

    final cols = (size.width / gap).floor() + 1;
    final rows = (size.height / gap).floor() + 1;
    final offsetX = (size.width - (cols - 1) * gap) * 0.5;
    final offsetY = (size.height - (rows - 1) * gap) * 0.5;

    final proxSq = proximity * proximity;
    final paint = Paint()..style = PaintingStyle.fill;

    for (int r = 0; r < rows; r++) {
      final baseY = offsetY + r * gap;
      for (int c = 0; c < cols; c++) {
        final baseX = offsetX + c * gap;

        double dxTotal = 0.0;
        double dyTotal = 0.0;
        double highlight = 0.0;

        // Cursor proximity swell & gentle radial push
        if (pointer != null && pointerPresence > 0.001) {
          final dx = baseX - pointer!.dx;
          final dy = baseY - pointer!.dy;
          final dSq = dx * dx + dy * dy;
          if (dSq < proxSq && dSq > 0.001) {
            final dist = math.sqrt(dSq);
            final t = (1.0 - dist / proximity);
            final ease = t * t * pointerPresence;
            highlight = math.max(highlight, ease);
            final push = ease * 9.5;
            dxTotal += (dx / dist) * push;
            dyTotal += (dy / dist) * push;
          }
        }

        // Expanding click shockwaves
        for (final wave in shockwaves) {
          final dx = baseX - wave.origin.dx;
          final dy = baseY - wave.origin.dy;
          final dist = math.sqrt(dx * dx + dy * dy);
          final waveRadius = wave.age * shockRadius * 1.45;
          final bandWidth = 54.0;
          final delta = (dist - waveRadius).abs();
          if (delta < bandWidth && dist > 0.5) {
            final envelope = (1.0 - wave.age / 1.15).clamp(0.0, 1.0);
            final ring = math.cos((delta / bandWidth) * math.pi * 0.5);
            final strength = ring * ring * envelope;
            dxTotal += (dx / dist) * strength * shockStrength;
            dyTotal += (dy / dist) * strength * shockStrength;
            highlight = math.max(highlight, strength);
          }
        }

        final radius = dotSize * (1.0 + highlight * 1.15);
        paint.color = highlight > 0.01
            ? Color.lerp(baseColor, activeColor, highlight.clamp(0.0, 1.0))!
            : baseColor;

        canvas.drawCircle(
          Offset(baseX + dxTotal, baseY + dyTotal),
          radius,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter oldDelegate) => true;
}
