import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Descriptor for a single segment inside [RubberSegment].
@immutable
class RubberSegmentItem<T> {
  const RubberSegmentItem({
    required this.value,
    required this.label,
    this.icon,
  });

  /// Logical value represented by this segment.
  final T value;

  /// Display text for this segment.
  final String label;

  /// Optional leading icon.
  final IconData? icon;
}

/// A segmented pill control whose floating thumb stretches horizontally during
/// transit and snaps onto the target tab with rubber spring overshoot.
class RubberSegment<T> extends StatefulWidget {
  const RubberSegment({
    super.key,
    required this.segments,
    required this.selected,
    this.onChanged,
    this.elasticity = 0.75,
    this.height = 40,
    this.padding = const EdgeInsets.all(4),
    this.backgroundColor,
    this.thumbColor,
    this.activeTextColor,
    this.inactiveTextColor,
  });

  /// Ordered list of segment items.
  final List<RubberSegmentItem<T>> segments;

  /// Currently selected value.
  final T selected;

  /// Called when the user selects another segment.
  final ValueChanged<T>? onChanged;

  /// Rubber stretch & overshoot intensity (`0.0` damped to `1.0` very elastic).
  final double elasticity;

  /// Total height of the pill track.
  final double height;

  /// Inner padding around the sliding thumb.
  final EdgeInsets padding;

  /// Optional track background override.
  final Color? backgroundColor;

  /// Optional floating thumb color override.
  final Color? thumbColor;

  /// Optional label color for the selected segment.
  final Color? activeTextColor;

  /// Optional label color for unselected segments.
  final Color? inactiveTextColor;

  @override
  State<RubberSegment<T>> createState() => _RubberSegmentState<T>();
}

