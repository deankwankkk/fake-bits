import 'package:flutter/material.dart';

/// Text with a continuous metallic shimmer sweep across its glyphs,
/// inspired by React Bits Shiny Text.
class ShinyText extends StatefulWidget {
  const ShinyText(
    this.text, {
    super.key,
    this.style,
    this.baseColor = const Color(0xFFB5B5C8),
    this.shineColor = Colors.white,
    this.duration = const Duration(milliseconds: 2800),
    this.spread = 0.28,
    this.disabled = false,
  });

  final String text;
  final TextStyle? style;
  final Color baseColor;
  final Color shineColor;
  final Duration duration;

  /// Width fraction of the moving shimmer highlight band (`0.08` to `0.6`).
  final double spread;
  final bool disabled;

  @override
  State<ShinyText> createState() => _ShinyTextState();
}

class _ShinyTextState extends State<ShinyText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    if (!widget.disabled) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(ShinyText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.disabled != widget.disabled) {
      if (widget.disabled) {
        _controller.stop();
      } else {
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
    final effectiveStyle = (widget.style ?? const TextStyle(fontSize: 32, fontWeight: FontWeight.w600))
        .copyWith(color: Colors.white);

    if (widget.disabled || reduceMotion) {
      return Text(
        widget.text,
        style: effectiveStyle.copyWith(color: widget.baseColor),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final slide = -1.0 + _controller.value * 3.0;
        final half = widget.spread.clamp(0.06, 0.6) * 0.5;
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                widget.baseColor,
                widget.baseColor,
                widget.shineColor,
                widget.baseColor,
                widget.baseColor,
              ],
              stops: [
                0.0,
                (slide - half).clamp(0.0, 1.0),
                slide.clamp(0.0, 1.0),
                (slide + half).clamp(0.0, 1.0),
                1.0,
              ],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: Text(widget.text, style: effectiveStyle),
    );
  }
}
