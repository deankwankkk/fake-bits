import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// A sleek dark-mode surface card with a smooth cursor-following radial
/// spotlight glow and reactive border illumination, inspired by React Bits Spotlight Card.
class SpotlightCard extends StatefulWidget {
  const SpotlightCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.backgroundColor = const Color(0xFF0E0B1A),
    this.borderColor = const Color(0x22FFFFFF),
    this.spotlightColor = const Color(0xFF7C4DFF),
    this.spotlightRadius = 260.0,
    this.spotlightOpacity = 0.28,
    this.borderGlowOpacity = 0.72,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final Color backgroundColor;
  final Color borderColor;
  final Color spotlightColor;
  final double spotlightRadius;
  final double spotlightOpacity;
  final double borderGlowOpacity;
  final VoidCallback? onTap;

  @override
  State<SpotlightCard> createState() => _SpotlightCardState();
}

class _SpotlightCardState extends State<SpotlightCard>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Offset _targetPos = Offset.zero;
  Offset _pos = Offset.zero;
  bool _hasPos = false;
  bool _hovered = false;
  double _opacity = 0.0;
  Duration? _lastTick;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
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

    final follow = 1.0 - math.exp(-dt * 18.0);
    _pos = Offset.lerp(_pos, _targetPos, follow)!;

    final targetOpacity = _hovered ? 1.0 : 0.0;
    final fade = 1.0 - math.exp(-dt * 9.0);
    _opacity += (targetOpacity - _opacity) * fade;

    if (!_hovered && _opacity < 0.003) {
      _opacity = 0.0;
      _ticker.stop();
    }
    if (mounted) setState(() {});
  }

  void _onPointer(Offset localPos) {
    _targetPos = localPos;
    if (!_hasPos) {
      _pos = localPos;
      _hasPos = true;
    }
    _ensureTicking();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (e) {
        _hovered = true;
        _onPointer(e.localPosition);
      },
      onHover: (e) {
        _hovered = true;
        _onPointer(e.localPosition);
      },
      onExit: (_) {
        _hovered = false;
        _ensureTicking();
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: ClipRRect(
          borderRadius: widget.borderRadius,
          child: CustomPaint(
            painter: _SpotlightBackgroundPainter(
              backgroundColor: widget.backgroundColor,
              spotlightColor: widget.spotlightColor,
              position: _pos,
              radius: widget.spotlightRadius,
              opacity: _opacity * widget.spotlightOpacity,
            ),
            foregroundPainter: _SpotlightBorderPainter(
              borderRadius: widget.borderRadius,
              baseBorderColor: widget.borderColor,
              spotlightColor: widget.spotlightColor,
              position: _pos,
              radius: widget.spotlightRadius * 0.85,
              glowOpacity: _opacity * widget.borderGlowOpacity,
            ),
            child: Padding(
              padding: widget.padding,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpotlightBackgroundPainter extends CustomPainter {
  const _SpotlightBackgroundPainter({
    required this.backgroundColor,
    required this.spotlightColor,
    required this.position,
    required this.radius,
    required this.opacity,
  });

  final Color backgroundColor;
  final Color spotlightColor;
  final Offset position;
  final double radius;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = backgroundColor);

    if (opacity <= 0.001) return;

    final shader = RadialGradient(
      colors: [
        spotlightColor.withValues(alpha: opacity.clamp(0.0, 1.0)),
        spotlightColor.withValues(alpha: (opacity * 0.25).clamp(0.0, 1.0)),
        Colors.transparent,
      ],
      stops: const [0.0, 0.45, 1.0],
    ).createShader(Rect.fromCircle(center: position, radius: radius));

    canvas.drawRect(rect, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_SpotlightBackgroundPainter oldDelegate) {
    return oldDelegate.position != position ||
        oldDelegate.opacity != opacity ||
        oldDelegate.spotlightColor != spotlightColor ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.radius != radius;
  }
}

class _SpotlightBorderPainter extends CustomPainter {
  const _SpotlightBorderPainter({
    required this.borderRadius,
    required this.baseBorderColor,
    required this.spotlightColor,
    required this.position,
    required this.radius,
    required this.glowOpacity,
  });

  final BorderRadius borderRadius;
  final Color baseBorderColor;
  final Color spotlightColor;
  final Offset position;
  final double radius;
  final double glowOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect).deflate(0.6);

    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = baseBorderColor,
    );

    if (glowOpacity <= 0.001) return;

    final borderShader = RadialGradient(
      colors: [
        spotlightColor.withValues(alpha: glowOpacity.clamp(0.0, 1.0)),
        spotlightColor.withValues(alpha: (glowOpacity * 0.3).clamp(0.0, 1.0)),
        Colors.transparent,
      ],
      stops: const [0.0, 0.5, 1.0],
    ).createShader(Rect.fromCircle(center: position, radius: radius));

    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = borderShader,
    );
  }

  @override
  bool shouldRepaint(_SpotlightBorderPainter oldDelegate) {
    return oldDelegate.position != position ||
        oldDelegate.glowOpacity != glowOpacity ||
        oldDelegate.spotlightColor != spotlightColor ||
        oldDelegate.baseBorderColor != baseBorderColor ||
        oldDelegate.radius != radius;
  }
}
