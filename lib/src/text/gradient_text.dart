import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Smoothly flowing animated multi-color gradient text with an optional
/// matching animated gradient pill border, inspired by React Bits Gradient Text.
class GradientText extends StatefulWidget {
  const GradientText(
    this.text, {
    super.key,
    this.style,
    this.colors = const [
      Color(0xFF40FFAA),
      Color(0xFF4079FF),
      Color(0xFFA855F7),
      Color(0xFF40FFAA),
    ],
    this.duration = const Duration(seconds: 6),
    this.showBorder = false,
    this.borderWidth = 1.6,
    this.borderRadius = const BorderRadius.all(Radius.circular(999)),
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
    this.backgroundColor,
    this.textAlign = TextAlign.center,
  });

  final String text;
  final TextStyle? style;
  final List<Color> colors;
  final Duration duration;
  final bool showBorder;
  final double borderWidth;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final TextAlign textAlign;

  @override
  State<GradientText> createState() => _GradientTextState();
}

class _GradientTextState extends State<GradientText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(GradientText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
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

  List<Color> get _safeColors {
    if (widget.colors.isEmpty) {
      return const [Color(0xFF40FFAA), Color(0xFF4079FF), Color(0xFF40FFAA)];
    }
    if (widget.colors.length == 1) {
      return [widget.colors.first, widget.colors.first];
    }
    if (widget.colors.first != widget.colors.last) {
      return [...widget.colors, widget.colors.first];
    }
    return widget.colors;
  }

  LinearGradient _buildGradient(double progress) {
    return LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: _safeColors,
      tileMode: TileMode.repeated,
      transform: _SeamlessSlideGradientTransform(progress),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final effectiveStyle = (widget.style ??
            const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ))
        .copyWith(color: Colors.white);

    final textChild = Text(
      widget.text,
      style: effectiveStyle,
      textAlign: widget.textAlign,
    );

    if (reduceMotion) {
      final staticGradient = _buildGradient(0.0);
      final masked = ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => staticGradient.createShader(bounds),
        child: textChild,
      );
      if (!widget.showBorder) return masked;
      return _wrapWithBorder(
        masked,
        staticGradient,
        widget.backgroundColor ?? theme.surface,
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final gradient = _buildGradient(_controller.value);
        final masked = ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => gradient.createShader(bounds),
          child: child,
        );
        if (!widget.showBorder) return masked;
        return _wrapWithBorder(
          masked,
          gradient,
          widget.backgroundColor ?? theme.surface,
        );
      },
      child: textChild,
    );
  }

  Widget _wrapWithBorder(
    Widget child,
    LinearGradient gradient,
    Color fillColor,
  ) {
    return CustomPaint(
      foregroundPainter: _GradientBorderPainter(
        gradient: gradient,
        borderWidth: widget.borderWidth,
        borderRadius: widget.borderRadius,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: widget.borderRadius,
        ),
        padding: widget.padding,
        child: child,
      ),
    );
  }
}

class _SeamlessSlideGradientTransform extends GradientTransform {
  const _SeamlessSlideGradientTransform(this.slidePercent);

  final double slidePercent;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slidePercent, 0.0, 0.0);
  }
}

class _GradientBorderPainter extends CustomPainter {
  _GradientBorderPainter({
    required this.gradient,
    required this.borderWidth,
    required this.borderRadius,
  });

  final Gradient gradient;
  final double borderWidth;
  final BorderRadius borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final inset = borderWidth * 0.5;
    final rrect = borderRadius.toRRect(rect.deflate(inset));
    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_GradientBorderPainter oldDelegate) => true;
}
