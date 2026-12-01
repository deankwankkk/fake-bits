import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../internal/shader_loader.dart';

/// GPU-accelerated liquid metallic silk cloth background powered by a
/// GLSL wave-interference fragment shader, inspired by React Bits Silk.
class SilkBackground extends StatefulWidget {
  const SilkBackground({
    super.key,
    this.child,
    this.color = const Color(0xFF7B7481),
    this.speed = 5.0,
    this.scale = 1.0,
    this.noiseIntensity = 1.5,
    this.rotation = 0.0,
    this.sheenColor,
    this.glow = 0.3,
    this.mouseInteractive = true,
  });

  final Widget? child;
  final Color color;
  final double speed;
  final double scale;
  final double noiseIntensity;
  final double rotation;

  /// Optional specular highlight tint for the silk luster and click ripples.
  /// Defaults to a lightened pearlescent tint of [color].
  final Color? sheenColor;

  /// Intensity of the specular silk sheen and ambient glow (`0.0`–`1.5`).
  final double glow;

  /// Enables subtle pointer-driven silk sheen tilt and click ripple response.
  final bool mouseInteractive;

  @override
  State<SilkBackground> createState() => _SilkBackgroundState();
}

class _SilkRipple {
  _SilkRipple({
    required this.origin,
    required this.age,
    required this.maxAge,
  });

  final Offset origin;
  double age;
  final double maxAge;
}

