import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Flowing Perlin-like topographic contour wave lines that bend elastically
/// around pointer motion with spring-damper physics, inspired by React Bits Waves.
class WavesBackground extends StatefulWidget {
  const WavesBackground({
    super.key,
    this.child,
    this.lineColor,
    this.backgroundColor,
    this.waveSpeedX = 0.016,
    this.waveSpeedY = 0.008,
    this.waveAmpX = 32.0,
    this.waveAmpY = 18.0,
    this.xGap = 18.0,
    this.yGap = 30.0,
    this.friction = 0.91,
    this.tension = 0.007,
    this.maxCursorMove = 95.0,
    this.strokeWidth = 1.15,
  });

  final Widget? child;
  final Color? lineColor;
  final Color? backgroundColor;
  final double waveSpeedX;
  final double waveSpeedY;
  final double waveAmpX;
  final double waveAmpY;
  final double xGap;
  final double yGap;
  final double friction;
  final double tension;
  final double maxCursorMove;
  final double strokeWidth;

  @override
  State<WavesBackground> createState() => _WavesBackgroundState();
}

class _WavePoint {
  _WavePoint({
    required this.x,
    required this.y,
  });

  final double x;
  final double y;
  double waveX = 0.0;
  double waveY = 0.0;
  double cursorX = 0.0;
  double cursorY = 0.0;
  double vx = 0.0;
  double vy = 0.0;
}

