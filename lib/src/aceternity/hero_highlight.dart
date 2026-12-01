import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Interactive dotted hero canvas inspired by Aceternity UI's Hero Highlight.
///
/// Renders a crisp full-bleed dot matrix that smoothly illuminates a colored
/// radial dot spotlight directly beneath the moving pointer, adapting to both
/// light and dark [BitsTheme] palettes.
class HeroHighlight extends StatefulWidget {
  const HeroHighlight({
    super.key,
    required this.child,
    this.dotColor,
    this.highlightColor,
    this.spotlightRadius = 200.0,
    this.dotSpacing = 16.0,
    this.dotRadius = 1.25,
    this.backgroundColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
    this.width,
    this.height,
    this.borderRadius,
  });

  /// Foreground hero content displayed over the interactive dotted surface.
  final Widget child;

  /// Base resting color of the background dot pattern.
  final Color? dotColor;

  /// Illuminated dot color revealed within [spotlightRadius] of the pointer.
  final Color? highlightColor;

  /// Radius in logical pixels of the pointer-tracking dot spotlight.
  final double spotlightRadius;

  /// Distance between adjacent dot centers in logical pixels.
  final double dotSpacing;

  /// Base radius of each dot in logical pixels.
  final double dotRadius;

  /// Optional canvas fill behind the dot matrix.
  final Color? backgroundColor;

  /// Inner padding around [child].
  final EdgeInsetsGeometry padding;

  /// Optional explicit width constraint.
  final double? width;

  /// Optional explicit height constraint.
  final double? height;

  /// Optional outer corner radius clipping the canvas.
  final BorderRadius? borderRadius;

  @override
  State<HeroHighlight> createState() => _HeroHighlightState();
}

class _HeroHighlightState extends State<HeroHighlight>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  Offset _targetPointer = Offset.zero;
  Offset _currentPointer = Offset.zero;
  bool _hasPointer = false;
  bool _isHovered = false;
  double _hoverOpacity = 0.0;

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
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 1 / 60
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastElapsed = elapsed;

    final targetOpacity = _isHovered ? 1.0 : 0.0;
    final opacityRate = _isHovered ? 12.0 : 7.0;
    final opacityFactor = 1.0 - math.exp(-opacityRate * dt);
    final pointerFactor = 1.0 - math.exp(-22.0 * dt);

    _hoverOpacity += (targetOpacity - _hoverOpacity) * opacityFactor;
    _currentPointer = Offset(
      _currentPointer.dx +
          (_targetPointer.dx - _currentPointer.dx) * pointerFactor,
      _currentPointer.dy +
          (_targetPointer.dy - _currentPointer.dy) * pointerFactor,
    );

    final opacitySettled = (targetOpacity - _hoverOpacity).abs() < 0.003;
    final pointerSettled = (_targetPointer - _currentPointer).distance < 0.25;

    if (opacitySettled && pointerSettled) {
      _hoverOpacity = targetOpacity;
      _currentPointer = _targetPointer;
      _ticker.stop();
    }

    if (mounted) {
      setState(() {});
    }
  }

  void _updatePointer(Offset localPosition, {required bool disableAnimations}) {
    if (!_hasPointer) {
      _currentPointer = localPosition;
      _hasPointer = true;
    }
    _targetPointer = localPosition;
    _isHovered = true;

    if (disableAnimations) {
      _currentPointer = localPosition;
      _hoverOpacity = 1.0;
      setState(() {});
    } else {
      _ensureTicking();
    }
  }

  void _handleExit({required bool disableAnimations}) {
    _isHovered = false;
    if (disableAnimations) {
      _hoverOpacity = 0.0;
      setState(() {});
    } else {
      _ensureTicking();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final resolvedBg = widget.backgroundColor ?? theme.background;
    final resolvedDotColor = widget.dotColor ??
        (theme.isDark
            ? const Color(0xFF2E2E34)
            : const Color(0xFFD4D4D8));
    final resolvedHighlightColor = widget.highlightColor ??
        (theme.isDark
            ? const Color(0xFF6366F1)
            : const Color(0xFF4F46E5));

    Widget content = MouseRegion(
      onEnter: (event) => _updatePointer(
        event.localPosition,
        disableAnimations: disableAnimations,
      ),
      onHover: (event) => _updatePointer(
        event.localPosition,
        disableAnimations: disableAnimations,
      ),
      onExit: (_) => _handleExit(disableAnimations: disableAnimations),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (event) => _updatePointer(
          event.localPosition,
          disableAnimations: disableAnimations,
        ),
        onPointerMove: (event) => _updatePointer(
          event.localPosition,
          disableAnimations: disableAnimations,
        ),
        onPointerUp: (_) => _handleExit(disableAnimations: disableAnimations),
        onPointerCancel: (_) =>
            _handleExit(disableAnimations: disableAnimations),
        child: Container(
          width: widget.width,
          height: widget.height,
          color: resolvedBg,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _HeroHighlightDotPainter(
                      dotColor: resolvedDotColor,
                      highlightColor: resolvedHighlightColor,
                      spotlightRadius: widget.spotlightRadius,
                      dotSpacing: widget.dotSpacing,
                      dotRadius: widget.dotRadius,
                      pointer: _currentPointer,
                      hoverOpacity: _hoverOpacity,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: widget.padding,
                child: widget.child,
              ),
            ],
          ),
        ),
      ),
    );

    if (widget.borderRadius != null) {
      content = ClipRRect(
        borderRadius: widget.borderRadius!,
        child: content,
      );
    }

    return content;
  }
}