class _SilkBackgroundState extends State<SilkBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  ui.FragmentProgram? _program;
  double _time = 0.0;
  Duration? _lastTick;
  Offset _mouseTarget = const Offset(0.5, 0.5);
  Offset _mouseCurrent = const Offset(0.5, 0.5);
  double _pointerPresence = 0.0;
  bool _isHovered = false;
  Size _size = Size.zero;
  final List<_SilkRipple> _ripples = [];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final dt = _lastTick == null
          ? 1 / 60.0
          : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.0, 0.05);
      _lastTick = elapsed;
      _time += dt * widget.speed * 0.28;

      final lerpFactor = (dt * 6.5).clamp(0.0, 1.0);
      final target = widget.mouseInteractive
          ? _mouseTarget
          : const Offset(0.5, 0.5);
      _mouseCurrent = Offset(
        ui.lerpDouble(_mouseCurrent.dx, target.dx, lerpFactor)!,
        ui.lerpDouble(_mouseCurrent.dy, target.dy, lerpFactor)!,
      );
      final targetPresence = (widget.mouseInteractive && _isHovered) ? 1.0 : 0.0;
      _pointerPresence = ui.lerpDouble(
        _pointerPresence,
        targetPresence,
        (dt * 4.5).clamp(0.0, 1.0),
      )!;

      for (int i = _ripples.length - 1; i >= 0; i--) {
        _ripples[i].age += dt;
        if (_ripples[i].age >= _ripples[i].maxAge) {
          _ripples.removeAt(i);
        }
      }

      if (mounted) setState(() {});
    })
      ..start();

    BitsShaderLoader.load(BitsShaderLoader.silk).then((program) {
      if (mounted && program != null) {
        setState(() => _program = program);
      }
    });
  }

  @override
  void didUpdateWidget(covariant SilkBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.mouseInteractive && oldWidget.mouseInteractive) {
      _mouseTarget = const Offset(0.5, 0.5);
      _isHovered = false;
      _ripples.clear();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _updateMouse(Offset localPosition) {
    if (!widget.mouseInteractive || _size.isEmpty) return;
    _isHovered = true;
    _mouseTarget = Offset(
      (localPosition.dx / _size.width).clamp(0.0, 1.0),
      (localPosition.dy / _size.height).clamp(0.0, 1.0),
    );
  }

  void _spawnRipple(Offset localPosition) {
    if (!widget.mouseInteractive || _size.isEmpty) return;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) return;

    _updateMouse(localPosition);
    _ripples.add(
      _SilkRipple(
        origin: Offset(
          (localPosition.dx / _size.width).clamp(0.0, 1.0),
          (localPosition.dy / _size.height).clamp(0.0, 1.0),
        ),
        age: 0.0,
        maxAge: 1.15,
      ),
    );
    if (_ripples.length > 6) {
      _ripples.removeAt(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final resolvedSheen = widget.sheenColor ??
        (Color.lerp(widget.color, Colors.white, 0.72) ?? Colors.white);

    return LayoutBuilder(
      builder: (context, constraints) {
        _size = constraints.biggest;
        return MouseRegion(
          onHover: (e) => _updateMouse(e.localPosition),
          onExit: (_) {
            _isHovered = false;
            _mouseTarget = const Offset(0.5, 0.5);
          },
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerMove: (e) => _updateMouse(e.localPosition),
            onPointerDown: (e) => _spawnRipple(e.localPosition),
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _SilkPainter(
                      program: _program,
                      time: reduceMotion ? 1.0 : _time,
                      scale: widget.scale,
                      noiseIntensity: widget.noiseIntensity,
                      rotation: widget.rotation,
                      color: widget.color,
                      sheenColor: resolvedSheen,
                      glow: widget.glow.clamp(0.0, 1.8),
                      mouse: reduceMotion || !widget.mouseInteractive
                          ? const Offset(0.5, 0.5)
                          : _mouseCurrent,
                      pointerPresence:
                          reduceMotion ? 0.0 : _pointerPresence,
                      ripples: reduceMotion ? const [] : _ripples,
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

class _SilkPainter extends CustomPainter {
  const _SilkPainter({
    required this.program,
    required this.time,
    required this.scale,
    required this.noiseIntensity,
    required this.rotation,
    required this.color,
    required this.sheenColor,
    required this.glow,
    required this.mouse,
    required this.pointerPresence,
    required this.ripples,
  });

  final ui.FragmentProgram? program;
  final double time;
  final double scale;
  final double noiseIntensity;
  final double rotation;
  final Color color;
  final Color sheenColor;
  final double glow;
  final Offset mouse;
  final double pointerPresence;
  final List<_SilkRipple> ripples;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;

    final mouseDx = mouse.dx - 0.5;
    final mouseDy = mouse.dy - 0.5;
    final effectiveRotation = rotation + mouseDx * 0.26;
    final effectiveTime = time + mouseDy * 0.95;

    if (program != null) {
      final shader = program!.fragmentShader();
      shader
        ..setFloat(0, size.width)
        ..setFloat(1, size.height)
        ..setFloat(2, effectiveTime)
        ..setFloat(3, scale)
        ..setFloat(4, noiseIntensity)
        ..setFloat(5, effectiveRotation)
        ..setFloat(6, color.r)
        ..setFloat(7, color.g)
        ..setFloat(8, color.b);
      canvas.drawRect(rect, Paint()..shader = shader);
    } else {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withValues(alpha: 0.7),
              color.withValues(alpha: 0.2),
              color.withValues(alpha: 0.6),
            ],
          ).createShader(rect),
      );
    }

    // Specular silk luster sheen & pointer-tilted reflection.
    if (glow > 0.001) {
      final angle = effectiveRotation + 0.65;
      final dirX = math.cos(angle);
      final dirY = math.sin(angle);
      final drift = math.sin(effectiveTime * 0.6) * 0.12 + mouseDx * 0.35;

      final sheenBandPaint = Paint()
        ..blendMode = BlendMode.screen
        ..shader = LinearGradient(
          begin: Alignment(-dirX + drift, -dirY),
          end: Alignment(dirX + drift, dirY),
          colors: [
            sheenColor.withValues(alpha: 0.0),
            sheenColor.withValues(alpha: (0.22 * glow).clamp(0.0, 0.55)),
            sheenColor.withValues(alpha: (0.34 * glow).clamp(0.0, 0.72)),
            sheenColor.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.42, 0.56, 1.0],
        ).createShader(rect);
      canvas.drawRect(rect, sheenBandPaint);

      // Cursor-following pearlescent highlight pool when hovered.
      if (pointerPresence > 0.01) {
        final center = Offset(mouse.dx * size.width, mouse.dy * size.height);
        final radius = (size.shortestSide * 0.52).clamp(90.0, 360.0);
        final cursorGlowPaint = Paint()
          ..blendMode = BlendMode.screen
          ..shader = RadialGradient(
            colors: [
              sheenColor.withValues(
                alpha: (0.36 * glow * pointerPresence).clamp(0.0, 0.65),
              ),
              sheenColor.withValues(
                alpha: (0.12 * glow * pointerPresence).clamp(0.0, 0.35),
              ),
              sheenColor.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.45, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: radius));
        canvas.drawRect(rect, cursorGlowPaint);
      }
    }

    // Interactive click ripples gliding across the liquid silk surface.
    if (ripples.isNotEmpty) {
      final maxRadius =
          math.sqrt(size.width * size.width + size.height * size.height) * 0.48;
      final rippleGlowBoost = math.max(0.28, glow);
      for (final ripple in ripples) {
        final t = (ripple.age / ripple.maxAge).clamp(0.0, 1.0);
        final eased = Curves.easeOutCubic.transform(t);
        final fade = (1.0 - t) * (1.0 - t * 0.35);
        final radius = 12.0 + eased * maxRadius;
        final center = Offset(
          ripple.origin.dx * size.width,
          ripple.origin.dy * size.height,
        );

        final ringPaint = Paint()
          ..style = PaintingStyle.stroke
          ..blendMode = BlendMode.screen
          ..strokeWidth = (28.0 * (1.0 - t * 0.55)).clamp(4.0, 32.0)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14.0)
          ..color = sheenColor.withValues(
            alpha: (0.42 * fade * rippleGlowBoost).clamp(0.0, 0.72),
          );
        canvas.drawCircle(center, radius, ringPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_SilkPainter oldDelegate) {
    return oldDelegate.program != program ||
        oldDelegate.time != time ||
        oldDelegate.scale != scale ||
        oldDelegate.noiseIntensity != noiseIntensity ||
        oldDelegate.rotation != rotation ||
        oldDelegate.color != color ||
        oldDelegate.sheenColor != sheenColor ||
        oldDelegate.glow != glow ||
        oldDelegate.mouse != mouse ||
        oldDelegate.pointerPresence != pointerPresence ||
        oldDelegate.ripples.isNotEmpty ||
        ripples.isNotEmpty;
  }
}
