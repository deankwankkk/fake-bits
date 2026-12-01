import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Interactive cell matrix where clicking or hovering spawns radial waves
/// propagating outward across neighboring cells by Euclidean distance,
/// faithful to Aceternity UI's Background Ripple Effect.
class BackgroundRippleGrid extends StatefulWidget {
  const BackgroundRippleGrid({
    super.key,
    this.child,
    this.rows,
    this.columns,
    this.cellSize = 48.0,
    this.borderColor,
    this.fillColor,
    this.rippleColor,
    this.rippleSpeed = 1.0,
    this.autoRipple = true,
    this.cellBorderRadius = 4.0,
    this.fadeEdges = true,
    this.backgroundColor,
  });

  /// Optional foreground content layered above the interactive ripple grid.
  final Widget? child;

  /// Optional fixed number of grid rows. Auto-fills viewport height when null.
  final int? rows;

  /// Optional fixed number of grid columns. Auto-fills viewport width when null.
  final int? columns;

  /// Width and height of each square grid cell in logical pixels.
  final double cellSize;

  /// Base cell border color. Defaults to an adaptive [BitsTheme] border token.
  final Color? borderColor;

  /// Base cell fill color. Defaults to an adaptive [BitsTheme] surface token.
  final Color? fillColor;

  /// Highlight color used to illuminate borders and fills along ripple crests.
  final Color? rippleColor;

  /// Propagation speed multiplier for outgoing ripple waves.
  final double rippleSpeed;

  /// Periodically emits ambient ripples at random cells when `true`.
  final bool autoRipple;

  /// Corner radius of each individual grid cell.
  final double cellBorderRadius;

  /// Applies a soft radial vignette mask fading outer cells into the backdrop.
  final bool fadeEdges;

  /// Optional backdrop color. Defaults to [BitsThemeData.background].
  final Color? backgroundColor;

  @override
  State<BackgroundRippleGrid> createState() => _BackgroundRippleGridState();
}

class _GridRipple {
  _GridRipple({
    required this.originCol,
    required this.originRow,
    required this.age,
    required this.maxAge,
    required this.strength,
  });

  final int originCol;
  final int originRow;
  double age;
  final double maxAge;
  final double strength;
}

