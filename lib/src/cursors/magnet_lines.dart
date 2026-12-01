import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Responsive grid of vector needles that smoothly rotate in real time to point
/// directly toward the live cursor position, inspired by React Bits Magnet Lines.
///
/// Handles shortest-angle wrapping so needles never spin backward across the
/// `-pi / pi` boundary, highlights needles near the pointer, relaxes smoothly
/// to [baseAngle] on pointer exit, and stops its [Ticker] once settled.
class MagnetLines extends StatefulWidget {
  const MagnetLines({
    super.key,
    this.rows = 9,
    this.columns = 9,
    this.lineColor,
    this.activeColor,
    this.lineWidth = 2.5,
    this.lineHeight = 24.0,
    this.baseAngle = -10.0,
    this.influenceRadius = 240.0,
    this.smoothing = 0.2,
    this.padding = const EdgeInsets.all(16.0),
    this.roundedCaps = true,
    this.size,
  })  : assert(rows > 0, 'rows must be greater than 0'),
        assert(columns > 0, 'columns must be greater than 0');

  /// Number of horizontal rows in the needle matrix.
  final int rows;

  /// Number of vertical columns in the needle matrix.
  final int columns;

  /// Resting color of each vector needle. Defaults to `BitsTheme.of(context).mutedForeground`.
  final Color? lineColor;

  /// Highlight color for needles within [influenceRadius] of the cursor.
  /// Defaults to `BitsTheme.of(context).primary`.
  final Color? activeColor;

  /// Stroke width of each needle.
  final double lineWidth;

  /// Base length of each needle in logical pixels.
  final double lineHeight;

  /// Resting rotation angle in degrees when no pointer is active.
  final double baseAngle;

  /// Distance in pixels around the cursor where needles brighten and subtly elongate.
  final double influenceRadius;

  /// Angular smoothing speed (`0.05..1.0`).
  final double smoothing;

  /// Inner padding around the needle grid.
  final EdgeInsets padding;

  /// Whether needle ends use rounded caps (`StrokeCap.round`).
  final bool roundedCaps;

  /// Optional explicit size for the widget. If omitted, fills available constraints.
  final Size? size;

  @override
  State<MagnetLines> createState() => _MagnetLinesState();
}

