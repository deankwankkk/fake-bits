import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Grid of glowing pixel squares that illuminate along the pointer path and
/// smoothly fade and shrink away, inspired by React Bits Pixel Trail.
///
/// Interpolates fast pointer movement so diagonal sweeps never skip cells,
/// supports single-color or vibrant rainbow mode, and idles its [Ticker]
/// automatically once all illuminated cells fade out.
class PixelTrail extends StatefulWidget {
  const PixelTrail({
    super.key,
    this.child,
    this.gridSize = 28.0,
    this.trailDuration = const Duration(milliseconds: 540),
    this.color,
    this.rainbow = false,
    this.rainbowSpeed = 1.0,
    this.gap = 2.0,
    this.borderRadius = 4.0,
    this.glow = true,
    this.showGrid = false,
    this.gridLineColor,
    this.interpolatePath = true,
  }) : assert(gridSize >= 6.0, 'gridSize must be at least 6.0');

  /// Optional subtree wrapped beneath the glowing pixel trail overlay.
  final Widget? child;

  /// Width and height of each grid cell in logical pixels.
  final double gridSize;

  /// Duration each lit pixel takes to fade and shrink away.
  final Duration trailDuration;

  /// Base pixel glow color. Defaults to `BitsTheme.of(context).primary`.
  final Color? color;

  /// When `true`, cycles smooth rainbow hues along the trail.
  final bool rainbow;

  /// Speed multiplier for hue rotation when [rainbow] is enabled.
  final double rainbowSpeed;

  /// Gap spacing in pixels between adjacent squares.
  final double gap;

  /// Corner radius of each illuminated pixel tile.
  final double borderRadius;

  /// Whether to render a soft neon bloom behind active pixels.
  final bool glow;

  /// Whether to draw subtle background grid lines across the area.
  final bool showGrid;

  /// Optional custom color for [showGrid] lines.
  final Color? gridLineColor;

  /// Whether to interpolate intermediate cells during rapid cursor sweeps.
  final bool interpolatePath;

  @override
  State<PixelTrail> createState() => _PixelTrailState();
}

class _ActivePixel {
  _ActivePixel({
    required this.col,
    required this.row,
    required this.bornAt,
    required this.hue,
  });

  final int col;
  final int row;
  Duration bornAt;
  double hue;
}

