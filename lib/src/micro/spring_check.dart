import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/bits_theme.dart';

/// A tactile checkbox that pops with spring bounce physics and smoothly draws
/// an SVG-style checkmark stroke via [PathMetric] when checked.
class SpringCheck extends StatefulWidget {
  const SpringCheck({
    super.key,
    required this.value,
    this.onChanged,
    this.label,
    this.size = 24,
    this.activeColor,
    this.bounciness = 0.7,
    this.checkColor,
    this.labelStyle,
    this.spacing = 10,
  });

  /// Whether the checkbox is checked.
  final bool value;

  /// Called when the user toggles the checkbox.
  final ValueChanged<bool>? onChanged;

  /// Optional text label placed beside the checkbox.
  final String? label;

  /// Width and height of the checkbox square.
  final double size;

  /// Fill color when checked. Defaults to `BitsTheme.of(context).primary`.
  final Color? activeColor;

  /// Controls spring overshoot bounce (`0.0` damped to `1.0` very bouncy).
  final double bounciness;

  /// Optional checkmark stroke color. Auto-contrasts against [activeColor] if omitted.
  final Color? checkColor;

  /// Optional style override for [label].
  final TextStyle? labelStyle;

  /// Horizontal gap between the box and [label].
  final double spacing;

  @override
  State<SpringCheck> createState() => _SpringCheckState();
}

class _SpringCheckState extends State<SpringCheck>
    with TickerProviderStateMixin {
  late final AnimationController _scaleController;
  late final AnimationController _strokeController;
  late final AnimationController _ringController;

  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController.unbounded(
      vsync: this,
      value: 1.0,
    );
    _strokeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: widget.value ? 1.0 : 0.0,
    );
    _ringController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didUpdateWidget(SpringCheck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _syncCheckState(widget.value, animatePop: true);
    }
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _strokeController.dispose();
    _ringController.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  bool get _enabled => widget.onChanged != null;

  SpringDescription get _spring {
    final b = widget.bounciness.clamp(0.0, 1.0);
    // Higher bounciness -> lower damping ratio & livelier stiffness
    final stiffness = 340.0 + b * 240.0;
    final damping = (26.0 - b * 14.5).clamp(9.0, 28.0);
    return SpringDescription(mass: 1.0, stiffness: stiffness, damping: damping);
  }

  void _springScaleTo(double target, {double velocity = 0.0}) {
    if (_reduceMotion) {
      _scaleController.value = target;
      return;
    }
    _scaleController.animateWith(
      SpringSimulation(_spring, _scaleController.value, target, velocity),
    );
  }

  void _syncCheckState(bool checked, {bool animatePop = false}) {
    if (_reduceMotion) {
      _strokeController.value = checked ? 1.0 : 0.0;
      _scaleController.value = 1.0;
      return;
    }

    if (checked) {
      _strokeController.forward(from: 0.0);
      _ringController.forward(from: 0.0);
      if (animatePop) {
        final impulse = 2.6 + widget.bounciness.clamp(0.0, 1.0) * 3.8;
        _scaleController.value = 0.88;
        _springScaleTo(1.0, velocity: impulse);
      }
    } else {
      _strokeController.animateBack(
        0.0,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
      );
      if (animatePop) {
        _springScaleTo(1.0, velocity: -1.2);
      }
    }
  }

  void _handleTap() {
    if (!_enabled) return;
    widget.onChanged?.call(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final activeColor = widget.activeColor ?? theme.primary;
    final checkColor = widget.checkColor ??
        (ThemeData.estimateBrightnessForColor(activeColor) == Brightness.dark
            ? const Color(0xFFFFFFFF)
            : const Color(0xFF0A0A0A));

    final radius = (widget.size * 0.28).clamp(4.0, 10.0);

    final box = AnimatedBuilder(
      animation: Listenable.merge([
        _scaleController,
        _strokeController,
        _ringController,
      ]),
      builder: (context, _) {
        final fillT = Curves.easeOutCubic.transform(_strokeController.value);
        final scale = _scaleController.value.clamp(0.75, 1.32);

        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Expanding pulse ring on check
              if (_ringController.isAnimating)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _CheckRingPainter(
                      progress: _ringController.value,
                      color: activeColor,
                      radius: radius,
                    ),
                  ),
                ),
              // Main tactile checkbox square
              Transform.scale(
                scale: scale,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    color: Color.lerp(
                      theme.surfaceElevated,
                      activeColor,
                      fillT,
                    ),
                    borderRadius: BorderRadius.circular(radius),
                    border: Border.all(
                      color: Color.lerp(
                        _isHovered ? theme.borderStrong : theme.border,
                        activeColor,
                        fillT,
                      )!,
                      width: 1.4,
                    ),
                  ),
                  child: CustomPaint(
                    painter: _PathMetricCheckPainter(
                      progress: _strokeController.value,
                      color: checkColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    return MouseRegion(
      cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          if (_enabled) _springScaleTo(0.86);
        },
        onTapUp: (_) {
          if (_enabled) {
            _springScaleTo(1.0);
            _handleTap();
          }
        },
        onTapCancel: () {
          if (_enabled) _springScaleTo(1.0);
        },
        child: Opacity(
          opacity: _enabled ? 1.0 : 0.45,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              box,
              if (widget.label != null) ...[
                SizedBox(width: widget.spacing),
                Text(
                  widget.label!,
                  style: widget.labelStyle ??
                      TextStyle(
                        color: theme.foreground,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.1,
                      ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PathMetricCheckPainter extends CustomPainter {
  const _PathMetricCheckPainter({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.02) return;
    // Slight delay so the background fill lands before the stroke draws
    final drawT = ((progress - 0.12) / 0.88).clamp(0.0, 1.0);
    if (drawT <= 0.0) return;

    final path = Path()
      ..moveTo(size.width * 0.22, size.height * 0.53)
      ..lineTo(size.width * 0.43, size.height * 0.74)
      ..lineTo(size.width * 0.80, size.height * 0.29);

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final eased = Curves.easeOutCubic.transform(drawT);
    final extracted = metric.extractPath(0.0, metric.length * eased);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.0, size.width * 0.115)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(extracted, paint);
  }

  @override
  bool shouldRepaint(_PathMetricCheckPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _CheckRingPainter extends CustomPainter {
  const _CheckRingPainter({
    required this.progress,
    required this.color,
    required this.radius,
  });

  final double progress;
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final eased = Curves.easeOutCubic.transform(progress);
    final expand = eased * size.width * 0.42;
    final alpha = (1.0 - eased) * 0.55;
    if (alpha <= 0.01) return;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        -expand,
        -expand,
        size.width + expand * 2,
        size.height + expand * 2,
      ),
      Radius.circular(radius + expand * 0.45),
    );

    final paint = Paint()
      ..color = color.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (2.2 * (1.0 - eased)).clamp(0.5, 2.2);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_CheckRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
