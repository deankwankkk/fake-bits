import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../internal/shader_loader.dart';

/// A collectible-grade 3D holographic foil card inspired by React Bits Holo Card.
///
/// Features real-time pointer-tracked 3D perspective tilt with spring damping,
/// a GPU-accelerated GLSL prismatic holographic diffraction & sparkle shader,
/// dynamic specular glare, and zero-idle ticker overhead when resting.
class HoloCard extends StatefulWidget {
  const HoloCard({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.maxTiltDegrees = 16.0,
    this.hoverScale = 1.03,
    this.holoIntensity = 1.1,
    this.glareOpacity = 0.65,
    this.sparkleIntensity = 0.9,
    this.borderColor = const Color(0x38FFFFFF),
    this.shadowColor = const Color(0x885227FF),
    this.enableElevationShadow = true,
    this.onTap,
  });

  final Widget child;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;

  /// Maximum pitch/yaw tilt angle in degrees.
  final double maxTiltDegrees;

  /// Scale factor applied smoothly while hovered.
  final double hoverScale;

  /// Intensity of the rainbow holographic foil sweep (`0.0` to `2.0`).
  final double holoIntensity;

  /// Intensity of the cursor-following specular glare (`0.0` to `1.0`).
  final double glareOpacity;

  /// Intensity of the micro-sparkle holo glitter (`0.0` to `1.5`).
  final double sparkleIntensity;

  final Color borderColor;
  final Color shadowColor;
  final bool enableElevationShadow;
  final VoidCallback? onTap;

  @override
  State<HoloCard> createState() => _HoloCardState();
}

