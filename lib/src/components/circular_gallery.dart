import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Data model for a single card in [CircularGallery].
@immutable
class CircularGalleryItem {
  const CircularGalleryItem({
    required this.title,
    this.subtitle,
    this.child,
    this.gradient,
    this.accentColor,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final Widget? child;
  final Gradient? gradient;
  final Color? accentColor;
  final IconData? icon;
}

/// Interactive horizontal/curved carousel with bend curvature, mouse drag &
/// scroll wheel scrubbing, momentum decay, and 3D card tilt along the arc.
class CircularGallery extends StatefulWidget {
  const CircularGallery({
    super.key,
    required this.items,
    this.bend = 3.0,
    this.itemWidth = 210,
    this.itemHeight = 250,
    this.gap = 36,
    this.height = 360,
    this.scrollSpeed = 1.6,
    this.scrollEase = 0.08,
    this.borderRadius,
    this.textColor,
    this.onItemTap,
  });

  /// Items arranged seamlessly around the infinite curved gallery.
  final List<CircularGalleryItem> items;

  /// Arc curvature intensity. Positive bends upward, negative bends downward,
  /// zero produces a flat horizontal carousel.
  final double bend;

  /// Width of each gallery card.
  final double itemWidth;

  /// Height of each gallery card.
  final double itemHeight;

  /// Spacing between adjacent cards along the track.
  final double gap;

  /// Total height of the gallery viewport.
  final double height;

  /// Multiplier for wheel and drag scrubbing sensitivity.
  final double scrollSpeed;

  /// Exponential damping factor for smooth inertia easing (0.02..0.25).
  final double scrollEase;

  /// Corner radius for each card.
  final BorderRadius? borderRadius;

  /// Optional label text color override.
  final Color? textColor;

  /// Invoked when a gallery item is tapped.
  final ValueChanged<int>? onItemTap;

  @override
  State<CircularGallery> createState() => _CircularGalleryState();
}

class _CircularGalleryState extends State<CircularGallery>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _currentScroll = 0.0;
  double _targetScroll = 0.0;
  double _velocity = 0.0;
  bool _isDragging = false;
  Duration _lastTick = Duration.zero;

  double get _stride => widget.itemWidth + widget.gap;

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
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reducedMotion) {
      setState(() {
        _currentScroll = _targetScroll;
        _velocity = 0;
      });
      return;
    }
    if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 1 / 60
        : ((elapsed - _lastTick).inMicroseconds / 1000000.0).clamp(0.001, 0.05);
    _lastTick = elapsed;

    if (!_isDragging && _velocity.abs() > 0.5) {
      _targetScroll += _velocity * dt;
      _velocity *= math.pow(0.06, dt).toDouble();
      if (_velocity.abs() < 1.0) {
        _velocity = 0;
      }
    }

    final ease = 1.0 - math.pow(1.0 - widget.scrollEase.clamp(0.02, 0.35), dt * 60);
    final diff = _targetScroll - _currentScroll;
    _currentScroll += diff * ease;

    if (!_isDragging && diff.abs() < 0.05 && _velocity.abs() < 0.5) {
      _currentScroll = _targetScroll;
      _ticker.stop();
    }

