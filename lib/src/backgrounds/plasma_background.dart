import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../internal/shader_loader.dart';

/// GPU-accelerated swirling volumetric energy plasma cloud background
/// powered by a GLSL raymarched gyroid-filament fragment shader.
class PlasmaBackground extends StatefulWidget {
  const PlasmaBackground({
    super.key,
    this.child,
    this.color = const Color(0xFF8B5CF6),
    this.speed = 1.0,
    this.scale = 1.0,
    this.opacity = 0.95,
    this.backgroundColor = const Color(0xFF060010),
  });

  final Widget? child;
  final Color color;
  final double speed;
  final double scale;
  final double opacity;
  final Color backgroundColor;

  @override
  State<PlasmaBackground> createState() => _PlasmaBackgroundState();
}

class _PlasmaBackgroundState extends State<PlasmaBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  ui.FragmentProgram? _program;
  double _time = 0.0;
  Duration? _lastTick;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final dt = _lastTick == null
          ? 1 / 60.0
          : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.0, 0.05);
      _lastTick = elapsed;
      _time += dt * widget.speed;
      if (mounted) setState(() {});
    })
      ..start();

    BitsShaderLoader.load(BitsShaderLoader.plasma).then((program) {
      if (mounted && program != null) {
        setState(() => _program = program);
      }
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return ColoredBox(
      color: widget.backgroundColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _PlasmaPainter(
                program: _program,
                time: reduceMotion ? 2.0 : _time,
                scale: widget.scale,
                opacity: widget.opacity,
                color: widget.color,
              ),
            ),
          ),
          if (widget.child != null) widget.child!,
        ],
      ),
    );
  }
}

class _PlasmaPainter extends CustomPainter {
  const _PlasmaPainter({
    required this.program,
    required this.time,
    required this.scale,
    required this.opacity,
    required this.color,
  });

  final ui.FragmentProgram? program;
  final double time;
  final double scale;
  final double opacity;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;

    if (program != null) {
      final shader = program!.fragmentShader();
      shader
        ..setFloat(0, size.width)
        ..setFloat(1, size.height)
        ..setFloat(2, time)
        ..setFloat(3, scale)
        ..setFloat(4, opacity)
        ..setFloat(5, color.r)
        ..setFloat(6, color.g)
        ..setFloat(7, color.b);
      canvas.drawRect(rect, Paint()..shader = shader);
      return;
    }

    // Fallback luminous radial plasma cloud
    final fallback = RadialGradient(
      center: Alignment.center,
      radius: 0.95,
      colors: [
        color.withValues(alpha: (0.72 * opacity).clamp(0.0, 1.0)),
        color.withValues(alpha: (0.28 * opacity).clamp(0.0, 1.0)),
        Colors.transparent,
      ],
    );
    canvas.drawRect(rect, Paint()..shader = fallback.createShader(rect));
  }

  @override
  bool shouldRepaint(_PlasmaPainter oldDelegate) {
    return oldDelegate.program != program ||
        oldDelegate.time != time ||
        oldDelegate.scale != scale ||
        oldDelegate.opacity != opacity ||
        oldDelegate.color != color;
  }
}
