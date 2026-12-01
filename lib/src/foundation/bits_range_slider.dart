import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Dual-thumb range slider with smooth drag clamping and live floating value bubbles.
class BitsRangeSlider extends StatefulWidget {
  const BitsRangeSlider({
    super.key,
    required this.values,
    required this.onChanged,
    this.min = 0.0,
    this.max = 100.0,
    this.divisions,
    this.labelBuilder,
    this.trackHeight = 5.0,
  }) : assert(max > min, 'max must be greater than min.');

  final RangeValues values;
  final ValueChanged<RangeValues>? onChanged;
  final double min;
  final double max;
  final int? divisions;
  final String Function(double value)? labelBuilder;
  final double trackHeight;

  @override
  State<BitsRangeSlider> createState() => _BitsRangeSliderState();
}

class _BitsRangeSliderState extends State<BitsRangeSlider> {
  int? _activeThumb; // 0 = start, 1 = end
  bool _hovered = false;

  bool get _enabled => widget.onChanged != null;

  double _quantize(double raw) {
    final clamped = raw.clamp(widget.min, widget.max);
    if (widget.divisions == null || widget.divisions! <= 0) return clamped;
    final step = (widget.max - widget.min) / widget.divisions!;
    return (((clamped - widget.min) / step).round() * step + widget.min)
        .clamp(widget.min, widget.max);
  }

  double _norm(double v) =>
      ((v - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0);

  String _label(double v) {
    if (widget.labelBuilder != null) return widget.labelBuilder!(v);
    return (widget.max - widget.min) >= 10
        ? v.round().toString()
        : v.toStringAsFixed(2);
  }

  void _updateThumb(int thumbIndex, double localX, double trackWidth) {
    if (!_enabled || trackWidth <= 0) return;
    final t = (localX / trackWidth).clamp(0.0, 1.0);
    final raw = _quantize(widget.min + t * (widget.max - widget.min));
    if (thumbIndex == 0) {
      final start = math.min(raw, widget.values.end);
      if (start != widget.values.start) {
        widget.onChanged!(RangeValues(start, widget.values.end));
      }
    } else {
      final end = math.max(raw, widget.values.start);
      if (end != widget.values.end) {
        widget.onChanged!(RangeValues(widget.values.start, end));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    const thumbRadius = 9.0;

    return MouseRegion(
      cursor: _enabled
          ? (_activeThumb != null
              ? SystemMouseCursors.grabbing
              : SystemMouseCursors.grab)
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final trackWidth =
              math.max(1.0, constraints.maxWidth - thumbRadius * 2);
          final startX = thumbRadius + _norm(widget.values.start) * trackWidth;
          final endX = thumbRadius + _norm(widget.values.end) * trackWidth;
          final showTooltips = _hovered || _activeThumb != null;

          int pickThumb(double dx) {
            final d0 = (dx - startX).abs();
            final d1 = (dx - endX).abs();
            return d0 <= d1 ? 0 : 1;
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: _enabled
                ? (d) {
                    final idx = pickThumb(d.localPosition.dx);
                    _updateThumb(idx, d.localPosition.dx - thumbRadius, trackWidth);
                  }
                : null,
            onHorizontalDragStart: _enabled
                ? (d) {
                    final idx = pickThumb(d.localPosition.dx);
                    setState(() => _activeThumb = idx);
                    _updateThumb(idx, d.localPosition.dx - thumbRadius, trackWidth);
                  }
                : null,
            onHorizontalDragUpdate: _enabled
                ? (d) {
                    final idx = _activeThumb ?? pickThumb(d.localPosition.dx);
                    _updateThumb(idx, d.localPosition.dx - thumbRadius, trackWidth);
                  }
                : null,
            onHorizontalDragEnd: _enabled
                ? (_) => setState(() => _activeThumb = null)
                : null,
            onHorizontalDragCancel: _enabled
                ? () => setState(() => _activeThumb = null)
                : null,
            child: SizedBox(
              height: 46,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerLeft,
                children: [
                  Positioned(
                    left: thumbRadius,
                    right: thumbRadius,
                    child: Container(
                      height: widget.trackHeight,
                      decoration: BoxDecoration(
                        color: theme.secondary,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: theme.border),
                      ),
                    ),
                  ),
                  Positioned(
                    left: startX,
                    width: math.max(0.0, endX - startX),
                    child: Container(
                      height: widget.trackHeight,
                      decoration: BoxDecoration(
                        color: theme.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  _buildThumb(theme, startX, _label(widget.values.start),
                      showTooltips, _activeThumb == 0, thumbRadius),
                  _buildThumb(theme, endX, _label(widget.values.end),
                      showTooltips, _activeThumb == 1, thumbRadius),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildThumb(
    BitsThemeData theme,
    double centerX,
    String text,
    bool showTooltip,
    bool isDragging,
    double radius,
  ) {
    return Positioned(
      left: centerX - radius,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (showTooltip)
            Positioned(
              bottom: radius * 2 + 8,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.foreground,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: theme.background,
                  ),
                ),
              ),
            ),
          AnimatedScale(
            scale: isDragging ? 1.15 : 1.0,
            duration: const Duration(milliseconds: 120),
            child: Container(
              width: radius * 2,
              height: radius * 2,
              decoration: BoxDecoration(
                color: theme.surface,
                shape: BoxShape.circle,
                border: Border.all(color: theme.primary, width: 2.2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
