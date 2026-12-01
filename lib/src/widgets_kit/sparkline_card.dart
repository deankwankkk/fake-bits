import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Executive KPI metric micro-widget with label, bold tabular value,
/// trend delta pill, and a smooth custom-painted Bezier sparkline chart
/// featuring an interactive mouse-hover & touch scrub tooltip.
class BitsSparklineCard extends StatefulWidget {
  const BitsSparklineCard({
    super.key,
    this.label = 'Net Revenue',
    this.value = r'$48,290',
    this.delta = '+14.2%',
    this.isPositive,
    this.subtitle,
    this.data = const [
      31.2,
      33.8,
      32.5,
      36.1,
      35.4,
      38.9,
      41.2,
      39.8,
      42.6,
      44.1,
      43.2,
      46.5,
      45.9,
      47.8,
      48.29,
    ],
    this.labels,
    this.valueFormatter,
    this.lineColor,
    this.chartHeight = 76,
    this.width,
  });

  final String label;
  final String value;
  final String delta;
  final bool? isPositive;
  final String? subtitle;
  final List<double> data;
  final List<String>? labels;
  final String Function(double value)? valueFormatter;
  final Color? lineColor;
  final double chartHeight;
  final double? width;

  @override
  State<BitsSparklineCard> createState() => _BitsSparklineCardState();
}

