import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../internal/shader_loader.dart';

/// GPU-accelerated flowing northern lights curtain background powered by a
/// GLSL simplex-noise fragment shader, inspired by React Bits Aurora.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({
    super.key,
    this.child,
    this.colorStops = const [
      Color(0xFF5227FF),
      Color(0xFF7CFF67),
      Color(0xFF5227FF),
    ],
    this.amplitude = 1.1,
    this.blend = 0.55,
    this.speed = 1.0,
    this.backgroundColor = const Color(0xFF060010),
    this.height = 0.55,
    this.direction = Alignment.topCenter,
    this.brightness = 1.0,
    this.mouseInteractive = true,
  });

  final Widget? child;
  final List<Color> colorStops;
  final double amplitude;
  final double blend;
  final double speed;
  final Color backgroundColor;

  /// Vertical ribbon coverage fraction (`0.15`–`1.4`, default `0.55`).
  final double height;

  /// Placement alignment of the aurora curtain (e.g. [Alignment.topCenter] or
  /// [Alignment.bottomCenter]).
  final Alignment direction;

  /// Luminance multiplier for the aurora curtain (`0.0`–`2.5`, default `1.0`).
  final double brightness;

  /// Enables smooth pointer-driven aurora phase drift and curtain breathing.
  final bool mouseInteractive;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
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

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final dt = _lastTick == null
          ? 1 / 60.0
          : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.0, 0.05);
      _lastTick = elapsed;
      _time += dt * widget.speed;

      final lerpFactor = (dt * 6.0).clamp(0.0, 1.0);
      final target = widget.mouseInteractive
          ? _mouseTarget
          : const Offset(0.5, 0.5);
      _mouseCurrent = Offset(
        ui.lerpDouble(_mouseCurrent.dx, target.dx, lerpFactor)!,
        ui.lerpDouble(_mouseCurrent.dy, target.dy, lerpFactor)!,
      );
      final targetPresence = (widget.mouseInteractive && _isHovered) ? 1.0 : 0.0;
      _pointerPresence =
          ui.lerpDouble(_pointerPresence, targetPresence, (dt * 4.5).clamp(0.0, 1.0))!;

      if (mounted) setState(() {});
    })
      ..start();

    BitsShaderLoader.load(BitsShaderLoader.aurora).then((program) {
      if (mounted && program != null) {
        setState(() => _program = program);
      }
    });
  }

  @override
  void didUpdateWidget(covariant AuroraBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.mouseInteractive && oldWidget.mouseInteractive) {
      _mouseTarget = const Offset(0.5, 0.5);
      _isHovered = false;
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

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final isBottom = widget.direction.y > 0.0;
    final effectiveMouse =
        reduceMotion || !widget.mouseInteractive ? const Offset(0.5, 0.5) : _mouseCurrent;

    return ColoredBox(
      color: widget.backgroundColor,
      child: LayoutBuilder(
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
              onPointerDown: (e) => _updateMouse(e.localPosition),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Transform.flip(
                    flipY: isBottom,
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _AuroraPainter(
                          program: _program,
                          time: reduceMotion ? 1.5 : _time,
                          amplitude: widget.amplitude,
                          blend: widget.blend,
                          colors: widget.colorStops,
                          height: widget.height,
                          directionX: widget.direction.x,
                          brightness: widget.brightness,
                          mouse: isBottom
                              ? Offset(effectiveMouse.dx, 1.0 - effectiveMouse.dy)
                              : effectiveMouse,
                          pointerPresence: reduceMotion ? 0.0 : _pointerPresence,
                        ),
                      ),
                    ),
                  ),
                  if (widget.child != null) widget.child!,
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  const _AuroraPainter({
    required this.program,
    required this.time,
    required this.amplitude,
    required this.blend,
    required this.colors,
    required this.height,
    required this.directionX,
    required this.brightness,
    required this.mouse,
    required this.pointerPresence,
  });

  final ui.FragmentProgram? program;
  final double time;
  final double amplitude;
  final double blend;
  final List<Color> colors;
  final double height;
  final double directionX;
  final double brightness;
  final Offset mouse;
  final double pointerPresence;

  (Color, Color, Color) _resolveThreeColors() {
    if (colors.isEmpty) {
      return (
        const Color(0xFF5227FF),
        const Color(0xFF7CFF67),
        const Color(0xFF5227FF),
      );
    }
    if (colors.length == 1) {
      return (colors[0], colors[0], colors[0]);
    }
    if (colors.length == 2) {
      return (colors[0], colors[1], colors[0]);
    }
    return (colors[0], colors[1], colors[2]);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final (c0, c1, c2) = _resolveThreeColors();

    final bright = brightness.clamp(0.0, 2.5);
    if (bright <= 0.001) return;

    final mouseDx = mouse.dx - 0.5;
    final mouseDy = mouse.dy - 0.5;

    final effectiveHeight =
        (height.clamp(0.12, 1.8) * (1.0 + mouseDy * 0.18)).clamp(0.12, 2.0);
    final effectiveAmplitude =
        (amplitude * (1.0 + (0.5 - mouse.dy) * 0.22)).clamp(0.1, 4.0);
    final effectiveTime = time + mouseDx * 2.4 + directionX * 1.4;

    if (program != null) {
      final shader = program!.fragmentShader();
      final scaledShaderHeight =
          (size.height * (effectiveHeight / 0.55)).clamp(1.0, size.height * 4.0);

      shader
        ..setFloat(0, size.width)
        ..setFloat(1, scaledShaderHeight)
        ..setFloat(2, effectiveTime)
        ..setFloat(3, effectiveAmplitude)
        ..setFloat(4, blend.clamp(0.05, 1.5))
        ..setFloat(5, c0.r * bright)
        ..setFloat(6, c0.g * bright)
        ..setFloat(7, c0.b * bright)
        ..setFloat(8, c1.r * bright)
        ..setFloat(9, c1.g * bright)
        ..setFloat(10, c1.b * bright)
        ..setFloat(11, c2.r * bright)
        ..setFloat(12, c2.g * bright)
        ..setFloat(13, c2.b * bright);

      final paint = Paint()..shader = shader;
      if (bright < 1.0) {
        canvas.saveLayer(
          rect,
          Paint()..color = Color.fromRGBO(255, 255, 255, bright.clamp(0.0, 1.0)),
        );
        canvas.drawRect(rect, paint);
        canvas.restore();
      } else {
        canvas.drawRect(rect, paint);
      }

      // Subtle interactive cursor drift glow following the pointer in the curtain.
      if (pointerPresence > 0.01) {
        final glowCenter = Offset(
          mouse.dx * size.width,
          (mouse.dy * size.height).clamp(0.0, size.height * effectiveHeight),
        );
        final glowColor =
            Color.lerp(c0, c1, mouse.dx.clamp(0.0, 1.0)) ?? c1;
        final glowRadius = (size.shortestSide * 0.48).clamp(80.0, 380.0);
        final glowRect = Rect.fromCircle(center: glowCenter, radius: glowRadius);
        canvas.drawRect(
          rect,
          Paint()
            ..blendMode = BlendMode.screen
            ..shader = RadialGradient(
              colors: [
                glowColor.withValues(
                  alpha: (0.18 * pointerPresence * bright.clamp(0.3, 1.4))
                      .clamp(0.0, 0.45),
                ),
                glowColor.withValues(alpha: 0.0),
              ],
            ).createShader(glowRect),
        );
      }
      return;
    }

    // Fallback atmospheric gradient when fragment shaders are unavailable.
    final fallbackRect = Rect.fromLTWH(
      0,
      0,
      size.width,
      (size.height * effectiveHeight).clamp(1.0, size.height),
    );
    final fallback = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        c0.withValues(alpha: (0.48 * bright).clamp(0.0, 1.0)),
        c1.withValues(alpha: (0.34 * bright).clamp(0.0, 1.0)),
        Colors.transparent,
      ],
    );
    canvas.drawRect(fallbackRect, Paint()..shader = fallback.createShader(fallbackRect));
  }

  @override
  bool shouldRepaint(_AuroraPainter oldDelegate) {
    return oldDelegate.program != program ||
        oldDelegate.time != time ||
        oldDelegate.amplitude != amplitude ||
        oldDelegate.blend != blend ||
        oldDelegate.colors != colors ||
        oldDelegate.height != height ||
        oldDelegate.directionX != directionX ||
        oldDelegate.brightness != brightness ||
        oldDelegate.mouse != mouse ||
        oldDelegate.pointerPresence != pointerPresence;
  }
}