class _HeroHighlightDotPainter extends CustomPainter {
  const _HeroHighlightDotPainter({
    required this.dotColor,
    required this.highlightColor,
    required this.spotlightRadius,
    required this.dotSpacing,
    required this.dotRadius,
    required this.pointer,
    required this.hoverOpacity,
  });

  final Color dotColor;
  final Color highlightColor;
  final double spotlightRadius;
  final double dotSpacing;
  final double dotRadius;
  final Offset pointer;
  final double hoverOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final spacing = dotSpacing.clamp(6.0, 64.0);
    final baseRadius = dotRadius.clamp(0.5, 6.0);
    final radius = math.max(1.0, spotlightRadius);
    final radiusSq = radius * radius;

    final basePaint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final startX = (size.width % spacing) * 0.5;
    final startY = (size.height % spacing) * 0.5;

    final showSpotlight = hoverOpacity > 0.002 && spotlightRadius > 0;
    final highlightPaint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    for (double y = startY; y <= size.height; y += spacing) {
      for (double x = startX; x <= size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), baseRadius, basePaint);

        if (showSpotlight) {
          final dx = x - pointer.dx;
          final dy = y - pointer.dy;
          final distSq = dx * dx + dy * dy;
          if (distSq < radiusSq) {
            final t = 1.0 - (math.sqrt(distSq) / radius);
            // Smooth radial falloff matching Aceternity's radial-gradient mask.
            final intensity = math.pow(t, 1.35).toDouble() * hoverOpacity;
            if (intensity > 0.01) {
              highlightPaint.color = highlightColor.withValues(
                alpha: (highlightColor.a * intensity).clamp(0.0, 1.0),
              );
              canvas.drawCircle(
                Offset(x, y),
                baseRadius * (1.0 + 0.22 * intensity),
                highlightPaint,
              );
            }
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_HeroHighlightDotPainter oldDelegate) {
    return oldDelegate.dotColor != dotColor ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.spotlightRadius != spotlightRadius ||
        oldDelegate.dotSpacing != dotSpacing ||
        oldDelegate.dotRadius != dotRadius ||
        oldDelegate.pointer != pointer ||
        oldDelegate.hoverOpacity != hoverOpacity;
  }
}

/// Inline gradient highlight pill inspired by Aceternity UI's `Highlight`.
///
/// Smoothly wipes a rounded gradient pill behind [text] from `0% → 100%` width
/// on mount or replay, and can be used standalone or inside a [WidgetSpan].
class HighlightText extends StatefulWidget {
  const HighlightText({
    super.key,
    required this.text,
    this.style,
    this.gradientColors,
    this.duration = const Duration(milliseconds: 1400),
    this.delay = const Duration(milliseconds: 200),
    this.borderRadius = 8.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    this.curve = Curves.easeInOutCubic,
    this.animate = true,
  });

  /// Text rendered inside the animated gradient highlight pill.
  final String text;

  /// Optional text style override.
  final TextStyle? style;

  /// Gradient colors filling the animated highlight pill.
  /// Defaults to Aceternity's signature indigo-to-purple gradient.
  final List<Color>? gradientColors;

  /// Duration of the `0% → 100%` horizontal wipe animation.
  final Duration duration;

  /// Optional delay before starting the wipe animation on mount.
  final Duration delay;

  /// Corner radius of the highlight pill.
  final double borderRadius;

  /// Inner padding around [text] inside the pill.
  final EdgeInsetsGeometry padding;

  /// Easing curve applied to the horizontal wipe progress.
  final Curve curve;

  /// Whether the wipe animation plays automatically on mount.
  final bool animate;

  @override
  State<HighlightText> createState() => HighlightTextState();
}

/// Public state for [HighlightText], exposing [replay] for imperative triggers.
class HighlightTextState extends State<HighlightText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: widget.animate ? 0.0 : 1.0,
    );
    if (widget.animate) {
      _schedulePlay();
    }
  }

  void _schedulePlay() {
    _delayTimer?.cancel();
    if (widget.delay == Duration.zero) {
      _controller.forward(from: 0.0);
    } else {
      _delayTimer = Timer(widget.delay, () {
        if (mounted) {
          _controller.forward(from: 0.0);
        }
      });
    }
  }

  /// Replays the `0% → 100%` gradient pill wipe animation from the start.
  void replay() {
    _delayTimer?.cancel();
    _controller.forward(from: 0.0);
  }

  @override
  void didUpdateWidget(HighlightText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.text != widget.text && widget.animate) {
      _controller.forward(from: 0.0);
    } else if (oldWidget.animate != widget.animate) {
      if (widget.animate) {
        _schedulePlay();
      } else {
        _delayTimer?.cancel();
        _controller.value = 1.0;
      }
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final resolvedColors = (widget.gradientColors != null &&
            widget.gradientColors!.length >= 2)
        ? widget.gradientColors!
        : (theme.isDark
            ? const [Color(0xFF6366F1), Color(0xFFA855F7)]
            : const [Color(0xFFA5B4FC), Color(0xFFD8B4FE)]);

    final defaultStyle = DefaultTextStyle.of(context).style;
    final effectiveStyle = defaultStyle.merge(
      TextStyle(
        color: theme.foreground,
        fontWeight: FontWeight.w700,
      ).merge(widget.style),
    );

    final radius = BorderRadius.circular(widget.borderRadius);

    return ClipRRect(
      borderRadius: radius,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final progress = disableAnimations
                    ? 1.0
                    : widget.curve.transform(_controller.value);
                return FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress.clamp(0.0, 1.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: resolvedColors,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: widget.padding,
            child: Text(
              widget.text,
              style: effectiveStyle,
            ),
          ),
        ],
      ),
    );
  }
}
