import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Luminous perimeter-orb button inspired by Aceternity UI's Moving Border.
///
/// Renders a continuous radial gradient light orb gliding smoothly along the
/// exact rounded-rectangle perimeter path via `PathMetric.getTangentForOffset`,
/// with clean pointer feedback and zero unwanted Material splash shadows.
class MovingBorderButton extends StatefulWidget {
  const MovingBorderButton({
    super.key,
    this.label,
    this.child,
    this.onPressed,
    this.borderRadius = 28.0,
    this.duration = const Duration(milliseconds: 2600),
    this.glowColor = const Color(0xFF0EA5E9),
    this.secondaryGlowColor = const Color(0xFF6366F1),
    this.borderWidth = 1.6,
    this.glowSize = 86.0,
    this.backgroundColor,
    this.foregroundColor,
    this.borderTrackColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
    this.textStyle,
  }) : assert(
          label != null || child != null,
          'Either label or child must be provided.',
        );

  /// Convenience text label if [child] is not supplied.
  final String? label;

  /// Optional custom child widget rendered inside the button.
  final Widget? child;

  /// Tap callback. When null, button displays muted disabled styling.
  final VoidCallback? onPressed;

  /// Outer rounded-rectangle border radius (defaults to pill-like `28.0`).
  final double borderRadius;

  /// Duration for one full orbit around the button perimeter.
  final Duration duration;

  /// Primary luminous color of the moving border orb.
  final Color glowColor;

  /// Secondary outer halo color blending with [glowColor].
  final Color secondaryGlowColor;

  /// Thickness of the glowing border channel in logical pixels.
  final double borderWidth;

  /// Diameter of the radial light orb traveling along the border.
  final double glowSize;

  /// Inner button surface fill override.
  final Color? backgroundColor;

  /// Label foreground color override.
  final Color? foregroundColor;

  /// Base hairline border track color override.
  final Color? borderTrackColor;

  /// Inner content padding.
  final EdgeInsetsGeometry padding;

  /// Optional label text style override.
  final TextStyle? textStyle;

  @override
  State<MovingBorderButton> createState() => _MovingBorderButtonState();
}

