import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Named artboard / section grouping frame for [BitsInfiniteCanvas].
///
/// Renders a crisp top title label, hairline border (solid or dashed), and
/// subtle translucent surface fill harmonized with [BitsTheme.of].
class CanvasFrame extends StatelessWidget {
  const CanvasFrame({
    super.key,
    required this.title,
    this.subtitle,
    this.child,
    this.accentColor,
    this.fillColor,
    this.borderColor,
    this.selected = false,
    this.dashedBorder = false,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius,
    this.trailing,
  });

  /// Frame / artboard title shown in the crisp top label strip.
  final String title;

  /// Optional secondary metadata label (e.g. dimensions or section tag).
  final String? subtitle;

  /// Optional content placed inside the frame body.
  final Widget? child;

  /// Optional accent tint applied to the header indicator dot, border, and fill.
  final Color? accentColor;

  /// Explicit fill override for the frame surface.
  final Color? fillColor;

  /// Explicit border color override.
  final Color? borderColor;

  /// Highlights the frame hairline border using `theme.primary` when `true`.
  final bool selected;

  /// Draws a dashed hairline border instead of a solid one when `true`.
  final bool dashedBorder;

  /// Inner padding around [child].
  final EdgeInsetsGeometry padding;

  /// Optional custom corner radius (defaults to `BitsTheme.of(context).radiusLg`).
  final double? borderRadius;

  /// Optional widget placed at the right edge of the frame header.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final radius = borderRadius ?? theme.radiusLg;

    final resolvedFill = fillColor ??
        (accentColor != null
            ? accentColor!.withValues(alpha: theme.isDark ? 0.065 : 0.055)
            : theme.surface.withValues(alpha: theme.isDark ? 0.44 : 0.62));

    final resolvedBorder = selected
        ? theme.primary
        : (borderColor ??
            (accentColor != null
                ? accentColor!.withValues(alpha: theme.isDark ? 0.36 : 0.32)
                : theme.borderStrong.withValues(
                    alpha: theme.isDark ? 0.78 : 0.85,
                  )));

    final headerBg = accentColor != null
        ? accentColor!.withValues(alpha: theme.isDark ? 0.10 : 0.08)
        : theme.surfaceElevated.withValues(alpha: theme.isDark ? 0.52 : 0.65);

    final indicatorColor =
        selected ? theme.primary : (accentColor ?? theme.mutedForeground);

    final content = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: ColoredBox(
        color: resolvedFill,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Crisp top artboard / section title strip.
            Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: headerBg,
                border: Border(
                  bottom: BorderSide(
                    color: resolvedBorder.withValues(alpha: 0.7),
                    width: 1.0,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: indicatorColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.1,
                        color: theme.foreground,
                      ),
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: theme.mutedForeground,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                  if (trailing != null) ...[
                    const Spacer(),
                    const SizedBox(width: 8),
                    trailing!,
                  ],
                ],
              ),
            ),

            // Frame body.
            Expanded(
              child: child != null
                  ? Padding(padding: padding, child: child)
                  : const SizedBox.expand(),
            ),
          ],
        ),
      ),
    );

    if (dashedBorder) {
      return CustomPaint(
        foregroundPainter: _DashedRRectBorderPainter(
          color: resolvedBorder,
          radius: radius,
          strokeWidth: selected ? 1.5 : 1.0,
        ),
        child: content,
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: resolvedBorder,
          width: selected ? 1.5 : 1.0,
        ),
      ),
      child: content,
    );
  }
}

class _DashedRRectBorderPainter extends CustomPainter {
  const _DashedRRectBorderPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
  });

  final Color color;
  final double radius;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth * 0.5;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      (size.width - strokeWidth).clamp(0.0, double.infinity),
      (size.height - strokeWidth).clamp(0.0, double.infinity),
    );
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final path = Path()..addRRect(rrect);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    const dashLength = 6.0;
    const gapLength = 4.0;

    for (final ui.PathMetric metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
