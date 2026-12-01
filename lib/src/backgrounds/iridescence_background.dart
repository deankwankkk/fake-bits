import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../internal/shader_loader.dart';
import '../theme/bits_theme.dart';

/// GPU-accelerated pearlescent oil-slick iridescent background powered by a
/// GLSL wave-interference fragment shader, reacting smoothly to pointer motion.
class IridescenceBackground extends StatefulWidget {
  const IridescenceBackground({
    super.key,
    this.child,
    this.color = const Color(0xFFFFFFFF),
    this.speed = 1.0,
    this.amplitude = 0.18,
    this.mouseReact = true,
    this.backgroundColor,
  });

  final Widget? child;
  final Color color;
  final double speed;
  final double amplitude;
  final bool mouseReact;
  final Color? backgroundColor;

  @override
  State<IridescenceBackground> createState() => _IridescenceBackgroundState();
}

class _IridescenceBackgroundState extends State<IridescenceBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  ui.FragmentProgram? _program;
  double _time = 0.0;
  Duration? _lastTick;
  Offset _mouseTarget = const Offset(0.5, 0.5);
  Offset _mouseCurrent = const Offset(0.5, 0.5);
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

      final lerpFactor = (dt * 7.5).clamp(0.0, 1.0);
      _mouseCurrent = Offset(
        ui.lerpDouble(_mouseCurrent.dx, _mouseTarget.dx, lerpFactor)!,
        ui.lerpDouble(_mouseCurrent.dy, _mouseTarget.dy, lerpFactor)!,
      );

      if (mounted) setState(() {});
    })
      ..start();

    BitsShaderLoader.load(BitsShaderLoader.iridescence).then((program) {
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

  void _updateMouse(Offset localPosition) {
    if (!widget.mouseReact || _size.isEmpty) return;
    _mouseTarget = Offset(
      (localPosition.dx / _size.width).clamp(0.0, 1.0),
      (localPosition.dy / _size.height).clamp(0.0, 1.0),
    );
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
              if (widget.mouseReact) {
                _mouseTarget = const Offset(0.5, 0.5);
              }
            },
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerMove: (e) => _updateMouse(e.localPosition),
              onPointerDown: (e) => _updateMouse(e.localPosition),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _IridescencePainter(
                        program: _program,
                        time: reduceMotion ? 1.2 : _time,
                        mouse: _mouseCurrent,
                        amplitude: widget.amplitude,
                        color: widget.color,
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

class _IridescencePainter extends CustomPainter {
  const _IridescencePainter({
    required this.program,
    required this.time,
    required this.mouse,
    required this.amplitude,
    required this.color,
  });

  final ui.FragmentProgram? program;
  final double time;
  final Offset mouse;
  final double amplitude;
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
        ..setFloat(3, mouse.dx)
        ..setFloat(4, mouse.dy)
        ..setFloat(5, amplitude)
        ..setFloat(6, color.r)
        ..setFloat(7, color.g)
        ..setFloat(8, color.b);
      canvas.drawRect(rect, Paint()..shader = shader);
      return;
    }

    // Fallback pearlescent gradient when fragment shaders are unavailable
    final fallback = LinearGradient(
      begin: Alignment(-1.0 + mouse.dx, -1.0 + mouse.dy),
      end: Alignment(1.0 - mouse.dx * 0.5, 1.0 - mouse.dy * 0.5),
      colors: [
        const Color(0xFF7DD3FC).withValues(alpha: 0.65),
        const Color(0xFFC084FC).withValues(alpha: 0.65),
        const Color(0xFFF472B6).withValues(alpha: 0.65),
        color.withValues(alpha: 0.55),
      ],
    );
    canvas.drawRect(rect, Paint()..shader = fallback.createShader(rect));
  }

  @override
  bool shouldRepaint(_IridescencePainter oldDelegate) {
    return oldDelegate.program != program ||
        oldDelegate.time != time ||
        oldDelegate.mouse != mouse ||
        oldDelegate.amplitude != amplitude ||
        oldDelegate.color != color;
  }
}
