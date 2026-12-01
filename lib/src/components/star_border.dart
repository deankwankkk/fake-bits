import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Pill or rounded action container with dual opposing glowing starlight trails
/// orbiting smoothly along the top and bottom edges.
class BitsStarBorder extends StatefulWidget {
  const BitsStarBorder({
    super.key,
    required this.child,
    this.color,
    this.speed = const Duration(milliseconds: 5200),
    this.thickness = 1.6,
    this.borderRadius,
    this.backgroundColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
    this.onTap,
  });

  /// Content displayed inside the starlight-bordered container.
  final Widget child;

  /// Starlight glow color. Defaults to theme primary / bright cyan-white blend.
  final Color? color;

  /// Duration of one full top/bottom starlight orbit cycle.
  final Duration speed;

  /// Stroke thickness of the glowing border channel.
  final double thickness;

  /// Corner radius (defaults to a pill shape `BorderRadius.circular(999)`).
  final BorderRadius? borderRadius;

  /// Inner container fill color. Defaults to theme surface.
  final Color? backgroundColor;

  /// Inner content padding.
  final EdgeInsetsGeometry padding;

  /// Optional tap callback.
  final VoidCallback? onTap;

  @override
  State<BitsStarBorder> createState() => _BitsStarBorderState();
}

class _BitsStarBorderState extends State<BitsStarBorder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.speed,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reducedMotion) {
      _controller.stop();
      _controller.value = 0.25;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(BitsStarBorder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.speed != widget.speed) {
      _controller.duration = widget.speed;
      final reducedMotion =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (!reducedMotion) {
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
    final theme = BitsTheme.of(context);
    final starColor = widget.color ?? theme.accent;
    final radius = widget.borderRadius ?? BorderRadius.circular(999);
    final innerBg = widget.backgroundColor ?? theme.surface;

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() {
        _isHovered = false;
        _isPressed = false;
      }),
      child: GestureDetector(
        onTapDown: widget.onTap != null
            ? (_) => setState(() => _isPressed = true)
            : null,
        onTapUp: widget.onTap != null
            ? (_) => setState(() => _isPressed = false)
            : null,
        onTapCancel: widget.onTap != null
            ? () => setState(() => _isPressed = false)
            : null,
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _isPressed ? 0.97 : (_isHovered ? 1.02 : 1.0),
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                painter: _StarBorderPainter(
                  progress: _controller.value,
                  color: starColor,
                  baseBorderColor: theme.border,
                  thickness: widget.thickness,
                  borderRadius: radius,
                  hoverBoost: _isHovered ? 1.35 : 1.0,
                ),
                child: child,
              );
            },
            child: Padding(
              padding: EdgeInsets.all(widget.thickness),
              child: ClipRRect(
                borderRadius: radius,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: widget.padding,
                  decoration: BoxDecoration(
                    color: _isHovered ? theme.surfaceElevated : innerBg,
                    borderRadius: radius,
                  ),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StarBorderPainter extends CustomPainter {
  _StarBorderPainter({
    required this.progress,
    required this.color,
    required this.baseBorderColor,
    required this.thickness,
    required this.borderRadius,
    required this.hoverBoost,
  });

  final double progress;
  final Color color;
  final Color baseBorderColor;
  final double thickness;
  final BorderRadius borderRadius;
  final double hoverBoost;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final outerRect = Offset.zero & size;
    final outerRRect = borderRadius.toRRect(outerRect);
    final innerRRect = borderRadius.toRRect(outerRect.deflate(thickness));

    // Base hairline border track.
    canvas.drawRRect(
      borderRadius.toRRect(outerRect.deflate(thickness * 0.5)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..color = baseBorderColor,
    );

    // Clip strictly to the outer border ring so starlight trails gleam along
    // the top and bottom edges cleanly.
    final ringPath = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(outerRRect)
      ..addRRect(innerRRect);

    // Smooth ping-pong + wrap trajectory along top & bottom edges.
    final phase = math.sin(progress * math.pi * 2) * 0.5 + 0.5;
    final topX = size.width * (0.08 + phase * 0.84);
    final bottomX = size.width * (0.92 - phase * 0.84);
    final trailRx = math.max(38.0, size.width * 0.34);
    final trailRy = math.max(14.0, size.height * 0.42);

    // Soft outer halo along the active starlight points.
    final haloPaint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness * 1.4;

    void drawStarlight(Offset center) {
      final oval = Rect.fromCenter(
        center: center,
        width: trailRx * 2,
        height: trailRy * 2,
      );
      final shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: (0.95 * hoverBoost).clamp(0.0, 1.0)),
          color.withValues(alpha: (0.85 * hoverBoost).clamp(0.0, 1.0)),
          color.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.32, 1.0],
      ).createShader(oval);

      // Ring fill
      canvas.save();
      canvas.clipPath(ringPath);
      canvas.drawOval(oval, Paint()..shader = shader);
      canvas.restore();

      // Subtle exterior bloom
      haloPaint.shader = RadialGradient(
        colors: [
          color.withValues(alpha: (0.45 * hoverBoost).clamp(0.0, 0.85)),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(oval);
      canvas.drawRRect(
        borderRadius.toRRect(outerRect.deflate(thickness * 0.5)),
        haloPaint,
      );
    }

    drawStarlight(Offset(topX, 0));
    drawStarlight(Offset(bottomX, size.height));
  }

  @override
  bool shouldRepaint(_StarBorderPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.hoverBoost != hoverBoost;
}