class _MovingBorderButtonState extends State<MovingBorderButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _orbitController;
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _orbitController = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat();
  }

  @override
  void didUpdateWidget(MovingBorderButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      final current = _orbitController.value;
      _orbitController.duration = widget.duration;
      if (_orbitController.isAnimating) {
        _orbitController.repeat(min: 0.0, max: 1.0);
        _orbitController.value = current;
      }
    }
  }

  @override
  void dispose() {
    _orbitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final enabled = widget.onPressed != null;

    if (disableAnimations && _orbitController.isAnimating) {
      _orbitController.stop();
    } else if (!disableAnimations && !_orbitController.isAnimating) {
      _orbitController.repeat();
    }

    final innerBg = widget.backgroundColor ??
        (theme.isDark
            ? const Color(0xCC0F172A)
            : theme.surface.withValues(alpha: 0.94));
    final fg = widget.foregroundColor ?? theme.foreground;
    final trackColor = widget.borderTrackColor ??
        (theme.isDark
            ? const Color(0xFF1E293B).withValues(alpha: 0.85)
            : theme.border.withValues(alpha: 0.9));
    final innerRadius = (widget.borderRadius - widget.borderWidth)
        .clamp(0.0, widget.borderRadius);

    final scale = !enabled
        ? 1.0
        : _isPressed
            ? 0.975
            : (_isHovered ? 1.015 : 1.0);

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() {
        _isHovered = false;
        _isPressed = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        onTapDown: enabled ? (_) => setState(() => _isPressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _isPressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _isPressed = false) : null,
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          child: Opacity(
            opacity: enabled ? 1.0 : 0.55,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              child: AnimatedBuilder(
                animation: _orbitController,
                builder: (context, child) {
                  return CustomPaint(
                    painter: _MovingBorderOrbPainter(
                      progress: _orbitController.value,
                      borderRadius: widget.borderRadius,
                      borderWidth: widget.borderWidth,
                      glowColor: widget.glowColor,
                      secondaryGlowColor: widget.secondaryGlowColor,
                      trackColor: trackColor,
                      glowSize: widget.glowSize * (_isHovered ? 1.18 : 1.0),
                      hoverBoost: _isHovered ? 1.0 : 0.9,
                    ),
                    child: child,
                  );
                },
                child: Padding(
                  padding: EdgeInsets.all(widget.borderWidth),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _isHovered
                          ? Color.lerp(innerBg, widget.glowColor, 0.06)
                          : innerBg,
                      borderRadius: BorderRadius.circular(innerRadius),
                    ),
                    child: Padding(
                      padding: widget.padding,
                      child: DefaultTextStyle.merge(
                        style: widget.textStyle ??
                            TextStyle(
                              color: fg,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.1,
                            ),
                        child: widget.child ??
                            Text(
                              widget.label!,
                              textAlign: TextAlign.center,
                            ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MovingBorderOrbPainter extends CustomPainter {
  const _MovingBorderOrbPainter({
    required this.progress,
    required this.borderRadius,
    required this.borderWidth,
    required this.glowColor,
    required this.secondaryGlowColor,
    required this.trackColor,
    required this.glowSize,
    required this.hoverBoost,
  });

  final double progress;
  final double borderRadius;
  final double borderWidth;
  final Color glowColor;
  final Color secondaryGlowColor;
  final Color trackColor;
  final double glowSize;
  final double hoverBoost;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final outerRect = Offset.zero & size;
    final clampedRadius = borderRadius.clamp(
      0.0,
      size.shortestSide / 2.0,
    );
    final outerRRect = RRect.fromRectAndRadius(
      outerRect,
      Radius.circular(clampedRadius),
    );
    final innerRect = outerRect.deflate(borderWidth);
    final innerRRect = RRect.fromRectAndRadius(
      innerRect,
      Radius.circular(
        (clampedRadius - borderWidth).clamp(0.0, clampedRadius),
      ),
    );

    final centerRRect = RRect.fromRectAndRadius(
      outerRect.deflate(borderWidth * 0.5),
      Radius.circular(
        (clampedRadius - borderWidth * 0.5).clamp(0.0, clampedRadius),
      ),
    );

    final perimeterPath = Path()..addRRect(centerRRect);
    final metrics = perimeterPath.computeMetrics();
    final iterator = metrics.iterator;
    if (!iterator.moveNext()) return;
    final metric = iterator.current;
    final totalLength = metric.length;
    if (totalLength <= 0) return;

    final headOffset = (progress % 1.0) * totalLength;
    final headTangent = metric.getTangentForOffset(headOffset);
    final trailOffset =
        ((headOffset - glowSize * 0.35) % totalLength + totalLength) %
            totalLength;
    final trailTangent = metric.getTangentForOffset(trailOffset);

    if (headTangent == null) return;

    // Strictly clip to the thin border track ring (outerRRect minus innerRRect)
    // so zero glow bleeds outside the pill or underneath the inner surface.
    final ringPath = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(outerRRect)
      ..addRRect(innerRRect);

    canvas.save();
    canvas.clipPath(ringPath);

    // Base hairline border track fill inside the ring.
    canvas.drawRRect(
      outerRRect,
      Paint()..color = trackColor,
    );

    // Trailing secondary halo orb along the perimeter track.
    if (trailTangent != null) {
      final trailRadius = glowSize * 0.68;
      canvas.drawCircle(
        trailTangent.position,
        trailRadius,
        Paint()
          ..shader = ui.Gradient.radial(
            trailTangent.position,
            trailRadius,
            [
              secondaryGlowColor.withValues(alpha: 0.90 * hoverBoost),
              secondaryGlowColor.withValues(alpha: 0.30 * hoverBoost),
              Colors.transparent,
            ],
            const [0.0, 0.52, 1.0],
          ),
      );
    }

    // Primary luminous cyan orb gliding sharply inside the thin border track.
    final orbRadius = glowSize * 0.62;
    canvas.drawCircle(
      headTangent.position,
      orbRadius,
      Paint()
        ..shader = ui.Gradient.radial(
          headTangent.position,
          orbRadius,
          [
            Colors.white.withValues(alpha: 0.98 * hoverBoost),
            glowColor.withValues(alpha: 1.0 * hoverBoost),
            secondaryGlowColor.withValues(alpha: 0.50 * hoverBoost),
            Colors.transparent,
          ],
          const [0.0, 0.32, 0.68, 1.0],
        ),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(_MovingBorderOrbPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.borderWidth != borderWidth ||
        oldDelegate.glowColor != glowColor ||
        oldDelegate.secondaryGlowColor != secondaryGlowColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.glowSize != glowSize ||
        oldDelegate.hoverBoost != hoverBoost;
  }
}
