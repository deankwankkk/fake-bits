import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Shape presets for [BitsSkeleton].
enum BitsSkeletonShape {
  rectangle,
  circle,
  text,
}

/// Smooth sweeping shimmer placeholder supporting rectangle, circle, and
/// multi-line text layouts.
class BitsSkeleton extends StatefulWidget {
  const BitsSkeleton({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius,
    this.shape = BitsSkeletonShape.rectangle,
    this.lines = 3,
    this.lineSpacing = 10,
    this.baseColor,
    this.highlightColor,
    this.duration = const Duration(milliseconds: 1450),
  });

  /// Creates a circular avatar/icon skeleton placeholder.
  const BitsSkeleton.circle({
    super.key,
    double size = 40,
    this.baseColor,
    this.highlightColor,
    this.duration = const Duration(milliseconds: 1450),
  })  : width = size,
        height = size,
        borderRadius = null,
        shape = BitsSkeletonShape.circle,
        lines = 1,
        lineSpacing = 0;

  /// Creates a multi-line paragraph text skeleton placeholder.
  const BitsSkeleton.text({
    super.key,
    this.lines = 3,
    this.height = 13,
    this.lineSpacing = 10,
    this.width,
    this.borderRadius,
    this.baseColor,
    this.highlightColor,
    this.duration = const Duration(milliseconds: 1450),
  }) : shape = BitsSkeletonShape.text;

  final double? width;
  final double height;
  final BorderRadius? borderRadius;
  final BitsSkeletonShape shape;
  final int lines;
  final double lineSpacing;
  final Color? baseColor;
  final Color? highlightColor;
  final Duration duration;

  @override
  State<BitsSkeleton> createState() => _BitsSkeletonState();
}

class _BitsSkeletonState extends State<BitsSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant BitsSkeleton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller
        ..duration = widget.duration
        ..repeat();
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
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final base = widget.baseColor ??
        (theme.isDark ? theme.surfaceElevated : theme.border.withValues(alpha: 0.75));
    final highlight = widget.highlightColor ??
        (theme.isDark
            ? theme.surfaceHover.withValues(alpha: 0.95)
            : theme.surface);

    Widget buildBlock({
      double? width,
      required double height,
      required BorderRadius radius,
      required double progress,
    }) {
      return SizedBox(
        width: width ?? double.infinity,
        height: height,
        child: CustomPaint(
          painter: _ShimmerRectPainter(
            progress: progress,
            baseColor: base,
            highlightColor: highlight,
            borderRadius: radius,
            animate: !disableAnimations,
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;

        if (widget.shape == BitsSkeletonShape.circle) {
          final size = widget.width ?? widget.height;
          return buildBlock(
            width: size,
            height: size,
            radius: BorderRadius.circular(size / 2),
            progress: t,
          );
        }

        if (widget.shape == BitsSkeletonShape.text) {
          final radius =
              widget.borderRadius ?? BorderRadius.circular(widget.height / 2);
          final count = widget.lines < 1 ? 1 : widget.lines;
          return SizedBox(
            width: widget.width ?? double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < count; i++) ...[
                  if (i > 0) SizedBox(height: widget.lineSpacing),
                  FractionallySizedBox(
                    widthFactor: i == count - 1 && count > 1 ? 0.68 : 1.0,
                    child: buildBlock(
                      height: widget.height,
                      radius: radius,
                      progress: t,
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        return buildBlock(
          width: widget.width,
          height: widget.height,
          radius: widget.borderRadius ?? theme.borderRadiusSm,
          progress: t,
        );
      },
    );
  }
}

class _ShimmerRectPainter extends CustomPainter {
  const _ShimmerRectPainter({
    required this.progress,
    required this.baseColor,
    required this.highlightColor,
    required this.borderRadius,
    required this.animate,
  });

  final double progress;
  final Color baseColor;
  final Color highlightColor;
  final BorderRadius borderRadius;
  final bool animate;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect);

    if (!animate) {
      canvas.drawRRect(rrect, Paint()..color = baseColor);
      return;
    }

    final slide = -1.2 + progress * 3.4;
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment(slide - 0.8, -0.2),
        end: Alignment(slide + 0.8, 0.2),
        colors: [baseColor, highlightColor, baseColor],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _ShimmerRectPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.baseColor != baseColor ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.animate != animate;
  }
}
