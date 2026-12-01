import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Descriptor for an individual tile inside [MagicBento].
@immutable
class MagicBentoItem {
  const MagicBentoItem({
    required this.title,
    this.description,
    this.label,
    this.icon,
    this.child,
    this.columnSpan = 1,
    this.rowSpan = 1,
    this.accentColor,
    this.onTap,
  });

  final String title;
  final String? description;
  final String? label;
  final IconData? icon;
  final Widget? child;
  final int columnSpan;
  final int rowSpan;
  final Color? accentColor;
  final VoidCallback? onTap;
}

class _ClickRipple {
  _ClickRipple({
    required this.center,
    required this.color,
    required this.maxRadius,
  });

  final Offset center;
  final Color color;
  final double maxRadius;
  double progress = 0;
}

class _SparkParticle {
  _SparkParticle({
    required this.pos,
    required this.vel,
    required this.color,
    required this.size,
  });

  Offset pos;
  Offset vel;
  final Color color;
  final double size;
  double life = 0;
  double maxLife = 0.65;
}

/// Bento grid where a shared cursor spotlight illuminates nearby card borders
/// across the whole grid simultaneously, with subtle hover lift, 3D tilt, and
/// click ripple/particle bursts.
class MagicBento extends StatefulWidget {
  const MagicBento({
    super.key,
    required this.items,
    this.columns = 3,
    this.rowHeight = 172,
    this.spacing = 14,
    this.spotlightRadius = 260,
    this.glowColor,
    this.enableTilt = true,
    this.enableClickEffect = true,
    this.enableStars = true,
    this.borderRadius,
  });

  /// Bento tile definitions.
  final List<MagicBentoItem> items;

  /// Number of columns on wide viewports (automatically adapts on narrow width).
  final int columns;

  /// Base height of a 1-row tile.
  final double rowHeight;

  /// Grid gutter spacing.
  final double spacing;

  /// Radius of the shared cursor spotlight across card borders.
  final double spotlightRadius;

  /// Primary spotlight glow color. Defaults to theme primary.
  final Color? glowColor;

  /// Enables subtle 3D pointer tilt and hover lift per tile.
  final bool enableTilt;

  /// Enables radial ripple and spark bursts on tile click.
  final bool enableClickEffect;

  /// Enables subtle twinkling ambient particles on the hovered tile.
  final bool enableStars;

  /// Corner radius for each bento tile.
  final BorderRadius? borderRadius;

  @override
  State<MagicBento> createState() => _MagicBentoState();
}

