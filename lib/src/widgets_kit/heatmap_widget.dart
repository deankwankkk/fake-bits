import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// GitHub-style activity contribution heatmap grid (default 16 weeks × 7 days)
/// with theme-tinted intensity levels and crisp hover readout/tooltip.
class BitsHeatmapWidget extends StatefulWidget {
  const BitsHeatmapWidget({
    super.key,
    this.title = 'Activity',
    this.subtitle,
    this.weeks = 16,
    this.values,
    this.labels,
    this.unitLabel = 'contributions',
    this.baseColor,
    this.showLegend = true,
    this.onCellTap,
    this.width,
  }) : assert(weeks > 0, 'weeks must be positive');

  final String title;
  final String? subtitle;
  final int weeks;
  final List<int>? values;
  final List<String>? labels;
  final String unitLabel;
  final Color? baseColor;
  final bool showLegend;
  final void Function(int index, int value)? onCellTap;
  final double? width;

  @override
  State<BitsHeatmapWidget> createState() => _BitsHeatmapWidgetState();
}

class _BitsHeatmapWidgetState extends State<BitsHeatmapWidget> {
  int? _hoveredIndex;

  List<int> _resolvedValues() {
    final total = widget.weeks * 7;
    if (widget.values != null && widget.values!.isNotEmpty) {
      return List<int>.generate(
        total,
        (i) => i < widget.values!.length ? math.max(0, widget.values![i]) : 0,
      );
    }
    // Deterministic realistic studio commit cadence.
    return List<int>.generate(total, (i) {
      final week = i ~/ 7;
      final day = i % 7;
      final weekendDip = (day == 0 || day == 6) ? 0.45 : 1.0;
      final wave = (math.sin(i * 0.55) + math.cos(week * 0.9 - day * 0.7) + 2) / 4;
      final burst = ((i * 37 + 13) % 19 == 0) ? 7 : 0;
      final raw = ((wave * 9 + burst) * weekendDip).round();
      return (i * 17 + 5) % 11 == 0 ? 0 : raw.clamp(0, 14);
    });
  }

