import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Linear animated progress bar supporting both determinate (`value != null`)
/// and indeterminate sweeping shimmer (`value == null`) modes with an optional
/// percentage/text label header.
class BitsProgress extends StatefulWidget {
  const BitsProgress({
    super.key,
    this.value,
    this.height = 8,
    this.color,
    this.trackColor,
    this.borderRadius,
    this.showLabel = false,
    this.label,
    this.duration = const Duration(milliseconds: 360),
  });

  /// Progress in `0.0..1.0`. Pass `null` for indeterminate shimmer animation.
  final double? value;
  final double height;
  final Color? color;
  final Color? trackColor;
  final BorderRadius? borderRadius;
  final bool showLabel;
  final String? label;
  final Duration duration;

  @override
  State<BitsProgress> createState() => _BitsProgressState();
}

class _BitsProgressState extends State<BitsProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerController;

  bool get _isIndeterminate => widget.value == null;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );
    if (_isIndeterminate) {
      _shimmerController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant BitsProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isIndeterminate && !_shimmerController.isAnimating) {
      _shimmerController.repeat();
    } else if (!_isIndeterminate && _shimmerController.isAnimating) {
      _shimmerController.stop();
    }
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final accent = widget.color ?? theme.primary;
    final track = widget.trackColor ??
        (theme.isDark ? theme.surfaceElevated : theme.border);
    final radius = widget.borderRadius ?? BorderRadius.circular(widget.height / 2);
    final clamped = widget.value?.clamp(0.0, 1.0);

    final bar = Container(
      height: widget.height,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: track,
        borderRadius: radius,
      ),
      child: _isIndeterminate
          ? AnimatedBuilder(
              animation: _shimmerController,
              builder: (context, _) {
                final t = disableAnimations ? 0.5 : _shimmerController.value;
                return CustomPaint(
                  painter: _IndeterminateBarPainter(
                    progress: t,
                    color: accent,
                    secondaryColor: theme.accent,
                    radius: widget.height / 2,
                  ),
                );
              },
            )
          : TweenAnimationBuilder<double>(
              tween: Tween<double>(end: clamped!),
              duration: disableAnimations ? Duration.zero : widget.duration,
              curve: Curves.easeOutCubic,
              builder: (context, animatedValue, _) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: animatedValue,
                    child: Container(
                      height: widget.height,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            accent,
                            Color.lerp(accent, theme.accent, 0.25)!,
                          ],
                        ),
                        borderRadius: radius,
                      ),
                    ),
                  ),
                );
              },
            ),
    );

    if (!widget.showLabel && widget.label == null) return bar;

    final percentText =
        clamped != null ? '${(clamped * 100).round()}%' : '...';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            if (widget.label != null)
              Expanded(
                child: Text(
                  widget.label!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: theme.foreground,
                  ),
                ),
              )
            else
              const Spacer(),
            if (widget.showLabel)
              Text(
                percentText,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: theme.mutedForeground,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        bar,
      ],
    );
  }
}

class _IndeterminateBarPainter extends CustomPainter {
  const _IndeterminateBarPainter({
    required this.progress,
    required this.color,
    required this.secondaryColor,
    required this.radius,
  });

  final double progress;
  final Color color;
  final Color secondaryColor;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final segWidth = size.width * 0.42;
    final startX = -segWidth + (size.width + segWidth) * Curves.easeInOut.transform(progress);
    final rect = Rect.fromLTWH(startX, 0, segWidth, size.height);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          color.withValues(alpha: 0.15),
          color,
          secondaryColor,
          color.withValues(alpha: 0.15),
        ],
        stops: const [0.0, 0.35, 0.72, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _IndeterminateBarPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.secondaryColor != secondaryColor;
  }
}

/// Custom-painted circular progress ring with rounded caps, smooth animated
/// sweep, indeterminate rotation mode, and optional center percentage label.
class BitsCircularProgress extends StatefulWidget {
  const BitsCircularProgress({
    super.key,
    this.value,
    this.size = 56,
    this.strokeWidth = 5,
    this.color,
    this.trackColor,
    this.showLabel = false,
    this.center,
    this.duration = const Duration(milliseconds: 400),
  });

  /// Progress in `0.0..1.0`. Pass `null` for indeterminate spinning mode.
  final double? value;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? trackColor;
  final bool showLabel;
  final Widget? center;
  final Duration duration;

  @override
  State<BitsCircularProgress> createState() => _BitsCircularProgressState();
}

class _BitsCircularProgressState extends State<BitsCircularProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;

  bool get _isIndeterminate => widget.value == null;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    if (_isIndeterminate) {
      _spinController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant BitsCircularProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isIndeterminate && !_spinController.isAnimating) {
      _spinController.repeat();
    } else if (!_isIndeterminate && _spinController.isAnimating) {
      _spinController.stop();
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final accent = widget.color ?? theme.primary;
    final track = widget.trackColor ??
        (theme.isDark ? theme.surfaceElevated : theme.border);
    final clamped = widget.value?.clamp(0.0, 1.0);

    Widget buildRing(double sweepFraction, double startAngle) {
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(widget.size),
              painter: _CircularRingPainter(
                progress: sweepFraction,
                startAngle: startAngle,
                strokeWidth: widget.strokeWidth,
                color: accent,
                trackColor: track,
              ),
            ),
            if (widget.center != null)
              widget.center!
            else if (widget.showLabel && clamped != null)
              Text(
                '${(sweepFraction * 100).round()}%',
                style: TextStyle(
                  fontSize: (widget.size * 0.23).clamp(10.0, 18.0),
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: theme.foreground,
                ),
              ),
          ],
        ),
      );
    }

    if (_isIndeterminate) {
      return AnimatedBuilder(
        animation: _spinController,
        builder: (context, _) {
          final t = disableAnimations ? 0.0 : _spinController.value;
          final angle = -math.pi / 2 + t * math.pi * 2;
          return buildRing(0.32, angle);
        },
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: clamped!),
      duration: disableAnimations ? Duration.zero : widget.duration,
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) {
        return buildRing(animatedValue, -math.pi / 2);
      },
    );
  }
}

class _CircularRingPainter extends CustomPainter {
  const _CircularRingPainter({
    required this.progress,
    required this.startAngle,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final double startAngle;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    if (radius <= 0) return;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.001) return;

    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweep = (progress.clamp(0.0, 1.0)) * math.pi * 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweep,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.startAngle != startAngle ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor;
  }
}