class _MagicBentoState extends State<MagicBento>
    with SingleTickerProviderStateMixin {
  final GlobalKey _gridKey = GlobalKey();
  late final Ticker _ticker;
  Offset? _pointerInGrid;
  bool _pointerInside = false;
  int _hoveredIndex = -1;
  Offset _hoveredLocalNorm = Offset.zero;
  final List<_ClickRipple> _ripples = [];
  final List<_SparkParticle> _sparks = [];
  Duration _lastTick = Duration.zero;
  final math.Random _rng = math.Random();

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
    if (reducedMotion) return;
    if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 1 / 60
        : ((elapsed - _lastTick).inMicroseconds / 1000000.0)
            .clamp(0.001, 0.05);
    _lastTick = elapsed;

    for (final r in _ripples) {
      r.progress += dt * 1.8;
    }
    _ripples.removeWhere((r) => r.progress >= 1.0);

    for (final s in _sparks) {
      s.life += dt;
      s.pos += s.vel * dt;
      s.vel *= math.pow(0.18, dt).toDouble();
    }
    _sparks.removeWhere((s) => s.life >= s.maxLife);

    if (_ripples.isEmpty && _sparks.isEmpty) {
      _ticker.stop();
    }

    if (mounted) {
      setState(() {});
    }
  }

  void _spawnClickEffect(Offset globalPos, Color color) {
    if (!widget.enableClickEffect) return;
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reducedMotion) return;

    final gridBox = _gridKey.currentContext?.findRenderObject() as RenderBox?;
    if (gridBox == null) return;
    final local = gridBox.globalToLocal(globalPos);

    _ripples.add(
      _ClickRipple(center: local, color: color, maxRadius: 140),
    );
    for (var i = 0; i < 12; i++) {
      final angle = (math.pi * 2 * i) / 12 + (_rng.nextDouble() - 0.5) * 0.35;
      final speed = 70 + _rng.nextDouble() * 110;
      _sparks.add(
        _SparkParticle(
          pos: local,
          vel: Offset(math.cos(angle) * speed, math.sin(angle) * speed),
          color: i.isEven ? color : Colors.white,
          size: 2.0 + _rng.nextDouble() * 2.5,
        ),
      );
    }
    _ensureTicking();
    setState(() {});
  }

  List<_PlacedBentoTile> _layoutTiles(int cols, double cellW) {
    final occupied = <int, Set<int>>{};
    final placed = <_PlacedBentoTile>[];

    bool canPlace(int r, int c, int rSpan, int cSpan) {
      if (c + cSpan > cols) return false;
      for (var rr = r; rr < r + rSpan; rr++) {
        final rowSet = occupied[rr];
        if (rowSet == null) continue;
        for (var cc = c; cc < c + cSpan; cc++) {
          if (rowSet.contains(cc)) return false;
        }
      }
      return true;
    }

    void mark(int r, int c, int rSpan, int cSpan) {
      for (var rr = r; rr < r + rSpan; rr++) {
        final rowSet = occupied.putIfAbsent(rr, () => <int>{});
        for (var cc = c; cc < c + cSpan; cc++) {
          rowSet.add(cc);
        }
      }
    }

    for (var i = 0; i < widget.items.length; i++) {
      final item = widget.items[i];
      final cSpan = item.columnSpan.clamp(1, cols);
      final rSpan = item.rowSpan.clamp(1, 3);
      var row = 0;
      var col = 0;
      var found = false;
      while (!found) {
        for (var c = 0; c <= cols - cSpan; c++) {
          if (canPlace(row, c, rSpan, cSpan)) {
            col = c;
            found = true;
            break;
          }
        }
        if (!found) row++;
      }
      mark(row, col, rSpan, cSpan);
      final left = col * (cellW + widget.spacing);
      final top = row * (widget.rowHeight + widget.spacing);
      final width = cSpan * cellW + (cSpan - 1) * widget.spacing;
      final height = rSpan * widget.rowHeight + (rSpan - 1) * widget.spacing;
      placed.add(
        _PlacedBentoTile(
          index: i,
          item: item,
          rect: Rect.fromLTWH(left, top, width, height),
        ),
      );
    }
    return placed;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final glowColor = widget.glowColor ?? theme.primary;
    final radius = widget.borderRadius ?? theme.borderRadiusLg;
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 720.0;
        final effectiveCols = maxW < 460
            ? 1
            : maxW < 720
                ? math.min(2, widget.columns)
                : widget.columns;
        final cellW =
            (maxW - widget.spacing * (effectiveCols - 1)) / effectiveCols;
        final tiles = _layoutTiles(effectiveCols, cellW);
        final totalH = tiles.isEmpty
            ? widget.rowHeight
            : tiles.map((t) => t.rect.bottom).reduce(math.max);

        return MouseRegion(
          onHover: (event) {
            setState(() {
              _pointerInside = true;
              _pointerInGrid = event.localPosition;
            });
          },
          onExit: (_) {
            setState(() {
              _pointerInside = false;
              _pointerInGrid = null;
              _hoveredIndex = -1;
            });
          },
          child: SizedBox(
            key: _gridKey,
            width: maxW,
            height: totalH,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final tile in tiles)
                  Positioned.fromRect(
                    rect: tile.rect,
                    child: _buildTile(
                      tile: tile,
                      theme: theme,
                      defaultGlow: glowColor,
                      radius: radius,
                      reducedMotion: reducedMotion,
                    ),
                  ),
                // Shared spotlight border glow overlay across all tiles.
                if (_pointerInside && _pointerInGrid != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _BentoBorderSpotlightPainter(
                          tiles: tiles,
                          pointer: _pointerInGrid!,
                          radius: widget.spotlightRadius,
                          borderRadius: radius,
                          defaultGlow: glowColor,
                        ),
                      ),
                    ),
                  ),
                // Click ripples & spark particles overlay.
                if (_ripples.isNotEmpty || _sparks.isNotEmpty)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _BentoEffectsPainter(
                          ripples: _ripples,
                          sparks: _sparks,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTile({
    required _PlacedBentoTile tile,
    required BitsThemeData theme,
    required Color defaultGlow,
    required BorderRadius radius,
    required bool reducedMotion,
  }) {
    final accent = tile.item.accentColor ?? defaultGlow;
    final isHovered = _hoveredIndex == tile.index;

    // Pointer position relative to this tile for inner ambient glow.
    Offset? localPointer;
    double proximity = 0.0;
    if (_pointerInside && _pointerInGrid != null) {
      localPointer = _pointerInGrid! - tile.rect.topLeft;
      final clampedX = localPointer.dx.clamp(0.0, tile.rect.width);
      final clampedY = localPointer.dy.clamp(0.0, tile.rect.height);
      final dist = (localPointer - Offset(clampedX, clampedY)).distance;
      proximity = (1.0 - dist / widget.spotlightRadius).clamp(0.0, 1.0);
    }

    Matrix4 transform = Matrix4.identity();
    if (isHovered && widget.enableTilt && !reducedMotion) {
      transform = Matrix4.identity()
        ..setEntry(3, 2, 0.001)
        ..multiply(Matrix4.translationValues(0, -3, 0))
        ..multiply(Matrix4.rotationX(-_hoveredLocalNorm.dy * 0.06))
        ..multiply(Matrix4.rotationY(_hoveredLocalNorm.dx * 0.06));
    }

    return MouseRegion(
      cursor: tile.item.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hoveredIndex = tile.index),
      onHover: (e) {
        final nx =
            ((e.localPosition.dx / math.max(1, tile.rect.width)) - 0.5) * 2;
        final ny =
            ((e.localPosition.dy / math.max(1, tile.rect.height)) - 0.5) * 2;
        setState(() {
          _hoveredIndex = tile.index;
          _hoveredLocalNorm = Offset(nx.clamp(-1, 1), ny.clamp(-1, 1));
        });
      },
      onExit: (_) {
        if (_hoveredIndex == tile.index) {
          setState(() {
            _hoveredIndex = -1;
            _hoveredLocalNorm = Offset.zero;
          });
        }
      },
      child: GestureDetector(
        onTapDown: (d) => _spawnClickEffect(d.globalPosition, accent),
        onTap: tile.item.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          transformAlignment: Alignment.center,
          transform: transform,
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: radius,
            border: Border.all(
              color: theme.border,
              width: 1,
            ),
            boxShadow: isHovered
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: theme.isDark ? 0.16 : 0.1),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (localPointer != null && proximity > 0.01)
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _TileInnerGlowPainter(
                        pointer: localPointer,
                        color: accent,
                        intensity: proximity * (theme.isDark ? 0.18 : 0.12),
                        radius: widget.spotlightRadius * 0.9,
                      ),
                    ),
                  ),
                if (widget.enableStars && isHovered)
                  IgnorePointer(
                    child: _AmbientTileStars(
                      color: accent,
                      seed: tile.index * 31 + 7,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: tile.item.child ??
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (tile.item.label != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    tile.item.label!,
                                    style: TextStyle(
                                      color: accent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              const Spacer(),
                              if (tile.item.icon != null)
                                Icon(
                                  tile.item.icon,
                                  size: 20,
                                  color: isHovered
                                      ? accent
                                      : theme.mutedForeground,
                                ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            tile.item.title,
                            style: TextStyle(
                              color: theme.foreground,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                          if (tile.item.description != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              tile.item.description!,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: theme.mutedForeground,
                                fontSize: 13,
                                height: 1.35,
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
      ),
    );
  }
}

class _PlacedBentoTile {
  const _PlacedBentoTile({
    required this.index,
    required this.item,
    required this.rect,
  });

  final int index;
  final MagicBentoItem item;
  final Rect rect;
}

class _BentoBorderSpotlightPainter extends CustomPainter {
  _BentoBorderSpotlightPainter({
    required this.tiles,
    required this.pointer,
    required this.radius,
    required this.borderRadius,
    required this.defaultGlow,
  });

  final List<_PlacedBentoTile> tiles;
  final Offset pointer;
  final double radius;
  final BorderRadius borderRadius;
  final Color defaultGlow;

  @override
  void paint(Canvas canvas, Size size) {
    for (final tile in tiles) {
      final accent = tile.item.accentColor ?? defaultGlow;
      final clampedX = pointer.dx.clamp(tile.rect.left, tile.rect.right);
      final clampedY = pointer.dy.clamp(tile.rect.top, tile.rect.bottom);
      final dist = (pointer - Offset(clampedX, clampedY)).distance;
      if (dist > radius) continue;

      final shader = RadialGradient(
        colors: [
          accent.withValues(alpha: 0.92),
          accent.withValues(alpha: 0.35),
          accent.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: pointer, radius: radius));

      final rrect = borderRadius.toRRect(tile.rect.deflate(0.75));
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = shader;
      canvas.drawRRect(rrect, paint);
    }
  }

  @override
  bool shouldRepaint(_BentoBorderSpotlightPainter oldDelegate) =>
      oldDelegate.pointer != pointer || oldDelegate.tiles != tiles;
}

class _TileInnerGlowPainter extends CustomPainter {
  _TileInnerGlowPainter({
    required this.pointer,
    required this.color,
    required this.intensity,
    required this.radius,
  });

  final Offset pointer;
  final Color color;
  final double intensity;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final shader = RadialGradient(
      colors: [
        color.withValues(alpha: intensity),
        color.withValues(alpha: 0.0),
      ],
    ).createShader(Rect.fromCircle(center: pointer, radius: radius));
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_TileInnerGlowPainter oldDelegate) =>
      oldDelegate.pointer != pointer || oldDelegate.intensity != intensity;
}

class _BentoEffectsPainter extends CustomPainter {
  _BentoEffectsPainter({required this.ripples, required this.sparks});

  final List<_ClickRipple> ripples;
  final List<_SparkParticle> sparks;

  @override
  void paint(Canvas canvas, Size size) {
    for (final r in ripples) {
      final t = Curves.easeOutCubic.transform(r.progress.clamp(0.0, 1.0));
      final opacity = (1.0 - t) * 0.45;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * (1.0 - t * 0.5)
        ..color = r.color.withValues(alpha: opacity);
      canvas.drawCircle(r.center, r.maxRadius * t, paint);
    }

    for (final s in sparks) {
      final t = (s.life / s.maxLife).clamp(0.0, 1.0);
      final opacity = (1.0 - t).clamp(0.0, 1.0);
      canvas.drawCircle(
        s.pos,
        s.size * (1.0 - t * 0.5),
        Paint()..color = s.color.withValues(alpha: opacity),
      );
    }
  }

  @override
  bool shouldRepaint(_BentoEffectsPainter oldDelegate) => true;
}

class _AmbientTileStars extends StatelessWidget {
  const _AmbientTileStars({required this.color, required this.seed});

  final Color color;
  final int seed;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _AmbientStarsPainter(color: color, seed: seed),
    );
  }
}

class _AmbientStarsPainter extends CustomPainter {
  _AmbientStarsPainter({required this.color, required this.seed});

  final Color color;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(seed);
    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 10; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      final r = 1.0 + rng.nextDouble() * 1.4;
      paint.color = color.withValues(alpha: 0.28 + rng.nextDouble() * 0.32);
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  @override
  bool shouldRepaint(_AmbientStarsPainter oldDelegate) =>
      oldDelegate.seed != seed || oldDelegate.color != color;
}
