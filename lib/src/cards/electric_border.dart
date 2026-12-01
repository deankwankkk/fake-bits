import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Visual mode for [ElectricBorder].
enum ElectricBorderStyle {
  /// Smooth sweeping comet / starlight beam traveling around the border.
  comet,

  /// Crackling electric plasma arc with procedural high-frequency jitter.
  electric,
}

/// An animated glowing energy border inspired by React Bits Electric Border & Star Border.
class ElectricBorder extends StatefulWidget {
  const ElectricBorder({
    super.key,
    required this.child,
    this.color = const Color(0xFF7DF9FF),
    this.secondaryColor = const Color(0xFF8B5CF6),
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
    this.strokeWidth = 1.8,
    this.glowBlur = 12.0,
    this.speed = 1.0,
    this.chaos = 0.55,
    this.style = ElectricBorderStyle.electric,
    this.backgroundColor = const Color(0xFF0C0918),
    this.padding = const EdgeInsets.all(2),
  });

  final Widget child;
  final Color color;
  final Color secondaryColor;
  final BorderRadius borderRadius;
  final double strokeWidth;
  final double glowBlur;

  /// Speed multiplier (`0.2` to `3.0`).
  final double speed;

  /// Arc displacement turbulence when [style] is [ElectricBorderStyle.electric].
  final double chaos;
  final ElectricBorderStyle style;
  final Color backgroundColor;
  final EdgeInsetsGeometry padding;

  @override
  State<ElectricBorder> createState() => _ElectricBorderState();
}

class _ElectricBorderState extends State<ElectricBorder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _durationForSpeed(widget.speed),
    )..repeat();
  }

  Duration _durationForSpeed(double speed) {
    final ms = (3200 / speed.clamp(0.15, 5.0)).round();
    return Duration(milliseconds: ms);
  }

  @override
  void didUpdateWidget(ElectricBorder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.speed != widget.speed) {
      _controller.duration = _durationForSpeed(widget.speed);
      if (_controller.isAnimating) {
        _controller.repeat();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          foregroundPainter: _ElectricBorderPainter(
            progress: reduceMotion ? 0.25 : _controller.value,
            color: widget.color,
            secondaryColor: widget.secondaryColor,
            borderRadius: widget.borderRadius,
            strokeWidth: widget.strokeWidth,
            glowBlur: widget.glowBlur,
            chaos: reduceMotion ? 0.0 : widget.chaos,
            style: widget.style,
          ),
          child: ClipRRect(
            borderRadius: widget.borderRadius,
            child: ColoredBox(
              color: widget.backgroundColor,
              child: Padding(
                padding: widget.padding,
                child: child,
              ),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _ElectricBorderPainter extends CustomPainter {
  const _ElectricBorderPainter({
    required this.progress,
    required this.color,
    required this.secondaryColor,
    required this.borderRadius,
    required this.strokeWidth,
    required this.glowBlur,
    required this.chaos,
    required this.style,
  });

  final double progress;
  final Color color;
  final Color secondaryColor;
  final BorderRadius borderRadius;
  final double strokeWidth;
  final double glowBlur;
  final double chaos;
  final ElectricBorderStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect).deflate(strokeWidth * 0.5);

    // Subtle base hairline
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = color.withValues(alpha: 0.22),
    );

    if (style == ElectricBorderStyle.comet) {
      final angle = progress * math.pi * 2;
      final sweep = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        transform: GradientRotation(angle),
        colors: [
          Colors.transparent,
          secondaryColor.withValues(alpha: 0.45),
          color,
          Colors.white,
          Colors.transparent,
          Colors.transparent,
          secondaryColor.withValues(alpha: 0.35),
          color.withValues(alpha: 0.85),
          Colors.transparent,
        ],
        stops: const [0.0, 0.14, 0.22, 0.25, 0.30, 0.52, 0.65, 0.74, 0.80],
      ).createShader(rect);

      // Outer glow
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth + 3.0
          ..shader = sweep
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowBlur),
      );
      // Crisp beam core
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..shader = sweep,
      );
      return;
    }

    // Electric plasma arc mode: displace sampled points along the perimeter normal
    final basePath = Path()..addRRect(rrect);
    final metrics = basePath.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final totalLength = metric.length;
    const segments = 120;
    final phase = progress * math.pi * 2;

    Path buildJitterPath(double ampScale, double freqBias) {
      final path = Path();
      for (int i = 0; i <= segments; i++) {
        final t = i / segments;
        final dist = t * totalLength;
        final tangent = metric.getTangentForOffset(dist);
        if (tangent == null) continue;
        final normal = Offset(-tangent.vector.dy, tangent.vector.dx);

        // Multi-octave deterministic turbulence along the closed loop
        final a = t * math.pi * 2;
        final n1 = math.sin(a * 9.0 + phase * 4.0 + freqBias);
        final n2 = math.sin(a * 23.0 - phase * 7.0 + freqBias * 1.7) * 0.55;
        final n3 = math.cos(a * 41.0 + phase * 11.0 - freqBias * 0.9) * 0.3;
        final disp = (n1 + n2 + n3) * chaos * 3.4 * ampScale;

        final pt = tangent.position + normal * disp;
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      return path;
    }

    final primaryArc = buildJitterPath(1.0, 0.0);
    final secondaryArc = buildJitterPath(0.65, 2.4);

    final gradient = SweepGradient(
      transform: GradientRotation(phase),
      colors: [color, secondaryColor, Colors.white, color],
    ).createShader(rect);

    // Wide electric aura
    canvas.drawPath(
      primaryArc,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 3.5
        ..color = color.withValues(alpha: 0.45)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowBlur),
    );
    // Secondary arc
    canvas.drawPath(
      secondaryArc,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 0.75
        ..color = secondaryColor.withValues(alpha: 0.75),
    );
    // Hot core arc
    canvas.drawPath(
      primaryArc,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..shader = gradient,
    );
  }

  @override
  bool shouldRepaint(_ElectricBorderPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.chaos != chaos ||
        oldDelegate.style != style ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.glowBlur != glowBlur;
  }
}
