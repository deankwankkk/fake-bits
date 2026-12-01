import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Descriptor for an item inside [InteractiveDock].
class DockItem {
  const DockItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
    this.accentColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isActive;
  final Color? accentColor;
}

/// A macOS-style spring magnification dock driven by live cursor distance,
/// inspired by React Bits Dock.
class InteractiveDock extends StatefulWidget {
  const InteractiveDock({
    super.key,
    required this.items,
    this.baseItemSize = 48.0,
    this.magnification = 74.0,
    this.distance = 140.0,
    this.itemSpacing = 12.0,
    this.backgroundColor = const Color(0xCC0D0A18),
    this.borderColor = const Color(0x28FFFFFF),
    this.itemBackgroundColor = const Color(0xFF19152A),
  });

  final List<DockItem> items;
  final double baseItemSize;
  final double magnification;
  final double distance;
  final double itemSpacing;
  final Color backgroundColor;
  final Color borderColor;
  final Color itemBackgroundColor;

  @override
  State<InteractiveDock> createState() => _InteractiveDockState();
}

class _InteractiveDockState extends State<InteractiveDock>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double? _mouseX;
  int? _hoveredIndex;
  late List<double> _sizes;
  late List<double> _velocities;
  Duration? _lastTick;

  @override
  void initState() {
    super.initState();
    _sizes = List.filled(widget.items.length, widget.baseItemSize);
    _velocities = List.filled(widget.items.length, 0.0);
    _ticker = createTicker(_onTick);
  }

  @override
  void didUpdateWidget(InteractiveDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _sizes = List.filled(widget.items.length, widget.baseItemSize);
      _velocities = List.filled(widget.items.length, 0.0);
    } else if (oldWidget.baseItemSize != widget.baseItemSize) {
      _ensureTicking();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _ensureTicking() {
    if (!_ticker.isActive) {
      _lastTick = null;
      _ticker.start();
    }
  }

  double _targetSizeForIndex(int index) {
    if (_mouseX == null) return widget.baseItemSize;
    // Compute item center along the dock horizontal axis (padding = 14)
    double cursor = 14.0;
    for (int i = 0; i < index; i++) {
      cursor += _sizes[i] + widget.itemSpacing;
    }
    final center = cursor + _sizes[index] * 0.5;
    final dist = (_mouseX! - center).abs();
    if (dist >= widget.distance) return widget.baseItemSize;

    // Smooth cosine bell magnification curve
    final t = 0.5 * (1.0 + math.cos(math.pi * dist / widget.distance));
    return widget.baseItemSize + (widget.magnification - widget.baseItemSize) * t;
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == null
        ? 1 / 60.0
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;

    const stiffness = 260.0;
    const damping = 22.0;
    bool anyMoving = false;

    for (int i = 0; i < _sizes.length; i++) {
      final target = _targetSizeForIndex(i);
      final diff = target - _sizes[i];
      final acc = diff * stiffness - _velocities[i] * damping;
      _velocities[i] += acc * dt;
      _sizes[i] = (_sizes[i] + _velocities[i] * dt)
          .clamp(widget.baseItemSize * 0.85, widget.magnification * 1.15);
      if (diff.abs() > 0.1 || _velocities[i].abs() > 0.1) {
        anyMoving = true;
      }
    }

    if (!anyMoving && _mouseX == null) {
      for (int i = 0; i < _sizes.length; i++) {
        _sizes[i] = widget.baseItemSize;
        _velocities[i] = 0.0;
      }
      _ticker.stop();
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onHover: (e) {
        _mouseX = e.localPosition.dx;
        _ensureTicking();
      },
      onExit: (_) {
        _mouseX = null;
        _hoveredIndex = null;
        _ensureTicking();
      },
      child: Container(
        height: widget.baseItemSize + 24,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: widget.borderColor),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 28,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (int i = 0; i < widget.items.length; i++) ...[
              if (i > 0) SizedBox(width: widget.itemSpacing),
              _buildItem(i, widget.items[i]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildItem(int index, DockItem item) {
    final size = _sizes[index];
    final hovered = _hoveredIndex == index;
    final lift = (size - widget.baseItemSize) * 0.35;
    final accent = item.accentColor ?? const Color(0xFF9F7AEA);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hoveredIndex = index),
      onExit: (_) {
        if (_hoveredIndex == index) setState(() => _hoveredIndex = null);
      },
      child: GestureDetector(
        onTap: item.onTap,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            if (hovered)
              Positioned(
                bottom: size + lift + 14,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF171327),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0x33FFFFFF)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x55000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      item.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            Transform.translate(
              offset: Offset(0, -lift),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: hovered
                      ? Color.lerp(widget.itemBackgroundColor, accent, 0.25)
                      : widget.itemBackgroundColor,
                  borderRadius: BorderRadius.circular(size * 0.28),
                  border: Border.all(
                    color: hovered || item.isActive
                        ? accent.withValues(alpha: 0.75)
                        : const Color(0x26FFFFFF),
                    width: 1.1,
                  ),
                  boxShadow: hovered
                      ? [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.35),
                            blurRadius: 16,
                            spreadRadius: -2,
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  item.icon,
                  size: size * 0.46,
                  color: hovered || item.isActive
                      ? Colors.white
                      : const Color(0xCCFFFFFF),
                ),
              ),
            ),
            if (item.isActive)
              Positioned(
                bottom: -6,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