    if (mounted) {
      setState(() {});
    }
  }

  void _handlePointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      final delta = event.scrollDelta.dy.abs() > event.scrollDelta.dx.abs()
          ? event.scrollDelta.dy
          : event.scrollDelta.dx;
      _targetScroll += delta * 0.65 * widget.scrollSpeed;
      _ensureTicking();
    }
  }

  void _handleDragStart(DragStartDetails details) {
    _isDragging = true;
    _velocity = 0;
    _ensureTicking();
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    _targetScroll -= details.delta.dx * widget.scrollSpeed;
    _ensureTicking();
  }

  void _handleDragEnd(DragEndDetails details) {
    _isDragging = false;
    _velocity = -details.velocity.pixelsPerSecond.dx * 0.55 * widget.scrollSpeed;
    _ensureTicking();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final radius = widget.borderRadius ?? theme.borderRadiusLg;
    final labelColor = widget.textColor ?? theme.foreground;

    if (widget.items.isEmpty) {
      return SizedBox(height: widget.height);
    }

    return Listener(
      onPointerSignal: _handlePointerSignal,
      child: MouseRegion(
        cursor: _isDragging
            ? SystemMouseCursors.grabbing
            : SystemMouseCursors.grab,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: _handleDragStart,
          onHorizontalDragUpdate: _handleDragUpdate,
          onHorizontalDragEnd: _handleDragEnd,
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: ClipRect(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final viewportW = constraints.maxWidth;
                  final count = widget.items.length;
                  final trackLength = count * _stride;
                  final halfViewport = viewportW * 0.5;
                  final visibleHalfSpan = halfViewport + _stride * 1.4;
                  final bendAbs = widget.bend.abs();
                  final arcRadius = bendAbs < 0.01
                      ? double.infinity
                      : (halfViewport * halfViewport +
                              math.pow(bendAbs * 36.0, 2)) /
                          (2.0 * bendAbs * 36.0);

                  // Determine visible wrapped copies around current center.
                  final centerIndex = (_currentScroll / _stride).round();
                  final halfItems = (visibleHalfSpan / _stride).ceil() + 1;
                  final entries = <_GallerySlot>[];

                  for (var virtualIdx = centerIndex - halfItems;
                      virtualIdx <= centerIndex + halfItems;
                      virtualIdx++) {
                    final rawX = virtualIdx * _stride - _currentScroll;
                    if (rawX.abs() > visibleHalfSpan) continue;
                    final itemIndex =
                        ((virtualIdx % count) + count) % count;

                    double arcY = 0;
                    double arcRot = 0;
                    if (arcRadius.isFinite) {
                      final clampedX =
                          rawX.clamp(-arcRadius * 0.92, arcRadius * 0.92);
                      final sagitta = arcRadius -
                          math.sqrt(
                            math.max(0.0, arcRadius * arcRadius - clampedX * clampedX),
                          );
                      final sign = widget.bend >= 0 ? 1.0 : -1.0;
                      arcY = sign * sagitta;
                      arcRot = sign * math.asin(clampedX / arcRadius);
                    }

                    final normalizedX =
                        (rawX / math.max(1.0, halfViewport)).clamp(-1.5, 1.5);
                    final tiltY = -normalizedX * 0.24;
                    final scale =
                        (1.0 - normalizedX.abs() * 0.12).clamp(0.76, 1.04);
                    final depthOrder = -rawX.abs();

                    entries.add(
                      _GallerySlot(
                        virtualIndex: virtualIdx,
                        itemIndex: itemIndex,
                        x: rawX,
                        y: arcY,
                        rotZ: arcRot,
                        tiltY: tiltY,
                        scale: scale,
                        depthOrder: depthOrder,
                        trackLength: trackLength,
                      ),
                    );
                  }

                  entries.sort((a, b) => a.depthOrder.compareTo(b.depthOrder));

                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      for (final slot in entries)
                        _buildGalleryCard(
                          slot: slot,
                          item: widget.items[slot.itemIndex],
                          theme: theme,
                          radius: radius,
                          labelColor: labelColor,
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGalleryCard({
    required _GallerySlot slot,
    required CircularGalleryItem item,
    required BitsThemeData theme,
    required BorderRadius radius,
    required Color labelColor,
  }) {
    final accent = item.accentColor ?? theme.primary;
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0012)
      ..multiply(Matrix4.translationValues(slot.x, slot.y - 10, 0))
      ..multiply(Matrix4.rotationZ(slot.rotZ))
      ..multiply(Matrix4.rotationY(slot.tiltY))
      ..multiply(Matrix4.diagonal3Values(slot.scale, slot.scale, 1));

    return Transform(
      alignment: Alignment.center,
      transform: matrix,
      child: GestureDetector(
        onTap: () => widget.onItemTap?.call(slot.itemIndex),
        child: SizedBox(
          width: widget.itemWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: widget.itemWidth,
                height: widget.itemHeight,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: item.gradient ??
                      LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          accent.withValues(alpha: theme.isDark ? 0.38 : 0.25),
                          theme.surfaceElevated,
                        ],
                      ),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.45),
                    width: 1.2,
                  ),
                  boxShadow: theme.floatingShadow,
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: item.child ??
                      Stack(
                        fit: StackFit.expand,
                        children: [
                          Positioned(
                            right: -24,
                            top: -24,
                            child: Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: accent.withValues(alpha: 0.22),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (item.icon != null) ...[
                                  Icon(item.icon, color: accent, size: 32),
                                  const SizedBox(height: 12),
                                ],
                                Text(
                                  item.title,
                                  style: TextStyle(
                                    color: theme.foreground,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (item.subtitle != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    item.subtitle!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: theme.mutedForeground,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: labelColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GallerySlot {
  const _GallerySlot({
    required this.virtualIndex,
    required this.itemIndex,
    required this.x,
    required this.y,
    required this.rotZ,
    required this.tiltY,
    required this.scale,
    required this.depthOrder,
    required this.trackLength,
  });

  final int virtualIndex;
  final int itemIndex;
  final double x;
  final double y;
  final double rotZ;
  final double tiltY;
  final double scale;
  final double depthOrder;
  final double trackLength;
}