class _BitsSparklineCardState extends State<BitsSparklineCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _revealController;
  int? _hoveredIndex;

  @override
  void initState() {
    super.initState();
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _revealController.value = 1.0;
    } else if (_revealController.status == AnimationStatus.dismissed) {
      _revealController.forward();
    }
  }

  @override
  void dispose() {
    _revealController.dispose();
    super.dispose();
  }

  bool get _resolvedPositive =>
      widget.isPositive ?? !widget.delta.trimLeft().startsWith('-');

  String _formatPoint(double v) {
    if (widget.valueFormatter != null) return widget.valueFormatter!(v);
    if (v.abs() >= 1000) return v.toStringAsFixed(0);
    if (v == v.roundToDouble()) return v.toStringAsFixed(0);
    return v.toStringAsFixed(2);
  }

  String _labelFor(int index) {
    if (widget.labels != null && index < widget.labels!.length) {
      return widget.labels![index];
    }
    return 'Pt ${index + 1}';
  }

  void _updateHover(double dx, double width) {
    if (widget.data.isEmpty || width <= 0) return;
    final count = widget.data.length;
    if (count == 1) {
      if (_hoveredIndex != 0) setState(() => _hoveredIndex = 0);
      return;
    }
    const padX = 6.0;
    final usable = math.max(1.0, width - padX * 2);
    final t = ((dx - padX) / usable).clamp(0.0, 1.0);
    final idx = (t * (count - 1)).round().clamp(0, count - 1);
    if (_hoveredIndex != idx) {
      setState(() => _hoveredIndex = idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final positive = _resolvedPositive;
    final trendColor = positive ? theme.success : theme.destructive;
    final strokeColor = widget.lineColor ?? trendColor;
    final hasData = widget.data.length >= 2;

    return LayoutBuilder(
      builder: (context, constraints) {
        final resolvedWidth = widget.width ??
            (constraints.maxWidth.isFinite ? null : 280.0);
        return Container(
          width: resolvedWidth,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: theme.borderRadiusLg,
            border: Border.all(color: theme.border, width: 1),
          ),
          child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: theme.mutedForeground,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: trendColor.withValues(alpha: 0.12),
                  borderRadius: theme.borderRadiusSm,
                  border: Border.all(
                    color: trendColor.withValues(alpha: 0.26),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      positive
                          ? Icons.north_east_rounded
                          : Icons.south_east_rounded,
                      size: 11,
                      color: trendColor,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      widget.delta,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: trendColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                widget.value,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.9,
                  height: 1.08,
                  color: theme.foreground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (widget.subtitle != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.mutedForeground,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          if (hasData)
            Flexible(
              fit: FlexFit.loose,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final chartWidth = constraints.maxWidth;
                  final effectiveChartHeight = constraints.maxHeight.isFinite
                      ? math.min(widget.chartHeight, constraints.maxHeight)
                      : widget.chartHeight;
                  final activeIdx = _hoveredIndex;
                  final activeValue =
                      activeIdx != null ? widget.data[activeIdx] : null;
                  final count = widget.data.length;
                  const padX = 6.0;
                  final activeX = activeIdx != null
                      ? padX +
                          (activeIdx / (count - 1)) *
                              math.max(1.0, chartWidth - padX * 2)
                      : 0.0;

                  return MouseRegion(
                    cursor: SystemMouseCursors.precise,
                    onHover: (e) => _updateHover(e.localPosition.dx, chartWidth),
                    onExit: (_) {
                      if (_hoveredIndex != null) {
                        setState(() => _hoveredIndex = null);
                      }
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (d) =>
                          _updateHover(d.localPosition.dx, chartWidth),
                      onHorizontalDragUpdate: (d) =>
                          _updateHover(d.localPosition.dx, chartWidth),
                      onHorizontalDragEnd: (_) {
                        if (_hoveredIndex != null) {
                          setState(() => _hoveredIndex = null);
                        }
                      },
                      child: SizedBox(
                        height: math.max(24.0, effectiveChartHeight),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: AnimatedBuilder(
                              animation: _revealController,
                              builder: (context, _) {
                                final progress = Curves.easeOutCubic
                                    .transform(_revealController.value);
                                return CustomPaint(
                                  painter: _BezierSparklinePainter(
                                    data: widget.data,
                                    lineColor: strokeColor,
                                    gridColor: theme.border,
                                    dotRingColor: theme.surface,
                                    hoveredIndex: _hoveredIndex,
                                    revealProgress: progress,
                                  ),
                                );
                              },
                            ),
                          ),
                          if (activeIdx != null && activeValue != null)
                            _PositionedScrubTooltip(
                              anchorX: activeX,
                              maxWidth: chartWidth,
                              label: _labelFor(activeIdx),
                              value: _formatPoint(activeValue),
                              theme: theme,
                            ),
                        ],
                      ),
                    ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
        );
      },
    );
  }
}

class _PositionedScrubTooltip extends StatelessWidget {
  const _PositionedScrubTooltip({
    required this.anchorX,
    required this.maxWidth,
    required this.label,
    required this.value,
    required this.theme,
  });

  final double anchorX;
  final double maxWidth;
  final String label;
  final String value;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    const estimatedWidth = 104.0;
    final left = (anchorX - estimatedWidth / 2)
        .clamp(0.0, math.max(0.0, maxWidth - estimatedWidth))
        .toDouble();

    return Positioned(
      left: left,
      top: -6,
      child: IgnorePointer(
        child: Container(
          constraints: const BoxConstraints(minWidth: 74),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: theme.surfaceElevated,
            borderRadius: theme.borderRadiusSm,
            border: Border.all(color: theme.borderStrong, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: theme.mutedForeground,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: theme.foreground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BezierSparklinePainter extends CustomPainter {
  const _BezierSparklinePainter({
    required this.data,
    required this.lineColor,
    required this.gridColor,
    required this.dotRingColor,
    required this.hoveredIndex,
    required this.revealProgress,
  });

  final List<double> data;
  final Color lineColor;
  final Color gridColor;
  final Color dotRingColor;
  final int? hoveredIndex;
  final double revealProgress;

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2 || size.width <= 0 || size.height <= 0) return;

    const padX = 6.0;
    const padTop = 22.0;
    const padBottom = 6.0;
    final chartW = math.max(1.0, size.width - padX * 2);
    final chartH = math.max(1.0, size.height - padTop - padBottom);

    double minVal = data.first;
    double maxVal = data.first;
    for (final v in data) {
      if (v < minVal) minVal = v;
      if (v > maxVal) maxVal = v;
    }
    final range = (maxVal - minVal).abs() < 1e-6 ? 1.0 : (maxVal - minVal);

    // Subtle baseline hairline.
    canvas.drawLine(
      Offset(padX, size.height - padBottom),
      Offset(size.width - padX, size.height - padBottom),
      Paint()
        ..color = gridColor.withValues(alpha: 0.65)
        ..strokeWidth = 1.0,
    );

    final points = List<Offset>.generate(data.length, (i) {
      final t = i / (data.length - 1);
      final normalized = (data[i] - minVal) / range;
      return Offset(
        padX + t * chartW,
        padTop + (1.0 - normalized) * chartH,
      );
    });

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final p0 = i > 0 ? points[i - 1] : points[i];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = i + 2 < points.length ? points[i + 2] : p2;

      final cp1 = Offset(
        p1.dx + (p2.dx - p0.dx) / 6.0,
        (p1.dy + (p2.dy - p0.dy) / 6.0).clamp(padTop - 4, size.height - padBottom),
      );
      final cp2 = Offset(
        p2.dx - (p3.dx - p1.dx) / 6.0,
        (p2.dy - (p3.dy - p1.dy) / 6.0).clamp(padTop - 4, size.height - padBottom),
      );
      linePath.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, p2.dx, p2.dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, size.height - padBottom)
      ..lineTo(points.first.dx, size.height - padBottom)
      ..close();

    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(0, 0, size.width * revealProgress.clamp(0.0, 1.0), size.height),
    );

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lineColor.withValues(alpha: 0.16),
            lineColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, padTop, size.width, chartH + padBottom)),
    );

    canvas.drawPath(
      linePath,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.restore();

    // Hover crosshair & precision point indicator.
    if (hoveredIndex != null &&
        hoveredIndex! >= 0 &&
        hoveredIndex! < points.length) {
      final pt = points[hoveredIndex!];
      canvas.drawLine(
        Offset(pt.dx, padTop - 2),
        Offset(pt.dx, size.height - padBottom),
        Paint()
          ..color = lineColor.withValues(alpha: 0.35)
          ..strokeWidth = 1.0,
      );
      canvas.drawCircle(
        pt,
        6.0,
        Paint()..color = lineColor.withValues(alpha: 0.18),
      );
      canvas.drawCircle(pt, 4.0, Paint()..color = dotRingColor);
      canvas.drawCircle(pt, 2.8, Paint()..color = lineColor);
    } else if (revealProgress > 0.96) {
      final last = points.last;
      canvas.drawCircle(last, 3.8, Paint()..color = dotRingColor);
      canvas.drawCircle(last, 2.5, Paint()..color = lineColor);
    }
  }

  @override
  bool shouldRepaint(_BezierSparklinePainter oldDelegate) {
    return oldDelegate.data != data ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.hoveredIndex != hoveredIndex ||
        oldDelegate.revealProgress != revealProgress;
  }
}
