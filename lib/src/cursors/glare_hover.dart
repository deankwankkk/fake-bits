import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Wraps any widget and sweeps a crisp diagonal specular glass glare across it
/// on hover (and optionally on tap), inspired by React Bits Glare Hover.
///
/// Supports configurable angle, tint color, opacity, duration, [playOnce] mode,
/// and border-radius clipping. Respects system reduced-motion settings.
class GlareHover extends StatefulWidget {
  const GlareHover({
    super.key,
    required this.child,
    this.glareColor = Colors.white,
    this.glareOpacity = 0.34,
    this.glareAngle = -30.0,
    this.glareSize = 0.55,
    this.duration = const Duration(milliseconds: 650),
    this.curve = Curves.easeInOutCubic,
    this.playOnce = false,
    this.triggerOnTap = true,
    this.borderRadius,
    this.enableHoverSheen = true,
  })  : assert(glareOpacity >= 0.0 && glareOpacity <= 1.0),
        assert(glareSize > 0.05 && glareSize <= 2.0);

  /// Target widget to illuminate with the diagonal specular glare sweep.
  final Widget child;

  /// Specular reflection tint color.
  final Color glareColor;

  /// Peak opacity of the glare highlight band (`0.0..1.0`).
  final double glareOpacity;

  /// Tilt angle of the glare sweep in degrees (e.g. `-30` for top-left to bottom-right).
  final double glareAngle;

  /// Relative width of the glare band across the widget's diagonal.
  final double glareSize;

  /// Duration of one full glare sweep across the widget.
  final Duration duration;

  /// Easing curve applied to the glare sweep travel.
  final Curve curve;

  /// When `true`, plays the sweep only on the first interaction.
  final bool playOnce;

  /// When `true`, tapping/clicking also triggers the glare sweep (useful on touch).
  final bool triggerOnTap;

  /// Optional clip radius so the glare conforms neatly to rounded cards or buttons.
  final BorderRadius? borderRadius;

  /// When `true`, maintains a subtle glass sheen while the pointer hovers.
  final bool enableHoverSheen;

  @override
  State<GlareHover> createState() => _GlareHoverState();
}

class _GlareHoverState extends State<GlareHover>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _animation;

  bool _hovering = false;
  bool _hasPlayed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _animation = CurvedAnimation(parent: _controller, curve: widget.curve);
  }

  @override
  void didUpdateWidget(GlareHover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.curve != widget.curve) {
      _animation = CurvedAnimation(parent: _controller, curve: widget.curve);
    }
    if (oldWidget.playOnce && !widget.playOnce) {
      _hasPlayed = false;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _triggerSweep() {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) return;
    if (widget.playOnce && _hasPlayed) return;

    _hasPlayed = true;
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    Widget overlay = AnimatedBuilder(
      animation: _animation,
      builder: (context, _) {
        final isSweeping = _controller.isAnimating ||
            (_controller.value > 0.0 && _controller.value < 1.0);
        if (!isSweeping && !(_hovering && widget.enableHoverSheen)) {
          return const SizedBox.shrink();
        }
        return CustomPaint(
          painter: _GlareHoverPainter(
            progress: isSweeping ? _animation.value : -1.0,
            glareColor: widget.glareColor,
            glareOpacity: widget.glareOpacity,
            glareAngle: widget.glareAngle,
            glareSize: widget.glareSize,
            hoverSheen: _hovering && widget.enableHoverSheen,
          ),
        );
      },
    );

    overlay = Positioned.fill(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: widget.borderRadius != null
              ? ClipRRect(
                  borderRadius: widget.borderRadius!,
                  child: overlay,
                )
              : ClipRect(child: overlay),
        ),
      ),
    );

    return MouseRegion(
      onEnter: (_) {
        setState(() => _hovering = true);
        _triggerSweep();
      },
      onExit: (_) {
        setState(() => _hovering = false);
      },
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: widget.triggerOnTap ? (_) => _triggerSweep() : null,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child,
            overlay,
          ],
        ),
      ),
    );
  }
}

class _GlareHoverPainter extends CustomPainter {
  const _GlareHoverPainter({
    required this.progress,
    required this.glareColor,
    required this.glareOpacity,
    required this.glareAngle,
    required this.glareSize,
    required this.hoverSheen,
  });

  final double progress;
  final Color glareColor;
  final double glareOpacity;
  final double glareAngle;
  final double glareSize;
  final bool hoverSheen;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // Subtle ambient top-edge glass sheen while hovering.
    if (hoverSheen) {
      final sheenPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            glareColor.withValues(alpha: (glareOpacity * 0.16).clamp(0.0, 1.0)),
            glareColor.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.65],
        ).createShader(Offset.zero & size);
      canvas.drawRect(Offset.zero & size, sheenPaint);
    }

    if (progress < 0.0 || progress > 1.0) return;

    final diag = math.sqrt(size.width * size.width + size.height * size.height);
    final bandWidth = diag * glareSize;
    final travel = diag + bandWidth * 1.4;
    final offsetX = -travel * 0.5 + travel * progress;

    // Fade gently at entry & exit so there is never an abrupt pop.
    final envelope = math.sin(progress * math.pi).clamp(0.0, 1.0);
    final peakAlpha =
        (glareOpacity * (0.45 + 0.55 * envelope)).clamp(0.0, 1.0);

    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.5);
    canvas.rotate(glareAngle * math.pi / 180.0);

    final rect = Rect.fromCenter(
      center: Offset(offsetX, 0),
      width: bandWidth,
      height: diag * 1.8,
    );

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          glareColor.withValues(alpha: 0.0),
          glareColor.withValues(alpha: (peakAlpha * 0.25).clamp(0.0, 1.0)),
          glareColor.withValues(alpha: peakAlpha),
          glareColor.withValues(alpha: (peakAlpha * 0.35).clamp(0.0, 1.0)),
          glareColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.32, 0.5, 0.68, 1.0],
      ).createShader(rect);

    canvas.drawRect(rect, paint);

    // Crisp narrow specular core stripe inside the broader glare band.
    final coreRect = Rect.fromCenter(
      center: Offset(offsetX + bandWidth * 0.04, 0),
      width: bandWidth * 0.16,
      height: diag * 1.8,
    );
    final corePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          glareColor.withValues(alpha: 0.0),
          glareColor.withValues(alpha: (peakAlpha * 0.72).clamp(0.0, 1.0)),
          glareColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(coreRect);
    canvas.drawRect(coreRect, corePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlareHoverPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.glareColor != glareColor ||
      oldDelegate.glareOpacity != glareOpacity ||
      oldDelegate.glareAngle != glareAngle ||
      oldDelegate.glareSize != glareSize ||
      oldDelegate.hoverSheen != hoverSheen;
}