class _BackgroundRippleGridState extends State<BackgroundRippleGrid>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final math.Random _rng = math.Random();
  final List<_GridRipple> _ripples = [];

  Duration? _lastTick;
  Size _viewportSize = Size.zero;
  double _autoRippleTimer = 0.45;
  (int, int)? _hoveredCell;
  (int, int)? _lastHoveredCell;
  double _hoverIntensity = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    if (widget.autoRipple) {
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(covariant BackgroundRippleGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoRipple && !_ticker.isActive) {
      _lastTick = null;
      _ticker.start();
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

  (int cols, int rows, double originX, double originY, double step)
      _resolveGrid(Size size) {
    final step = widget.cellSize.clamp(16.0, 140.0);
    final cols =
        (widget.columns ?? (size.width / step).ceil().clamp(1, 80)).clamp(1, 80);
    final rows =
        (widget.rows ?? (size.height / step).ceil().clamp(1, 80)).clamp(1, 80);
    final totalW = cols * step;
    final totalH = rows * step;
    final originX = (size.width - totalW) * 0.5;
    final originY = (size.height - totalH) * 0.5;
    return (cols, rows, originX, originY, step);
  }

  (int col, int row)? _hitTestCell(Offset localPos) {
    if (_viewportSize.isEmpty) return null;
    final (cols, rows, originX, originY, step) = _resolveGrid(_viewportSize);
    final col = ((localPos.dx - originX) / step).floor();
    final row = ((localPos.dy - originY) / step).floor();
    if (col < 0 || col >= cols || row < 0 || row >= rows) return null;
    return (col, row);
  }

  void _spawnRipple(int col, int row, {double strength = 1.0}) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) return;

    final speed = widget.rippleSpeed.clamp(0.2, 4.0);
    final maxAge = (3.4 / math.sqrt(speed)).clamp(1.2, 5.5);

    _ripples.add(
      _GridRipple(
        originCol: col,
        originRow: row,
        age: 0.0,
        maxAge: maxAge,
        strength: strength,
      ),
    );
    if (_ripples.length > 10) {
      _ripples.removeAt(0);
    }
    _ensureTicking();
  }

  void _handlePointerDown(Offset localPos) {
    final cell = _hitTestCell(localPos);
    if (cell != null) {
      _spawnRipple(cell.$1, cell.$2, strength: 1.0);
      _autoRippleTimer = 2.6;
    }
  }

  void _handleHover(Offset localPos) {
    final cell = _hitTestCell(localPos);
    if (cell != _hoveredCell) {
      _hoveredCell = cell;
      if (cell != null) {
        _lastHoveredCell = cell;
        _hoverIntensity = 1.0;
        _ensureTicking();
      }
    } else if (cell != null && _hoverIntensity < 1.0) {
      _hoverIntensity = 1.0;
      _ensureTicking();
    }
  }

  void _handleExit() {
    _hoveredCell = null;
    if (_hoverIntensity > 0.0) {
      _ensureTicking();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == null
        ? 1 / 60.0
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastTick = elapsed;

    // Advance active ripples.
    for (int i = _ripples.length - 1; i >= 0; i--) {
      final r = _ripples[i];
      r.age += dt;
      if (r.age >= r.maxAge) {
        _ripples.removeAt(i);
      }
    }

    // Smoothly decay hover highlight after pointer exits.
    if (_hoveredCell == null && _hoverIntensity > 0.0) {
      _hoverIntensity = math.max(0.0, _hoverIntensity - dt * 3.8);
      if (_hoverIntensity <= 0.001) {
        _hoverIntensity = 0.0;
        _lastHoveredCell = null;
      }
    }

    // Periodic ambient ripples when autoRipple is enabled.
    if (widget.autoRipple && !_viewportSize.isEmpty) {
      _autoRippleTimer -= dt;
      if (_autoRippleTimer <= 0.0) {
        final (cols, rows, _, _, _) = _resolveGrid(_viewportSize);
        if (cols > 0 && rows > 0) {
          final marginC = cols > 4 ? 1 : 0;
          final marginR = rows > 4 ? 1 : 0;
          final col = marginC + _rng.nextInt(math.max(1, cols - marginC * 2));
          final row = marginR + _rng.nextInt(math.max(1, rows - marginR * 2));
          _spawnRipple(col, row, strength: 0.78);
        }
        _autoRippleTimer = 2.1 + _rng.nextDouble() * 1.4;
      }
    }

    if (!widget.autoRipple &&
        _ripples.isEmpty &&
        _hoveredCell == null &&
        _hoverIntensity <= 0.0) {
      _ticker.stop();
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final bg = widget.backgroundColor ?? theme.background;
    final resolvedBorder = widget.borderColor ??
        theme.border.withValues(alpha: theme.isDark ? 0.72 : 0.9);
    final resolvedFill = widget.fillColor ??
        (theme.isDark ? const Color(0xFF0D1017) : const Color(0xFFF4F6FA));
    final resolvedRipple = widget.rippleColor ??
        (theme.isDark ? const Color(0xFF06B6D4) : theme.primary);

    return ColoredBox(
      color: bg,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _viewportSize = constraints.biggest;
          final (cols, rows, originX, originY, step) =
              _resolveGrid(_viewportSize);

          return MouseRegion(
            onHover: (e) => _handleHover(e.localPosition),
            onExit: (_) => _handleExit(),
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (e) => _handlePointerDown(e.localPosition),
              child: ClipRect(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: _RippleGridPainter(
                          cols: cols,
                          rows: rows,
                          originX: originX,
                          originY: originY,
                          cellSize: step,
                          cellBorderRadius: widget.cellBorderRadius,
                          borderColor: resolvedBorder,
                          fillColor: resolvedFill,
                          rippleColor: resolvedRipple,
                          backgroundColor: bg,
                          rippleSpeed: widget.rippleSpeed.clamp(0.2, 4.0),
                          ripples: _ripples,
                          hoveredCell: _hoveredCell ?? _lastHoveredCell,
                          hoverIntensity: _hoverIntensity,
                          fadeEdges: widget.fadeEdges,
                          isDark: theme.isDark,
                        ),
                      ),
                    ),
                    if (widget.child != null) widget.child!,
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RippleGridPainter extends CustomPainter {
  const _RippleGridPainter({
    required this.cols,
    required this.rows,
    required this.originX,
    required this.originY,
    required this.cellSize,
    required this.cellBorderRadius,
    required this.borderColor,
    required this.fillColor,
    required this.rippleColor,
    required this.backgroundColor,
    required this.rippleSpeed,
    required this.ripples,
    required this.hoveredCell,
    required this.hoverIntensity,
    required this.fadeEdges,
    required this.isDark,
  });

  final int cols;
  final int rows;
  final double originX;
  final double originY;
  final double cellSize;
  final double cellBorderRadius;
  final Color borderColor;
  final Color fillColor;
  final Color rippleColor;
  final Color backgroundColor;
  final double rippleSpeed;
  final List<_GridRipple> ripples;
  final (int, int)? hoveredCell;
  final double hoverIntensity;
  final bool fadeEdges;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final brightRipple =
        Color.lerp(rippleColor, Colors.white, isDark ? 0.35 : 0.08) ??
            rippleColor;
    final gap = math.min(2.0, cellSize * 0.045);
    final radius = Radius.circular(cellBorderRadius.clamp(0.0, cellSize * 0.5));

    final fillPaint = Paint()..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final waveSpeedCellsPerSec = 9.2 * rippleSpeed;

    for (int r = 0; r < rows; r++) {
      final top = originY + r * cellSize;
      if (top + cellSize < 0 || top > size.height) continue;

      for (int c = 0; c < cols; c++) {
        final left = originX + c * cellSize;
        if (left + cellSize < 0 || left > size.width) continue;

        double waveEnergy = 0.0;

        // Accumulate concurrent Euclidean radial wave fronts.
        for (int i = 0; i < ripples.length; i++) {
          final rp = ripples[i];
          final dx = (c - rp.originCol).toDouble();
          final dy = (r - rp.originRow).toDouble();
          final dist = math.sqrt(dx * dx + dy * dy);
          final waveFront = rp.age * waveSpeedCellsPerSec;
          final delta = dist - waveFront;

          // Smooth primary Gaussian crest + delicate harmonic echo.
          final crest = math.exp(-(delta * delta) / 2.35);
          final echo = 0.24 * math.exp(-((delta + 2.1) * (delta + 2.1)) / 3.4);

          // Crisp initial click impact pop on origin cell.
          final impact =
              dist < 0.5 ? math.exp(-rp.age * 5.0) * 0.65 : 0.0;

          final lifeFrac = 1.0 - (rp.age / rp.maxAge).clamp(0.0, 1.0);
          final decay =
              math.exp(-rp.age * 0.58) * lifeFrac / (1.0 + dist * 0.085);

          final contrib = (crest + echo + impact) * decay * rp.strength;
          if (contrib > 0.002) {
            waveEnergy = 1.0 - (1.0 - waveEnergy) * (1.0 - contrib.clamp(0.0, 1.0));
          }
        }

        // Subtle pointer hover illumination on hovered cell + immediate neighbors.
        double hoverEnergy = 0.0;
        if (hoveredCell != null && hoverIntensity > 0.0) {
          final hdx = (c - hoveredCell!.$1).toDouble();
          final hdy = (r - hoveredCell!.$2).toDouble();
          final hDistSq = hdx * hdx + hdy * hdy;
          if (hDistSq < 0.5) {
            hoverEnergy = 0.42 * hoverIntensity;
          } else if (hDistSq <= 2.1) {
            hoverEnergy = 0.14 * hoverIntensity;
          }
        }

        final energy = (waveEnergy + hoverEnergy).clamp(0.0, 1.0);

        // Tactile micro-scale lift along the wave crest.
        final inset = gap - energy * 0.65;
        final rect = Rect.fromLTWH(
          left + inset,
          top + inset,
          math.max(1.0, cellSize - inset * 2.0),
          math.max(1.0, cellSize - inset * 2.0),
        );
        final rrect = RRect.fromRectAndRadius(rect, radius);

        // Cell fill illuminated by ripple wave.
        final fillBlend = (energy * (isDark ? 0.34 : 0.24)).clamp(0.0, 1.0);
        fillPaint.color = Color.lerp(fillColor, rippleColor, fillBlend) ?? fillColor;
        canvas.drawRRect(rrect, fillPaint);

        // Cell border highlighted cleanly along wave crest.
        borderPaint
          ..strokeWidth = 1.0 + energy * 0.65
          ..color = Color.lerp(
                borderColor,
                brightRipple.withValues(alpha: isDark ? 0.92 : 0.85),
                (energy * 1.15).clamp(0.0, 1.0),
              ) ??
              borderColor;
        canvas.drawRRect(rrect, borderPaint);
      }
    }

    // Soft radial vignette fading outer perimeter smoothly into backdrop.
    if (fadeEdges) {
      final fullRect = Offset.zero & size;
      final vignette = RadialGradient(
        center: Alignment.center,
        radius: 0.85,
        colors: [
          backgroundColor.withValues(alpha: 0.0),
          backgroundColor.withValues(alpha: 0.0),
          backgroundColor.withValues(alpha: 0.72),
          backgroundColor,
        ],
        stops: const [0.0, 0.45, 0.84, 1.0],
      );
      canvas.drawRect(fullRect, Paint()..shader = vignette.createShader(fullRect));
    }
  }

  @override
  bool shouldRepaint(_RippleGridPainter oldDelegate) => true;
}