  String _labelForCell(int index, int total) {
    if (widget.labels != null && index < widget.labels!.length) {
      return widget.labels![index];
    }
    final daysAgo = (total - 1) - index;
    final dt = DateTime.now().subtract(Duration(days: daysAgo));
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}';
  }

  Color _resolveBaseColor(BitsThemeData theme) {
    if (widget.baseColor != null) return widget.baseColor!;
    return switch (theme.preset) {
      BitsColorPreset.industrial => theme.primary,
      BitsColorPreset.swissPaper => theme.accent,
      BitsColorPreset.appleGlass => theme.success,
      BitsColorPreset.linear => theme.primary,
      BitsColorPreset.vercel => theme.success,
    };
  }

  Color _cellColor(int level, Color base, BitsThemeData theme) {
    return switch (level) {
      0 => theme.surfaceElevated,
      1 => base.withValues(alpha: theme.isDark ? 0.28 : 0.22),
      2 => base.withValues(alpha: theme.isDark ? 0.52 : 0.46),
      3 => base.withValues(alpha: theme.isDark ? 0.76 : 0.72),
      _ => base,
    };
  }

  int _levelForValue(int value, int maxVal) {
    if (value <= 0 || maxVal <= 0) return 0;
    final ratio = value / maxVal;
    if (ratio <= 0.25) return 1;
    if (ratio <= 0.50) return 2;
    if (ratio <= 0.75) return 3;
    return 4;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final base = _resolveBaseColor(theme);
    final values = _resolvedValues();
    final totalCells = values.length;
    final sum = values.fold<int>(0, (acc, v) => acc + v);
    final maxVal = values.fold<int>(0, math.max);
    final hovered = _hoveredIndex;

    final headerDetail = hovered != null
        ? '${values[hovered]} ${widget.unitLabel} · ${_labelForCell(hovered, totalCells)}'
        : (widget.subtitle ?? '$sum ${widget.unitLabel}');

    return LayoutBuilder(
      builder: (context, constraints) {
        final resolvedWidth = widget.width ??
            (constraints.maxWidth.isFinite ? null : 420.0);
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
              Text(
                widget.title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.1,
                  color: theme.foreground,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  headerDetail,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight:
                        hovered != null ? FontWeight.w600 : FontWeight.w500,
                    color: hovered != null
                        ? theme.foreground
                        : theme.mutedForeground,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 3.0;
              final availableW = constraints.maxWidth;
              final cellSize = ((availableW - gap * (widget.weeks - 1)) /
                      widget.weeks)
                  .clamp(6.0, 16.0);
              final gridW =
                  cellSize * widget.weeks + gap * (widget.weeks - 1);
              final gridH = cellSize * 7 + gap * 6;
              final cellRadius = math.min(3.0, math.max(1.5, theme.radiusSm * 0.35));

              return Center(
                child: SizedBox(
                  width: gridW,
                  height: gridH,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(widget.weeks, (w) {
                          return Padding(
                            padding: EdgeInsets.only(
                              right: w < widget.weeks - 1 ? gap : 0,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(7, (d) {
                                final idx = w * 7 + d;
                                final val = values[idx];
                                final lvl = _levelForValue(val, maxVal);
                                final isHovered = hovered == idx;

                                return Padding(
                                  padding: EdgeInsets.only(
                                    bottom: d < 6 ? gap : 0,
                                  ),
                                  child: MouseRegion(
                                    cursor: widget.onCellTap != null
                                        ? SystemMouseCursors.click
                                        : SystemMouseCursors.basic,
                                    onEnter: (_) =>
                                        setState(() => _hoveredIndex = idx),
                                    onExit: (_) => setState(() {
                                      if (_hoveredIndex == idx) {
                                        _hoveredIndex = null;
                                      }
                                    }),
                                    child: GestureDetector(
                                      onTap: widget.onCellTap != null
                                          ? () => widget.onCellTap!(idx, val)
                                          : null,
                                      child: Container(
                                        width: cellSize,
                                        height: cellSize,
                                        decoration: BoxDecoration(
                                          color: _cellColor(lvl, base, theme),
                                          borderRadius:
                                              BorderRadius.circular(cellRadius),
                                          border: Border.all(
                                            color: isHovered
                                                ? theme.foreground
                                                : (lvl == 0
                                                    ? theme.border
                                                    : Colors.transparent),
                                            width: isHovered ? 1.25 : 0.75,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          );
                        }),
                      ),
                      if (hovered != null)
                        _HeatmapCellTooltip(
                          weekIndex: hovered ~/ 7,
                          dayIndex: hovered % 7,
                          cellSize: cellSize,
                          gap: gap,
                          gridWidth: gridW,
                          value: values[hovered],
                          label: _labelForCell(hovered, totalCells),
                          unitLabel: widget.unitLabel,
                          theme: theme,
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (widget.showLegend) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Last ${widget.weeks} weeks',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: theme.mutedForeground,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Less',
                      style: TextStyle(
                        fontSize: 10,
                        color: theme.mutedForeground,
                      ),
                    ),
                    const SizedBox(width: 6),
                    for (int lvl = 0; lvl <= 4; lvl++) ...[
                      if (lvl > 0) const SizedBox(width: 3),
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: _cellColor(lvl, base, theme),
                          borderRadius: BorderRadius.circular(2),
                          border: lvl == 0
                              ? Border.all(color: theme.border, width: 0.75)
                              : null,
                        ),
                      ),
                    ],
                    const SizedBox(width: 6),
                    Text(
                      'More',
                      style: TextStyle(
                        fontSize: 10,
                        color: theme.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
        );
      },
    );
  }
}

class _HeatmapCellTooltip extends StatelessWidget {
  const _HeatmapCellTooltip({
    required this.weekIndex,
    required this.dayIndex,
    required this.cellSize,
    required this.gap,
    required this.gridWidth,
    required this.value,
    required this.label,
    required this.unitLabel,
    required this.theme,
  });

  final int weekIndex;
  final int dayIndex;
  final double cellSize;
  final double gap;
  final double gridWidth;
  final int value;
  final String label;
  final String unitLabel;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    final cellCenterX = weekIndex * (cellSize + gap) + cellSize / 2;
    final cellTopY = dayIndex * (cellSize + gap);
    const estimatedW = 132.0;
    final left = (cellCenterX - estimatedW / 2)
        .clamp(0.0, math.max(0.0, gridWidth - estimatedW))
        .toDouble();
    final placeBelow = dayIndex < 2;
    final top = placeBelow ? (cellTopY + cellSize + 6) : (cellTopY - 30);

    return Positioned(
      left: left,
      top: top,
      child: IgnorePointer(
        child: Container(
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
                '$value',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: theme.foreground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '$unitLabel · $label',
                style: TextStyle(
                  fontSize: 10,
                  color: theme.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