class _MagnetLinesState extends State<MagnetLines>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late List<double> _angles;
  late List<double> _energies;

  Duration _lastElapsed = Duration.zero;
  Offset? _pointer;
  Size _layoutSize = Size.zero;

  double get _baseRad => widget.baseAngle * math.pi / 180.0;

  @override
  void initState() {
    super.initState();
    final total = widget.rows * widget.columns;
    _angles = List<double>.filled(total, _baseRad);
    _energies = List<double>.filled(total, 0.0);
    _ticker = createTicker(_onTick);
  }

  @override
  void didUpdateWidget(MagnetLines oldWidget) {
    super.didUpdateWidget(oldWidget);
    final total = widget.rows * widget.columns;
    if (_angles.length != total) {
      _angles = List<double>.filled(total, _baseRad);
      _energies = List<double>.filled(total, 0.0);
    } else if (oldWidget.baseAngle != widget.baseAngle && _pointer == null) {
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
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  void _setPointer(Offset? pos) {
    _pointer = pos;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _snapAll();
      setState(() {});
      return;
    }
    _ensureTicking();
  }

  void _snapAll() {
    final innerW = math.max(1.0, _layoutSize.width - widget.padding.horizontal);
    final innerH = math.max(1.0, _layoutSize.height - widget.padding.vertical);
    final cellW = innerW / widget.columns;
    final cellH = innerH / widget.rows;
    final base = _baseRad;

    for (int r = 0; r < widget.rows; r++) {
      for (int c = 0; c < widget.columns; c++) {
        final idx = r * widget.columns + c;
        if (_pointer == null) {
          _angles[idx] = base;
          _energies[idx] = 0.0;
        } else {
          final cx = widget.padding.left + (c + 0.5) * cellW;
          final cy = widget.padding.top + (r + 0.5) * cellH;
          final dx = _pointer!.dx - cx;
          final dy = _pointer!.dy - cy;
          _angles[idx] = math.atan2(dy, dx);
          final dist = math.sqrt(dx * dx + dy * dy);
          _energies[idx] = widget.influenceRadius > 0
              ? (1.0 - (dist / widget.influenceRadius)).clamp(0.0, 1.0)
              : 0.0;
        }
      }
    }
  }

  double _shortestAngleDelta(double from, double to) {
    double diff = (to - from) % (math.pi * 2);
    if (diff > math.pi) diff -= math.pi * 2;
    if (diff < -math.pi) diff += math.pi * 2;
    return diff;
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 1 / 60.0
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.045);
    _lastElapsed = elapsed;

    if (_layoutSize.isEmpty) {
      _ticker.stop();
      return;
    }

    final innerW = math.max(1.0, _layoutSize.width - widget.padding.horizontal);
    final innerH = math.max(1.0, _layoutSize.height - widget.padding.vertical);
    final cellW = innerW / widget.columns;
    final cellH = innerH / widget.rows;

    final rate = widget.smoothing.clamp(0.05, 1.0);
    final factor = 1.0 - math.pow(1.0 - rate, dt * 60.0).toDouble();
    final base = _baseRad;
    final ptr = _pointer;

    bool anyMoving = false;

    for (int r = 0; r < widget.rows; r++) {
      final cy = widget.padding.top + (r + 0.5) * cellH;
      for (int c = 0; c < widget.columns; c++) {
        final idx = r * widget.columns + c;
        final cx = widget.padding.left + (c + 0.5) * cellW;

        final double targetAngle;
        final double targetEnergy;
        if (ptr != null) {
          final dx = ptr.dx - cx;
          final dy = ptr.dy - cy;
          targetAngle = math.atan2(dy, dx);
          final dist = math.sqrt(dx * dx + dy * dy);
          targetEnergy = widget.influenceRadius > 0
              ? Curves.easeOutCubic.transform(
                  (1.0 - (dist / widget.influenceRadius)).clamp(0.0, 1.0),
                )
              : 0.0;
        } else {
          targetAngle = base;
          targetEnergy = 0.0;
        }

        final delta = _shortestAngleDelta(_angles[idx], targetAngle);
        if (delta.abs() > 0.002) {
          _angles[idx] += delta * factor;
          anyMoving = true;
        } else {
          _angles[idx] = targetAngle;
        }

        final eDelta = targetEnergy - _energies[idx];
        if (eDelta.abs() > 0.004) {
          _energies[idx] += eDelta * factor;
          anyMoving = true;
        } else {
          _energies[idx] = targetEnergy;
        }
      }
    }

    if (!anyMoving) {
      _ticker.stop();
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final baseColor = widget.lineColor ??
        theme.mutedForeground.withValues(alpha: theme.isDark ? 0.55 : 0.48);
    final highlightColor = widget.activeColor ?? theme.primary;

    Widget content = LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.hasBoundedWidth ? constraints.maxWidth : 320.0;
        final h = constraints.hasBoundedHeight ? constraints.maxHeight : 320.0;
        _layoutSize = Size(w, h);

        return MouseRegion(
          onEnter: (e) => _setPointer(e.localPosition),
          onHover: (e) => _setPointer(e.localPosition),
          onExit: (_) => _setPointer(null),
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _setPointer(e.localPosition),
            onPointerMove: (e) => _setPointer(e.localPosition),
            onPointerUp: (e) {
              if (e.kind != PointerDeviceKind.mouse) {
                _setPointer(null);
              }
            },
            onPointerCancel: (_) => _setPointer(null),
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size(w, h),
                painter: _MagnetLinesPainter(
                  rows: widget.rows,
                  columns: widget.columns,
                  angles: _angles,
                  energies: _energies,
                  lineColor: baseColor,
                  activeColor: highlightColor,
                  lineWidth: widget.lineWidth,
                  lineHeight: widget.lineHeight,
                  padding: widget.padding,
                  roundedCaps: widget.roundedCaps,
                ),
              ),
            ),
          ),
        );
      },
    );

    if (widget.size != null) {
      content = SizedBox.fromSize(size: widget.size, child: content);
    }

    return content;
  }
}

class _MagnetLinesPainter extends CustomPainter {
  const _MagnetLinesPainter({
    required this.rows,
    required this.columns,
    required this.angles,
    required this.energies,
    required this.lineColor,
    required this.activeColor,
    required this.lineWidth,
    required this.lineHeight,
    required this.padding,
    required this.roundedCaps,
  });

  final int rows;
  final int columns;
  final List<double> angles;
  final List<double> energies;
  final Color lineColor;
  final Color activeColor;
  final double lineWidth;
  final double lineHeight;
  final EdgeInsets padding;
  final bool roundedCaps;

  @override
  void paint(Canvas canvas, Size size) {
    final innerW = math.max(1.0, size.width - padding.horizontal);
    final innerH = math.max(1.0, size.height - padding.vertical);
    final cellW = innerW / columns;
    final cellH = innerH / rows;
    final maxNeedle = math.min(cellW, cellH) * 0.85;
    final baseLen = math.min(lineHeight, maxNeedle);

    final paint = Paint()
      ..strokeCap = roundedCaps ? StrokeCap.round : StrokeCap.butt
      ..style = PaintingStyle.stroke;

    for (int r = 0; r < rows; r++) {
      final cy = padding.top + (r + 0.5) * cellH;
      for (int c = 0; c < columns; c++) {
        final idx = r * columns + c;
        if (idx >= angles.length) continue;

        final cx = padding.left + (c + 0.5) * cellW;
        final angle = angles[idx];
        final energy = energies[idx];

        final halfLen = (baseLen * (1.0 + energy * 0.22)) * 0.5;
        final dx = math.cos(angle) * halfLen;
        final dy = math.sin(angle) * halfLen;

        paint
          ..strokeWidth = lineWidth * (1.0 + energy * 0.35)
          ..color = Color.lerp(lineColor, activeColor, energy)!;

        canvas.drawLine(
          Offset(cx - dx, cy - dy),
          Offset(cx + dx, cy + dy),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_MagnetLinesPainter oldDelegate) => true;
}
