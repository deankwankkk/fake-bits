import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../internal/shader_loader.dart';

/// GPU-accelerated luminous floating plasma energy orb background that
/// organically ripples, rotates, and intensifies on hover.
class OrbBackground extends StatefulWidget {
  const OrbBackground({
    super.key,
    this.child,
    this.hueShift = 0.0,
    this.hoverIntensity = 0.65,
    this.speed = 1.0,
    this.forceHoverState = false,
    this.backgroundColor = const Color(0xFF060010),
  });

  final Widget? child;

  /// Hue rotation in degrees (0..360).
  final double hueShift;

  /// Distortion and corona boost intensity when hovered (0..1.5).
  final double hoverIntensity;

  final double speed;
  final bool forceHoverState;
  final Color backgroundColor;

  @override
  State<OrbBackground> createState() => _OrbBackgroundState();
}

class _OrbBackgroundState extends State<OrbBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  ui.FragmentProgram? _program;
  double _time = 0.0;
  Duration? _lastTick;
  Offset _mouseTarget = const Offset(0.5, 0.5);
  Offset _mouseCurrent = const Offset(0.5, 0.5);
  double _hoverCurrent = 0.0;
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

      final targetHover =
          (widget.forceHoverState || _isHovered) ? widget.hoverIntensity : 0.0;
      final lerpFactor = (dt * 6.5).clamp(0.0, 1.0);
      _hoverCurrent = ui.lerpDouble(_hoverCurrent, targetHover, lerpFactor)!;
      _mouseCurrent = Offset(
        ui.lerpDouble(_mouseCurrent.dx, _mouseTarget.dx, lerpFactor)!,
        ui.lerpDouble(_mouseCurrent.dy, _mouseTarget.dy, lerpFactor)!,
      );

      // Slight orbital acceleration while hovered
      _time += dt * widget.speed * (1.0 + _hoverCurrent * 0.45);
      if (mounted) setState(() {});
    })
      ..start();

    BitsShaderLoader.load(BitsShaderLoader.orb).then((program) {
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

  void _updateHover(Offset localPosition) {
    if (_size.isEmpty) return;
    final nx = (localPosition.dx / _size.width).clamp(0.0, 1.0);
    final ny = (localPosition.dy / _size.height).clamp(0.0, 1.0);
    _mouseTarget = Offset(nx, ny);

    final minDim = math.min(_size.width, _size.height);
    final cx = (localPosition.dx - _size.width * 0.5) / (minDim * 0.5);
    final cy = (localPosition.dy - _size.height * 0.5) / (minDim * 0.5);
    _isHovered = math.sqrt(cx * cx + cy * cy) < 1.05;
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return ColoredBox(
      color: widget.backgroundColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _size = constraints.biggest;
          return MouseRegion(
            onHover: (e) => _updateHover(e.localPosition),
            onExit: (_) {
              _isHovered = false;
              _mouseTarget = const Offset(0.5, 0.5);
            },
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (e) => _updateHover(e.localPosition),
              onPointerMove: (e) => _updateHover(e.localPosition),
              onPointerUp: (_) => _isHovered = false,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _OrbPainter(
                        program: _program,
                        time: reduceMotion ? 1.5 : _time,
                        mouse: _mouseCurrent,
                        hueShiftRadians: widget.hueShift * math.pi / 180.0,
                        hoverIntensity: _hoverCurrent,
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

class _OrbPainter extends CustomPainter {
  const _OrbPainter({
    required this.program,
    required this.time,
    required this.mouse,
    required this.hueShiftRadians,
    required this.hoverIntensity,
  });

  final ui.FragmentProgram? program;
  final double time;
  final Offset mouse;
  final double hueShiftRadians;
  final double hoverIntensity;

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
        ..setFloat(3, mouse.dx)
        ..setFloat(4, mouse.dy)
        ..setFloat(5, hueShiftRadians)
        ..setFloat(6, hoverIntensity);
      canvas.drawRect(rect, Paint()..shader = shader);
      return;
    }

    // Fallback luminous energy ring
    final center = rect.center;
    final radius = math.min(size.width, size.height) * 0.34;
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.14
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18)
      ..shader = const SweepGradient(
        colors: [
          Color(0xFF9C43FE),
          Color(0xFF4CC2E9),
          Color(0xFF101499),
          Color(0xFF9C43FE),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, ringPaint);
  }

  @override
  bool shouldRepaint(_OrbPainter oldDelegate) {
    return oldDelegate.program != program ||
        oldDelegate.time != time ||
        oldDelegate.mouse != mouse ||
        oldDelegate.hueShiftRadians != hueShiftRadians ||
        oldDelegate.hoverIntensity != hoverIntensity;
  }
}