class _PixelTrailState extends State<PixelTrail>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final Map<int, _ActivePixel> _cells = {};
  Duration _now = Duration.zero;
  double _hue = 265.0;
  Offset? _lastPosition;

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

  int _cellKey(int col, int row) => (row << 20) ^ col;

  void _ensureTicking() {
    if (!_ticker.isActive) {
      _now = Duration.zero;
      _ticker.start();
    }
  }

  void _touchCell(Offset pos) {
    final col = (pos.dx / widget.gridSize).floor();
    final row = (pos.dy / widget.gridSize).floor();
    if (col < 0 || row < 0) return;

    final key = _cellKey(col, row);
    final existing = _cells[key];
    if (existing != null) {
      existing.bornAt = _now;
      existing.hue = _hue;
    } else {
      _cells[key] = _ActivePixel(
        col: col,
        row: row,
        bornAt: _now,
        hue: _hue,
      );
    }
  }

  void _handlePointer(Offset pos) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) return;

    _ensureTicking();
    final prev = _lastPosition;
    _lastPosition = pos;

    if (prev != null && widget.interpolatePath) {
      final delta = pos - prev;
      final dist = delta.distance;
      final step = widget.gridSize * 0.45;
      final steps = (dist / step).ceil().clamp(1, 24);
      for (int i = 1; i <= steps; i++) {
        _hue = (_hue + 3.2 * widget.rainbowSpeed) % 360.0;
        _touchCell(Offset.lerp(prev, pos, i / steps)!);
      }
    } else {
      _hue = (_hue + 5.0 * widget.rainbowSpeed) % 360.0;
      _touchCell(pos);
    }

    setState(() {});
  }

  void _onTick(Duration elapsed) {
    _now = elapsed;
    final maxMicros = widget.trailDuration.inMicroseconds;
    _cells.removeWhere((_, cell) {
      return (elapsed - cell.bornAt).inMicroseconds >= maxMicros;
    });

    if (_cells.isEmpty) {
      _ticker.stop();
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final baseColor = widget.color ?? theme.primary;
    final lineColor = widget.gridLineColor ??
        theme.border.withValues(alpha: theme.isDark ? 0.35 : 0.45);

    return MouseRegion(
      onHover: (e) => _handlePointer(e.localPosition),
      onExit: (_) => _lastPosition = null,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) {
          _lastPosition = null;
          _handlePointer(e.localPosition);
        },
        onPointerMove: (e) => _handlePointer(e.localPosition),
        onPointerUp: (_) => _lastPosition = null,
        onPointerCancel: (_) => _lastPosition = null,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child ?? const SizedBox.expand(),
            if (_cells.isNotEmpty || widget.showGrid)
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: ClipRect(
                      child: CustomPaint(
                        painter: _PixelTrailPainter(
                          cells: _cells.values,
                          now: _now,
                          duration: widget.trailDuration,
                          gridSize: widget.gridSize,
                          gap: widget.gap,
                          borderRadius: widget.borderRadius,
                          color: baseColor,
                          rainbow: widget.rainbow,
                          glow: widget.glow,
                          showGrid: widget.showGrid,
                          gridLineColor: lineColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PixelTrailPainter extends CustomPainter {
  const _PixelTrailPainter({
    required this.cells,
    required this.now,
    required this.duration,
    required this.gridSize,
    required this.gap,
    required this.borderRadius,
    required this.color,
    required this.rainbow,
    required this.glow,
    required this.showGrid,
    required this.gridLineColor,
  });

  final Iterable<_ActivePixel> cells;
  final Duration now;
  final Duration duration;
  final double gridSize;
  final double gap;
  final double borderRadius;
  final Color color;
  final bool rainbow;
  final bool glow;
  final bool showGrid;
  final Color gridLineColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (showGrid) {
      final gridPaint = Paint()
        ..color = gridLineColor
        ..strokeWidth = 0.75;
      for (double x = 0; x <= size.width; x += gridSize) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      }
      for (double y = 0; y <= size.height; y += gridSize) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
    }

    final totalMicros = math.max(1, duration.inMicroseconds);
    final fillPaint = Paint()..style = PaintingStyle.fill;
    final glowPaint = Paint()
      ..style = PaintingStyle.fill
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, gridSize * 0.36);

    final innerMax = math.max(2.0, gridSize - gap);

    for (final cell in cells) {
      final age = ((now - cell.bornAt).inMicroseconds / totalMicros)
          .clamp(0.0, 1.0);
      if (age >= 1.0) continue;

      final life = 1.0 - age;
      final easedOpacity = Curves.easeOutCubic.transform(life);
      final scale = 0.25 + 0.75 * Curves.easeOutQuart.transform(life);

      final cx = cell.col * gridSize + gridSize * 0.5;
      final cy = cell.row * gridSize + gridSize * 0.5;
      final side = innerMax * scale;
      final rect = Rect.fromCenter(
        center: Offset(cx, cy),
        width: side,
        height: side,
      );

      final cellColor = rainbow
          ? HSVColor.fromAHSV(1.0, cell.hue, 0.85, 1.0).toColor()
          : color;

      final rrect = RRect.fromRectAndRadius(
        rect,
        Radius.circular(math.min(borderRadius * scale, side * 0.5)),
      );

      if (glow) {
        glowPaint.color = cellColor.withValues(
          alpha: (easedOpacity * 0.45).clamp(0.0, 1.0),
        );
        canvas.drawRRect(rrect, glowPaint);
      }

      fillPaint.color = cellColor.withValues(
        alpha: (easedOpacity * 0.92).clamp(0.0, 1.0),
      );
      canvas.drawRRect(rrect, fillPaint);

      // Subtle crisp highlight on freshly lit pixels.
      if (life > 0.65) {
        final sparkAlpha = ((life - 0.65) / 0.35) * 0.45;
        fillPaint.color = Colors.white.withValues(alpha: sparkAlpha);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            rect.deflate(side * 0.22),
            Radius.circular(math.max(1.0, borderRadius * 0.4)),
          ),
          fillPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PixelTrailPainter oldDelegate) => true;
}
