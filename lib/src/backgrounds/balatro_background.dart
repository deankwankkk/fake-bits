import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../internal/shader_loader.dart';

/// GPU-accelerated hypnotic Balatro-style swirling psychedelic paint vortex
/// background powered by a GLSL domain-folded polar spin fragment shader.
class BalatroBackground extends StatefulWidget {
  const BalatroBackground({
    super.key,
    this.child,
    this.color1 = const Color(0xFFDE443B),
    this.color2 = const Color(0xFF006BB4),
    this.color3 = const Color(0xFF162325),
    this.spinSpeed = 1.0,
    this.contrast = 3.5,
    this.speed = 1.0,
    this.backgroundColor = const Color(0xFF0E1418),
  });

  final Widget? child;
  final Color color1;
  final Color color2;
  final Color color3;
  final double spinSpeed;
  final double contrast;
  final double speed;
  final Color backgroundColor;

  @override
  State<BalatroBackground> createState() => _BalatroBackgroundState();
}

class _BalatroBackgroundState extends State<BalatroBackground>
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

    BitsShaderLoader.load(BitsShaderLoader.balatro).then((program) {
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
              painter: _BalatroPainter(
                program: _program,
                time: reduceMotion ? 4.0 : _time,
                spinSpeed: widget.spinSpeed,
                contrast: widget.contrast,
                color1: widget.color1,
                color2: widget.color2,
                color3: widget.color3,
              ),
            ),
          ),
          if (widget.child != null) widget.child!,
        ],
      ),
    );
  }
}

class _BalatroPainter extends CustomPainter {
  const _BalatroPainter({
    required this.program,
    required this.time,
    required this.spinSpeed,
    required this.contrast,
    required this.color1,
    required this.color2,
    required this.color3,
  });

  final ui.FragmentProgram? program;
  final double time;
  final double spinSpeed;
  final double contrast;
  final Color color1;
  final Color color2;
  final Color color3;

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
        ..setFloat(3, spinSpeed)
        ..setFloat(4, contrast)
        ..setFloat(5, color1.r)
        ..setFloat(6, color1.g)
        ..setFloat(7, color1.b)
        ..setFloat(8, color2.r)
        ..setFloat(9, color2.g)
        ..setFloat(10, color2.b)
        ..setFloat(11, color3.r)
        ..setFloat(12, color3.g)
        ..setFloat(13, color3.b);
      canvas.drawRect(rect, Paint()..shader = shader);
      return;
    }

    // Fallback swirl sweep gradient
    final fallback = SweepGradient(
      center: Alignment.center,
      colors: [color1, color2, color3, color1],
    );
    canvas.drawRect(rect, Paint()..shader = fallback.createShader(rect));
  }

  @override
  bool shouldRepaint(_BalatroPainter oldDelegate) {
    return oldDelegate.program != program ||
        oldDelegate.time != time ||
        oldDelegate.spinSpeed != spinSpeed ||
        oldDelegate.contrast != contrast ||
        oldDelegate.color1 != color1 ||
        oldDelegate.color2 != color2 ||
        oldDelegate.color3 != color3;
  }
}
