import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../internal/shader_loader.dart';

/// GPU-accelerated moody atmospheric dark violet veil background with flowing
/// neural-wave ribbons, subtle film grain, and CRT scanlines.
class DarkVeilBackground extends StatefulWidget {
  const DarkVeilBackground({
    super.key,
    this.child,
    this.hueShift = 0.0,
    this.noiseIntensity = 0.22,
    this.scanlineIntensity = 0.25,
    this.speed = 1.0,
    this.backgroundColor = const Color(0xFF060010),
  });

  final Widget? child;

  /// Hue rotation in degrees (0..360).
  final double hueShift;

  /// Animated subtle film grain amount (0..1).
  final double noiseIntensity;

  /// Horizontal CRT scanline modulation intensity (0..1).
  final double scanlineIntensity;

  final double speed;
  final Color backgroundColor;

  @override
  State<DarkVeilBackground> createState() => _DarkVeilBackgroundState();
}

class _DarkVeilBackgroundState extends State<DarkVeilBackground>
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

    BitsShaderLoader.load(BitsShaderLoader.darkVeil).then((program) {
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
              painter: _DarkVeilPainter(
                program: _program,
                time: reduceMotion ? 1.8 : _time,
                hueShiftRadians: widget.hueShift * math.pi / 180.0,
                noiseIntensity: widget.noiseIntensity,
                scanlineIntensity: widget.scanlineIntensity,
              ),
            ),
          ),
          if (widget.child != null) widget.child!,
        ],
      ),
    );
  }
}

class _DarkVeilPainter extends CustomPainter {
  const _DarkVeilPainter({
    required this.program,
    required this.time,
    required this.hueShiftRadians,
    required this.noiseIntensity,
    required this.scanlineIntensity,
  });

  final ui.FragmentProgram? program;
  final double time;
  final double hueShiftRadians;
  final double noiseIntensity;
  final double scanlineIntensity;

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
        ..setFloat(3, hueShiftRadians)
        ..setFloat(4, noiseIntensity)
        ..setFloat(5, scanlineIntensity);
      canvas.drawRect(rect, Paint()..shader = shader);
      return;
    }

    // Fallback atmospheric dark violet veil
    final fallback = RadialGradient(
      center: const Alignment(0.0, -0.2),
      radius: 1.15,
      colors: [
        const Color(0xFF5224AD).withValues(alpha: 0.45),
        const Color(0xFF1A0D3A).withValues(alpha: 0.6),
        const Color(0xFF060010),
      ],
    );
    canvas.drawRect(rect, Paint()..shader = fallback.createShader(rect));
  }

  @override
  bool shouldRepaint(_DarkVeilPainter oldDelegate) {
    return oldDelegate.program != program ||
        oldDelegate.time != time ||
        oldDelegate.hueShiftRadians != hueShiftRadians ||
        oldDelegate.noiseIntensity != noiseIntensity ||
        oldDelegate.scanlineIntensity != scanlineIntensity;
  }
}
