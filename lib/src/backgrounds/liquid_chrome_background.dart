import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../internal/shader_loader.dart';
import '../theme/bits_theme.dart';

/// GPU-accelerated rippling molten liquid chrome background powered by a
/// GLSL domain-warped mercury fragment shader with pointer ripple reactivity.
class LiquidChromeBackground extends StatefulWidget {
  const LiquidChromeBackground({
    super.key,
    this.child,
    this.baseColor = const Color(0xFF23283B),
    this.speed = 0.85,
    this.amplitude = 0.36,
    this.interactive = true,
    this.backgroundColor,
  });

  final Widget? child;
  final Color baseColor;
  final double speed;
  final double amplitude;
  final bool interactive;
  final Color? backgroundColor;

  @override
  State<LiquidChromeBackground> createState() => _LiquidChromeBackgroundState();
}

class _LiquidChromeBackgroundState extends State<LiquidChromeBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  ui.FragmentProgram? _program;
  double _time = 0.0;
  Duration? _lastTick;
  Offset _mouseTarget = const Offset(0.5, 0.5);
  Offset _mouseCurrent = const Offset(0.5, 0.5);
  double _impulse = 0.0;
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

      final lerpFactor = (dt * 8.0).clamp(0.0, 1.0);
      _mouseCurrent = Offset(
        ui.lerpDouble(_mouseCurrent.dx, _mouseTarget.dx, lerpFactor)!,
        ui.lerpDouble(_mouseCurrent.dy, _mouseTarget.dy, lerpFactor)!,
      );
      _impulse = (_impulse - dt * 0.85).clamp(0.0, 0.45);

      if (mounted) setState(() {});
    })
      ..start();

    BitsShaderLoader.load(BitsShaderLoader.liquidChrome).then((program) {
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

  void _updateMouse(Offset localPosition, {bool boost = false}) {
    if (!widget.interactive || _size.isEmpty) return;
    _mouseTarget = Offset(
      (localPosition.dx / _size.width).clamp(0.0, 1.0),
      (localPosition.dy / _size.height).clamp(0.0, 1.0),
    );
    if (boost) {
      _impulse = 0.35;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final bg = widget.backgroundColor ?? BitsTheme.of(context).background;

    return ColoredBox(
      color: bg,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _size = constraints.biggest;
          return MouseRegion(
            onHover: (e) => _updateMouse(e.localPosition),
            onExit: (_) {
              if (widget.interactive) {
                _mouseTarget = const Offset(0.5, 0.5);
              }
            },
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (e) => _updateMouse(e.localPosition, boost: true),
              onPointerMove: (e) => _updateMouse(e.localPosition),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _LiquidChromePainter(
                        program: _program,
                        time: reduceMotion ? 1.5 : _time,
                        mouse: _mouseCurrent,
                        amplitude: widget.amplitude + _impulse,
                        baseColor: widget.baseColor,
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

class _LiquidChromePainter extends CustomPainter {
  const _LiquidChromePainter({
    required this.program,
    required this.time,
    required this.mouse,
    required this.amplitude,
    required this.baseColor,
  });

  final ui.FragmentProgram? program;
  final double time;
  final Offset mouse;
  final double amplitude;
  final Color baseColor;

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
        ..setFloat(5, amplitude)
        ..setFloat(6, baseColor.r)
        ..setFloat(7, baseColor.g)
        ..setFloat(8, baseColor.b);
      canvas.drawRect(rect, Paint()..shader = shader);
      return;
    }

    // Fallback metallic sheen gradient
    final fallback = RadialGradient(
      center: Alignment(mouse.dx * 2 - 1, mouse.dy * 2 - 1),
      radius: 1.2,
      colors: [
        const Color(0xFFDCE4F5).withValues(alpha: 0.72),
        baseColor.withValues(alpha: 0.85),
        const Color(0xFF0A0C14),
      ],
    );
    canvas.drawRect(rect, Paint()..shader = fallback.createShader(rect));
  }

  @override
  bool shouldRepaint(_LiquidChromePainter oldDelegate) {
    return oldDelegate.program != program ||
        oldDelegate.time != time ||
        oldDelegate.mouse != mouse ||
        oldDelegate.amplitude != amplitude ||
        oldDelegate.baseColor != baseColor;
  }
}