class _RubberSegmentState<T> extends State<RubberSegment<T>>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  // Independent leading & trailing edge springs in normalized index space [0..count]
  late double _leftEdge;
  late double _rightEdge;
  double _leftVel = 0.0;
  double _rightVel = 0.0;

  late int _targetIndex;
  int? _hoveredIndex;
  bool _isDragging = false;

  int _indexOf(T value) {
    final idx = widget.segments.indexWhere((s) => s.value == value);
    return idx < 0 ? 0 : idx;
  }

  @override
  void initState() {
    super.initState();
    _targetIndex = _indexOf(widget.selected);
    _leftEdge = _targetIndex.toDouble();
    _rightEdge = (_targetIndex + 1).toDouble();
    _ticker = createTicker(_onTick);
  }

  @override
  void didUpdateWidget(RubberSegment<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextIndex = _indexOf(widget.selected);
    if (nextIndex != _targetIndex ||
        oldWidget.segments.length != widget.segments.length) {
      _targetIndex = nextIndex;
      if (_reduceMotion) {
        _leftEdge = _targetIndex.toDouble();
        _rightEdge = (_targetIndex + 1).toDouble();
        _leftVel = 0.0;
        _rightVel = 0.0;
      } else {
        _ensureTicking();
      }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _ensureTicking() {
    if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? (1.0 / 60.0)
        : ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;

    final targetLeft = _targetIndex.toDouble();
    final targetRight = (_targetIndex + 1).toDouble();

    final e = widget.elasticity.clamp(0.0, 1.0);
    final movingRight = targetLeft > _leftEdge;

    // Leading edge sprints ahead while trailing edge lags behind -> authentic rubber stretch!
    final fastStiffness = 380.0 + e * 140.0;
    final slowStiffness = 200.0 + (1.0 - e) * 140.0;
    final fastDamping = (25.0 - e * 7.5).clamp(14.0, 28.0);
    final slowDamping = (23.0 - e * 6.5).clamp(13.0, 26.0);

    final leftStiff = movingRight ? slowStiffness : fastStiffness;
    final rightStiff = movingRight ? fastStiffness : slowStiffness;
    final leftDamp = movingRight ? slowDamping : fastDamping;
    final rightDamp = movingRight ? fastDamping : slowDamping;

    final leftForce = (targetLeft - _leftEdge) * leftStiff;
    _leftVel =
        (_leftVel + leftForce * dt) * (1.0 - (leftDamp * dt).clamp(0.0, 0.9));
    _leftEdge += _leftVel * dt;

    final rightForce = (targetRight - _rightEdge) * rightStiff;
    _rightVel =
        (_rightVel + rightForce * dt) * (1.0 - (rightDamp * dt).clamp(0.0, 0.9));
    _rightEdge += _rightVel * dt;

    // Prevent edges from ever collapsing below a minimum width
    if (_rightEdge - _leftEdge < 0.65) {
      final mid = (_leftEdge + _rightEdge) * 0.5;
      _leftEdge = mid - 0.325;
      _rightEdge = mid + 0.325;
    }

    final settled = (_leftEdge - targetLeft).abs() < 0.0008 &&
        (_rightEdge - targetRight).abs() < 0.0008 &&
        _leftVel.abs() < 0.003 &&
        _rightVel.abs() < 0.003;

    if (settled) {
      _leftEdge = targetLeft;
      _rightEdge = targetRight;
      _leftVel = 0.0;
      _rightVel = 0.0;
      _ticker.stop();
    }

    setState(() {});
  }

  void _selectIndex(int index) {
    if (index < 0 || index >= widget.segments.length) return;
    _targetIndex = index;
    if (_reduceMotion) {
      setState(() {
        _leftEdge = index.toDouble();
        _rightEdge = (index + 1).toDouble();
      });
    } else {
      _ensureTicking();
    }
    final item = widget.segments[index];
    if (item.value != widget.selected) {
      widget.onChanged?.call(item.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.segments.isEmpty) return const SizedBox.shrink();

    final theme = BitsTheme.of(context);
    final trackBg = widget.backgroundColor ?? theme.surfaceElevated;
    final thumbBg = widget.thumbColor ??
        (theme.isDark ? theme.surfaceHover : theme.surface);
    final activeText = widget.activeTextColor ?? theme.foreground;
    final inactiveText = widget.inactiveTextColor ?? theme.mutedForeground;
    final radius = theme.radiusMd;
    final innerRadius = math.max(4.0, radius - 3.0);

    return Container(
      height: widget.height,
      padding: widget.padding,
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: theme.border, width: 1.0),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = widget.segments.length;
          final totalW = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : count * 92.0;
          final segW = totalW / count;
          final thumbH = constraints.maxHeight;

          final leftPx = (_leftEdge * segW).clamp(-4.0, totalW - segW * 0.5);
          final rightPx =
              (_rightEdge * segW).clamp(leftPx + segW * 0.65, totalW + 4.0);
          final thumbW = (rightPx - leftPx).clamp(segW * 0.65, totalW + 8.0);

          // Subtle vertical squash when thumb is stretched wide in mid-flight
          final stretchRatio = ((thumbW / segW) - 1.0).clamp(0.0, 0.8);
          final squashY = (1.0 - stretchRatio * 0.14 * widget.elasticity)
              .clamp(0.86, 1.0);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (_) => _isDragging = true,
            onHorizontalDragUpdate: (details) {
              if (!_isDragging) return;
              final idx = (details.localPosition.dx / segW)
                  .floor()
                  .clamp(0, count - 1);
              if (idx != _targetIndex) {
                _selectIndex(idx);
              }
            },
            onHorizontalDragEnd: (_) => _isDragging = false,
            onHorizontalDragCancel: () => _isDragging = false,
            child: SizedBox(
              width: totalW,
              height: thumbH,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Rubber sliding thumb pill
                  Positioned(
                    left: leftPx,
                    top: (thumbH * (1.0 - squashY)) * 0.5,
                    width: thumbW,
                    height: thumbH * squashY,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: thumbBg,
                        borderRadius: BorderRadius.circular(innerRadius),
                        border: Border.all(
                          color: theme.isDark
                              ? theme.borderStrong.withValues(alpha: 0.75)
                              : theme.border.withValues(alpha: 0.9),
                          width: 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF000000).withValues(
                              alpha: theme.isDark ? 0.36 : 0.08,
                            ),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Segment buttons
                  Row(
                    children: [
                      for (var i = 0; i < count; i++)
                        Expanded(
                          child: _SegmentSlot<T>(
                            item: widget.segments[i],
                            overlap: _overlapFraction(i),
                            isHovered: _hoveredIndex == i,
                            activeColor: activeText,
                            inactiveColor: inactiveText,
                            onHoverChanged: (hovering) {
                              setState(() {
                                _hoveredIndex = hovering
                                    ? i
                                    : (_hoveredIndex == i ? null : _hoveredIndex);
                              });
                            },
                            onTap: () => _selectIndex(i),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  double _overlapFraction(int index) {
    final segStart = index.toDouble();
    final segEnd = (index + 1).toDouble();
    final overlap =
        math.min(_rightEdge, segEnd) - math.max(_leftEdge, segStart);
    return overlap.clamp(0.0, 1.0);
  }
}

class _SegmentSlot<T> extends StatelessWidget {
  const _SegmentSlot({
    required this.item,
    required this.overlap,
    required this.isHovered,
    required this.activeColor,
    required this.inactiveColor,
    required this.onHoverChanged,
    required this.onTap,
  });

  final RubberSegmentItem<T> item;
  final double overlap;
  final bool isHovered;
  final Color activeColor;
  final Color inactiveColor;
  final ValueChanged<bool> onHoverChanged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = Color.lerp(
      isHovered ? activeColor.withValues(alpha: 0.78) : inactiveColor,
      activeColor,
      overlap,
    )!;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHoverChanged(true),
      onExit: (_) => onHoverChanged(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (item.icon != null) ...[
                  Icon(item.icon, size: 15, color: textColor),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 13,
                      fontWeight: overlap > 0.5
                          ? FontWeight.w600
                          : FontWeight.w500,
                      letterSpacing: -0.1,
                      height: 1.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
