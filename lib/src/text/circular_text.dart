import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// How [CircularText] reacts when hovered.
enum CircularTextHoverBehavior {
  /// Slows rotation to a quarter of the base speed.
  slowDown,

  /// Accelerates rotation to four times the base speed.
  speedUp,

  /// Smoothly pauses rotation while hovered.
  pause,

  /// Spins rapidly while subtly shrinking inward.
  goBonkers,
}

/// Renders characters evenly spaced around a continuously rotating circular path,
/// inspired by React Bits Circular Text.
class CircularText extends StatefulWidget {
  const CircularText(
    this.text, {
    super.key,
    this.style,
    this.radius = 84.0,
    this.spinDuration = const Duration(seconds: 20),
    this.onHover = CircularTextHoverBehavior.speedUp,
    this.clockwise = true,
  });

  final String text;
  final TextStyle? style;
  final double radius;
  final Duration spinDuration;
  final CircularTextHoverBehavior onHover;
  final bool clockwise;

  @override
  State<CircularText> createState() => _CircularTextState();
}

class _CircularTextState extends State<CircularText>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  double _angle = 0.0;
  double _speedMultiplier = 1.0;
  double _scale = 1.0;
  bool _hovered = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      if (_ticker.isActive) _ticker.stop();
    } else if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  double get _targetSpeedMultiplier {
    if (!_hovered) return 1.0;
    switch (widget.onHover) {
      case CircularTextHoverBehavior.slowDown:
        return 0.25;
      case CircularTextHoverBehavior.speedUp:
        return 4.0;
      case CircularTextHoverBehavior.pause:
        return 0.0;
      case CircularTextHoverBehavior.goBonkers:
        return 14.0;
    }
  }

  double get _targetScale =>
      (_hovered && widget.onHover == CircularTextHoverBehavior.goBonkers)
          ? 0.84
          : 1.0;

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 0.0
        : (elapsed - _lastElapsed).inMicroseconds / 1e6;
    _lastElapsed = elapsed;
    if (dt <= 0) return;

    final clampedDt = dt.clamp(0.0, 0.05);
    final lerpFactor = (clampedDt * 8.0).clamp(0.0, 1.0);
    _speedMultiplier += (_targetSpeedMultiplier - _speedMultiplier) * lerpFactor;
    _scale += (_targetScale - _scale) * lerpFactor;

    final seconds = widget.spinDuration.inMicroseconds / 1e6;
    if (seconds > 0) {
      final baseAngularSpeed = (math.pi * 2.0) / seconds;
      final dir = widget.clockwise ? 1.0 : -1.0;
      _angle = (_angle + dir * baseAngularSpeed * _speedMultiplier * clampedDt) %
          (math.pi * 2.0);
    }

    setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final effectiveStyle = widget.style ??
        TextStyle(
          color: theme.foreground,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
        );

    final fontSize = effectiveStyle.fontSize ?? 18.0;
    final diameter = (widget.radius + fontSize * 1.15) * 2.0;

    if (reduceMotion) {
      return SizedBox.square(
        dimension: diameter,
        child: CustomPaint(
          painter: _CircularTextPainter(
            text: widget.text,
            style: effectiveStyle,
            radius: widget.radius,
            rotation: 0.0,
            textDirection: Directionality.of(context),
          ),
        ),
      );
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _hovered = true),
        onTapUp: (_) => setState(() => _hovered = false),
        onTapCancel: () => setState(() => _hovered = false),
        child: Transform.scale(
          scale: _scale,
          child: SizedBox.square(
            dimension: diameter,
            child: CustomPaint(
              painter: _CircularTextPainter(
                text: widget.text,
                style: effectiveStyle,
                radius: widget.radius,
                rotation: _angle,
                textDirection: Directionality.of(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CircularTextPainter extends CustomPainter {
  _CircularTextPainter({
    required this.text,
    required this.style,
    required this.radius,
    required this.rotation,
    required this.textDirection,
  });

  final String text;
  final TextStyle style;
  final double radius;
  final double rotation;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final chars = text.characters.toList();
    if (chars.isEmpty) return;

    final center = Offset(size.width * 0.5, size.height * 0.5);
    final step = (math.pi * 2.0) / chars.length;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    for (int i = 0; i < chars.length; i++) {
      final char = chars[i];
      final angle = -math.pi * 0.5 + i * step;

      final tp = TextPainter(
        text: TextSpan(text: char, style: style),
        textDirection: textDirection,
      )..layout();

      canvas.save();
      canvas.rotate(angle + math.pi * 0.5);
      canvas.translate(-tp.width * 0.5, -radius - tp.height * 0.5);
      tp.paint(canvas, Offset.zero);
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_CircularTextPainter oldDelegate) {
    return oldDelegate.rotation != rotation ||
        oldDelegate.text != text ||
        oldDelegate.style != style ||
        oldDelegate.radius != radius ||
        oldDelegate.textDirection != textDirection;
  }
}