class _HoloCardState extends State<HoloCard> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  ui.FragmentProgram? _program;

  // Target values
  Offset _targetPointer = const Offset(0.5, 0.5);
  bool _isHovered = false;

  // Smoothed physical state
  Offset _pointer = const Offset(0.5, 0.5);
  Offset _pointerVel = Offset.zero;
  double _hover = 0.0;
  double _elapsed = 0.0;
  Duration? _lastTick;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    BitsShaderLoader.load(BitsShaderLoader.holoFoil).then((program) {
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

  void _ensureTicking() {
    if (!_ticker.isActive) {
      _lastTick = null;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == null
        ? 1 / 60.0
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;
    _elapsed += dt;

    // Damped spring for silky-smooth tilt & overshoot return
    const double stiffness = 175.0;
    const double damping = 18.0;

    final diff = _targetPointer - _pointer;
    final acc = diff * stiffness - _pointerVel * damping;
    _pointerVel += acc * dt;
    _pointer += _pointerVel * dt;

    final targetHover = _isHovered ? 1.0 : 0.0;
    final hoverAlpha = 1.0 - math.exp(-dt * (_isHovered ? 11.0 : 7.5));
    _hover += (targetHover - _hover) * hoverAlpha;

    final settled = !_isHovered &&
        (diff.distance < 0.0008) &&
        (_pointerVel.distance < 0.001) &&
        (_hover < 0.002);

    if (settled) {
      _pointer = const Offset(0.5, 0.5);
      _pointerVel = Offset.zero;
      _hover = 0.0;
      _ticker.stop();
    }

    if (mounted) {
      setState(() {});
    }
  }

  void _updatePointer(Offset localPosition, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    _targetPointer = Offset(
      (localPosition.dx / size.width).clamp(0.0, 1.0),
      (localPosition.dy / size.height).clamp(0.0, 1.0),
    );
    _ensureTicking();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final maxRad = widget.maxTiltDegrees * math.pi / 180.0;

    final rotY = reduceMotion ? 0.0 : (_pointer.dx - 0.5) * 2.0 * maxRad * _hover;
    final rotX = reduceMotion ? 0.0 : (0.5 - _pointer.dy) * 2.0 * maxRad * _hover;
    final scale = reduceMotion ? 1.0 : 1.0 + (widget.hoverScale - 1.0) * _hover;

    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0013)
      ..rotateX(rotX)
      ..rotateY(rotY);

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return MouseRegion(
            cursor: widget.onTap != null
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onEnter: (event) {
              _isHovered = true;
              _updatePointer(event.localPosition, constraints.biggest);
            },
            onHover: (event) {
              _isHovered = true;
              _updatePointer(event.localPosition, constraints.biggest);
            },
            onExit: (_) {
              _isHovered = false;
              _targetPointer = const Offset(0.5, 0.5);
              _ensureTicking();
            },
            child: GestureDetector(
              onTap: widget.onTap,
              onPanStart: (details) {
                _isHovered = true;
                _updatePointer(details.localPosition, constraints.biggest);
              },
              onPanUpdate: (details) {
                _updatePointer(details.localPosition, constraints.biggest);
              },
              onPanEnd: (_) {
                _isHovered = false;
                _targetPointer = const Offset(0.5, 0.5);
                _ensureTicking();
              },
              child: Transform(
                alignment: Alignment.center,
                transform: matrix,
                child: Transform.scale(
                  scale: scale,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: widget.borderRadius,
                      boxShadow: widget.enableElevationShadow
                          ? [
                              BoxShadow(
                                color: widget.shadowColor.withValues(
                                  alpha: (0.14 + 0.34 * _hover).clamp(0.0, 1.0),
                                ),
                                blurRadius: 22 + 28 * _hover,
                                spreadRadius: -6 + 4 * _hover,
                                offset: Offset(
                                  (_pointer.dx - 0.5) * -22 * _hover,
                                  12 + (_pointer.dy - 0.5) * -18 * _hover,
                                ),
                              ),
                            ]
                          : null,
                    ),
                    child: ClipRRect(
                      borderRadius: widget.borderRadius,
                      child: Stack(
                        fit: StackFit.passthrough,
                        children: [
                          widget.child,
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _HoloFoilPainter(
                                  program: _program,
                                  pointer: _pointer,
                                  hover: _hover,
                                  time: _elapsed,
                                  holoIntensity: widget.holoIntensity,
                                  glareOpacity: widget.glareOpacity,
                                  sparkleIntensity: widget.sparkleIntensity,
                                ),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: widget.borderRadius,
                                  border: Border.all(
                                    color: Color.lerp(
                                      widget.borderColor,
                                      Colors.white.withValues(alpha: 0.55),
                                      _hover * 0.65,
                                    )!,
                                    width: 1.1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HoloFoilPainter extends CustomPainter {
  const _HoloFoilPainter({
    required this.program,
    required this.pointer,
    required this.hover,
    required this.time,
    required this.holoIntensity,
    required this.glareOpacity,
    required this.sparkleIntensity,
  });

  final ui.FragmentProgram? program;
  final Offset pointer;
  final double hover;
  final double time;
  final double holoIntensity;
  final double glareOpacity;
  final double sparkleIntensity;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;

    if (program != null) {
      final shader = program!.fragmentShader();
      shader
        ..setFloat(0, size.width)
        ..setFloat(1, size.height)
        ..setFloat(2, pointer.dx)
        ..setFloat(3, pointer.dy)
        ..setFloat(4, hover)
        ..setFloat(5, time)
        ..setFloat(6, holoIntensity)
        ..setFloat(7, glareOpacity)
        ..setFloat(8, sparkleIntensity);

      final paint = Paint()
        ..shader = shader
        ..blendMode = BlendMode.screen;
      canvas.drawRect(rect, paint);
      return;
    }

    // Graceful Canvas fallback for headless tests / non-shader targets
    final shift = (pointer.dx - 0.5) * 1.4;
    final rainbow = LinearGradient(
      begin: Alignment(-1.0 + shift, -1.0),
      end: Alignment(1.0 + shift, 1.0),
      colors: [
        const Color(0xFF00F0FF).withValues(alpha: 0.16 * holoIntensity * (0.2 + 0.8 * hover)),
        const Color(0xFFFF4FD8).withValues(alpha: 0.22 * holoIntensity * (0.2 + 0.8 * hover)),
        const Color(0xFFFFE45E).withValues(alpha: 0.16 * holoIntensity * (0.2 + 0.8 * hover)),
        const Color(0xFF7B61FF).withValues(alpha: 0.20 * holoIntensity * (0.2 + 0.8 * hover)),
      ],
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = rainbow.createShader(rect)
        ..blendMode = BlendMode.screen,
    );

    if (hover > 0.01) {
      final glare = RadialGradient(
        center: Alignment(pointer.dx * 2 - 1, pointer.dy * 2 - 1),
        radius: 0.85,
        colors: [
          Colors.white.withValues(alpha: 0.38 * glareOpacity * hover),
          Colors.transparent,
        ],
      );
      canvas.drawRect(rect, Paint()..shader = glare.createShader(rect));
    }
  }

  @override
  bool shouldRepaint(_HoloFoilPainter oldDelegate) {
    return oldDelegate.program != program ||
        oldDelegate.pointer != pointer ||
        oldDelegate.hover != hover ||
        oldDelegate.time != time ||
        oldDelegate.holoIntensity != holoIntensity ||
        oldDelegate.glareOpacity != glareOpacity ||
        oldDelegate.sparkleIntensity != sparkleIntensity;
  }
}
