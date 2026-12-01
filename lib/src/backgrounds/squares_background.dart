import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Scroll drift direction for [SquaresBackground].
enum SquaresDirection {
  diagonal,
  up,
  down,
  left,
  right,
}

/// Continuously drifting grid of squares with interactive glowing hover tile
/// highlights, soft fade trails, and a smooth radial vignette.
class SquaresBackground extends StatefulWidget {
  const SquaresBackground({
    super.key,
    this.child,
    this.squareSize = 44.0,
    this.speed = 0.55,
    this.direction = SquaresDirection.diagonal,
    this.borderColor,
    this.hoverFillColor,
    this.backgroundColor,
    this.enableVignette = true,
  });

  final Widget? child;
  final double squareSize;
  final double speed;
  final SquaresDirection direction;
  final Color? borderColor;
  final Color? hoverFillColor;
  final Color? backgroundColor;
  final bool enableVignette;

  @override
  State<SquaresBackground> createState() => _SquaresBackgroundState();
}

class _SquaresBackgroundState extends State<SquaresBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _offsetX = 0.0;
  double _offsetY = 0.0;
  Duration? _lastTick;
  Offset? _pointer;

  // Map of (gridCol, gridRow) -> highlight intensity (0..1) for smooth trails
  final Map<(int, int), double> _cellTrails = {};

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == null
        ? 1 / 60.0
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastTick = elapsed;

    final step = widget.speed * 42.0 * dt;
    switch (widget.direction) {
      case SquaresDirection.diagonal:
        _offsetX += step;
        _offsetY += step;
      case SquaresDirection.up:
        _offsetY -= step;
      case SquaresDirection.down:
        _offsetY += step;
      case SquaresDirection.left:
        _offsetX -= step;
      case SquaresDirection.right:
        _offsetX += step;
    }

    // Decay existing hover trails
    if (_cellTrails.isNotEmpty) {
      final expired = <(int, int)>[];
      _cellTrails.forEach((key, value) {
        final next = value - dt * 2.4;
        if (next <= 0.01) {
          expired.add(key);
        } else {
          _cellTrails[key] = next;
        }
      });
      for (final key in expired) {
        _cellTrails.remove(key);
      }
    }

    // Illuminate currently hovered logical cell
    if (_pointer != null && widget.squareSize > 2.0) {
      final col = ((_pointer!.dx - _offsetX) / widget.squareSize).floor();
      final row = ((_pointer!.dy - _offsetY) / widget.squareSize).floor();
      _cellTrails[(col, row)] = 1.0;
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final bg = widget.backgroundColor ?? theme.background;
    final border = widget.borderColor ??
        (theme.isDark
            ? const Color(0xFF261E40)
            : const Color(0xFFE0DCF0));
    final hoverFill = widget.hoverFillColor ??
        theme.primary.withValues(alpha: theme.isDark ? 0.36 : 0.22);

    return ColoredBox(
      color: bg,
      child: MouseRegion(
        onHover: (e) => _pointer = e.localPosition,
        onExit: (_) => _pointer = null,
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) => _pointer = e.localPosition,
          onPointerMove: (e) => _pointer = e.localPosition,
          onPointerUp: (_) => _pointer = null,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: CustomPaint(
                  painter: _SquaresPainter(
                    squareSize: widget.squareSize,
                    offsetX: reduceMotion ? 0.0 : _offsetX,
                    offsetY: reduceMotion ? 0.0 : _offsetY,
                    borderColor: border,
                    hoverFillColor: hoverFill,
                    backgroundColor: bg,
                    enableVignette: widget.enableVignette,
                    cellTrails: _cellTrails,
                  ),
                ),
              ),
              if (widget.child != null) widget.child!,
            ],
          ),
        ),
      ),
    );
  }
}

class _SquaresPainter extends CustomPainter {
  const _SquaresPainter({
    required this.squareSize,
    required this.offsetX,
    required this.offsetY,
    required this.borderColor,
    required this.hoverFillColor,
    required this.backgroundColor,
    required this.enableVignette,
    required this.cellTrails,
  });

  final double squareSize;
  final double offsetX;
  final double offsetY;
  final Color borderColor;
  final Color hoverFillColor;
  final Color backgroundColor;
  final bool enableVignette;
  final Map<(int, int), double> cellTrails;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || squareSize <= 2.0) return;

    final rect = Offset.zero & size;
    final startCol = (-offsetX / squareSize).floor() - 1;
    final endCol = ((size.width - offsetX) / squareSize).ceil() + 1;
    final startRow = (-offsetY / squareSize).floor() - 1;
    final endRow = ((size.height - offsetY) / squareSize).ceil() + 1;

    // Draw glowing hovered cells first
    if (cellTrails.isNotEmpty) {
      final fillPaint = Paint()..style = PaintingStyle.fill;
      cellTrails.forEach((cell, alpha) {
        final col = cell.$1;
        final row = cell.$2;
        if (col >= startCol && col <= endCol && row >= startRow && row <= endRow) {
          final x = col * squareSize + offsetX;
          final y = row * squareSize + offsetY;
          fillPaint.color = hoverFillColor.withValues(
            alpha: (hoverFillColor.a * alpha).clamp(0.0, 1.0),
          );
          canvas.drawRect(
            Rect.fromLTWH(x + 0.5, y + 0.5, squareSize - 1.0, squareSize - 1.0),
            fillPaint,
          );
        }
      });
    }

    // Draw crisp scrolling grid lines
    final linePaint = Paint()
      ..color = borderColor
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (int col = startCol; col <= endCol; col++) {
      final x = col * squareSize + offsetX;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (int row = startRow; row <= endRow; row++) {
      final y = row * squareSize + offsetY;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    // Soft radial vignette fading outer grid edges into background
    if (enableVignette) {
      final vignette = Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.92,
          colors: [
            Colors.transparent,
            backgroundColor.withValues(alpha: 0.45),
            backgroundColor.withValues(alpha: 0.96),
          ],
          stops: const [0.35, 0.78, 1.0],
        ).createShader(rect);
      canvas.drawRect(rect, vignette);
    }
  }

  @override
  bool shouldRepaint(_SquaresPainter oldDelegate) => true;
}