class _WavesBackgroundState extends State<WavesBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  List<List<_WavePoint>> _lines = [];
  Size _gridSize = Size.zero;
  double _time = 0.0;
  Duration? _lastTick;

  Offset? _pointer;
  Offset _smoothPointer = Offset.zero;
  double _cursorSpeed = 0.0;
  double _cursorAngle = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(WavesBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.xGap != widget.xGap || oldWidget.yGap != widget.yGap) {
      if (!_gridSize.isEmpty) {
        _buildGrid(_gridSize);
      }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _buildGrid(Size size) {
    _gridSize = size;
    final xGap = widget.xGap.clamp(8.0, 80.0);
    final yGap = widget.yGap.clamp(10.0, 80.0);
    final oWidth = size.width + 160.0;
    final oHeight = size.height + 60.0;

    final totalLines = (oWidth / xGap).ceil();
    final totalPoints = (oHeight / yGap).ceil();
    final xStart = (size.width - xGap * totalLines) * 0.5;
    final yStart = (size.height - yGap * totalPoints) * 0.5;

    _lines = List.generate(totalLines + 1, (i) {
      final baseX = xStart + xGap * i;
      return List.generate(totalPoints + 1, (j) {
        return _WavePoint(x: baseX, y: yStart + yGap * j);
      });
    });
  }

  // Smooth deterministic 2D pseudo-Perlin harmonic noise
  double _noise2d(double x, double y) {
    final a = math.sin(x * 1.15 + math.cos(y * 0.92) * 1.4);
    final b = math.cos(y * 1.28 - math.sin(x * 0.87) * 1.35);
    final c = math.sin((x + y) * 0.72);
    return (a * 0.45 + b * 0.35 + c * 0.2);
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == null
        ? 1 / 60.0
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;
    _time += dt * 60.0;

    if (_lines.isEmpty) return;

    if (_pointer != null) {
      final dx = _pointer!.dx - _smoothPointer.dx;
      final dy = _pointer!.dy - _smoothPointer.dy;
      final dist = math.sqrt(dx * dx + dy * dy);
      _smoothPointer = Offset(
        _smoothPointer.dx + dx * 0.18,
        _smoothPointer.dy + dy * 0.18,
      );
      _cursorSpeed = (_cursorSpeed * 0.85 + dist * 0.45).clamp(0.0, 95.0);
      if (dist > 0.2) {
        _cursorAngle = math.atan2(dy, dx);
      }
    } else {
      _cursorSpeed *= 0.9;
    }

    final influenceRadius = math.max(165.0, _cursorSpeed * 1.5);
    final maxMove = widget.maxCursorMove;

    for (final line in _lines) {
      for (final p in line) {
        final n = _noise2d(
          (p.x + _time * widget.waveSpeedX * 22.0) * 0.0042,
          (p.y + _time * widget.waveSpeedY * 22.0) * 0.0034,
        ) * 10.0;

        p.waveX = math.cos(n) * widget.waveAmpX;
        p.waveY = math.sin(n) * widget.waveAmpY;

        if (_pointer != null) {
          final dx = p.x - _smoothPointer.dx;
          final dy = p.y - _smoothPointer.dy;
          final d = math.sqrt(dx * dx + dy * dy);
          if (d < influenceRadius) {
            final s = 1.0 - d / influenceRadius;
            final f = math.cos(d * 0.012) * s;
            p.vx += math.cos(_cursorAngle) * f * influenceRadius * _cursorSpeed * 0.00055;
            p.vy += math.sin(_cursorAngle) * f * influenceRadius * _cursorSpeed * 0.00055;
          }
        }

        // Elastic spring back to neutral offset
        p.vx += (0.0 - p.cursorX) * widget.tension;
        p.vy += (0.0 - p.cursorY) * widget.tension;
        p.vx *= widget.friction;
        p.vy *= widget.friction;

        p.cursorX = (p.cursorX + p.vx * 1.8).clamp(-maxMove, maxMove);
        p.cursorY = (p.cursorY + p.vy * 1.8).clamp(-maxMove, maxMove);
      }
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final bg = widget.backgroundColor ?? theme.background;
    final stroke = widget.lineColor ??
        (theme.isDark
            ? const Color(0xFF8B5CF6).withValues(alpha: 0.42)
            : const Color(0xFF6D28D9).withValues(alpha: 0.30));

    return ColoredBox(
      color: bg,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          if (!size.isEmpty &&
              ((size.width - _gridSize.width).abs() > 1.0 ||
                  (size.height - _gridSize.height).abs() > 1.0)) {
            _buildGrid(size);
          }

          return MouseRegion(
            onHover: (e) {
              _pointer ??= e.localPosition;
              if (_smoothPointer == Offset.zero) {
                _smoothPointer = e.localPosition;
              }
              _pointer = e.localPosition;
            },
            onExit: (_) => _pointer = null,
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (e) {
                _pointer = e.localPosition;
                _smoothPointer = e.localPosition;
                _cursorSpeed = 48.0;
              },
              onPointerMove: (e) => _pointer = e.localPosition,
              onPointerUp: (_) => _pointer = null,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _WavesPainter(
                        lines: _lines,
                        lineColor: stroke,
                        strokeWidth: widget.strokeWidth,
                        staticMode: reduceMotion,
                      ),
                    ),
                  ),
                  if (widget.child != null) widget.child!,
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WavesPainter extends CustomPainter {
  const _WavesPainter({
    required this.lines,
    required this.lineColor,
    required this.strokeWidth,
    required this.staticMode,
  });

  final List<List<_WavePoint>> lines;
  final Color lineColor;
  final double strokeWidth;
  final bool staticMode;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || lines.isEmpty) return;

    final paint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final path = Path();
    for (int i = 0; i < lines.length; i++) {
      final pts = lines[i];
      if (pts.length < 2) continue;

      final p0 = pts.first;
      final x0 = staticMode ? p0.x : p0.x + p0.waveX + p0.cursorX;
      final y0 = staticMode ? p0.y : p0.y + p0.waveY + p0.cursorY;
      path.moveTo(x0, y0);

      for (int j = 0; j < pts.length - 1; j++) {
        final cur = pts[j];
        final next = pts[j + 1];
        final cx = staticMode ? cur.x : cur.x + cur.waveX + cur.cursorX;
        final cy = staticMode ? cur.y : cur.y + cur.waveY + cur.cursorY;
        final nx = staticMode ? next.x : next.x + next.waveX + next.cursorX;
        final ny = staticMode ? next.y : next.y + next.waveY + next.cursorY;

        final midX = (cx + nx) * 0.5;
        final midY = (cy + ny) * 0.5;
        path.quadraticBezierTo(cx, cy, midX, midY);
      }
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WavesPainter oldDelegate) => true;
}
