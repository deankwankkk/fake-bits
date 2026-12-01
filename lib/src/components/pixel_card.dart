import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Color palette presets for [PixelCard], matching React Bits variants.
enum PixelCardVariant {
  /// Neutral silver-slate monochrome shimmer.
  defaultVariant,

  /// Cool electric sky-blue shimmer.
  blue,

  /// Warm amber-gold shimmer.
  yellow,

  /// Vibrant rose-magenta shimmer.
  pink,
}

class _PixelVariantConfig {
  const _PixelVariantConfig({
    required this.gap,
    required this.speed,
    required this.colors,
  });

  final double gap;
  final double speed;
  final List<Color> colors;
}

const Map<PixelCardVariant, _PixelVariantConfig> _variantConfigs = {
  PixelCardVariant.defaultVariant: _PixelVariantConfig(
    gap: 6,
    speed: 35,
    colors: [
      Color(0xFFF8FAFC),
      Color(0xFFF1F5F9),
      Color(0xFFCBD5E1),
      Color(0xFF94A3B8),
    ],
  ),
  PixelCardVariant.blue: _PixelVariantConfig(
    gap: 8,
    speed: 28,
    colors: [
      Color(0xFFE0F2FE),
      Color(0xFF7DD3FC),
      Color(0xFF38BDF8),
      Color(0xFF0EA5E9),
    ],
  ),
  PixelCardVariant.yellow: _PixelVariantConfig(
    gap: 5,
    speed: 24,
    colors: [
      Color(0xFFFEF08A),
      Color(0xFFFDE047),
      Color(0xFFEAB308),
      Color(0xFFF59E0B),
    ],
  ),
  PixelCardVariant.pink: _PixelVariantConfig(
    gap: 7,
    speed: 65,
    colors: [
      Color(0xFFFECDD3),
      Color(0xFFFDA4AF),
      Color(0xFFFB7185),
      Color(0xFFE11D48),
    ],
  ),
};

class _PixelCell {
  _PixelCell({
    required this.x,
    required this.y,
    required this.color,
    required this.speed,
    required this.delay,
    required this.maxSize,
    required this.sizeStep,
  });

  final double x;
  final double y;
  final Color color;
  final double speed;
  final double delay;
  final double maxSize;
  final double sizeStep;

  double size = 0;
  double counter = 0;
  bool isIdle = true;
  bool isReverse = false;
  bool isShimmer = false;

  static const double _minSize = 0.5;

  void appear(double dtScale) {
    isIdle = false;
    if (counter <= delay) {
      counter += 4.0 * dtScale;
      return;
    }
    if (size >= maxSize) {
      isShimmer = true;
    }
    if (isShimmer) {
      _shimmer(dtScale);
    } else {
      size = math.min(maxSize, size + sizeStep * dtScale);
    }
  }

  void disappear(double dtScale) {
    isShimmer = false;
    counter = 0;
    if (size <= 0) {
      size = 0;
      isIdle = true;
      return;
    }
    size = math.max(0, size - 0.14 * dtScale);
    if (size <= 0) {
      isIdle = true;
    }
  }

  void _shimmer(double dtScale) {
    if (size >= maxSize) {
      isReverse = true;
    } else if (size <= _minSize) {
      isReverse = false;
    }
    if (isReverse) {
      size = math.max(_minSize, size - speed * dtScale);
    } else {
      size = math.min(maxSize, size + speed * dtScale);
    }
  }
}

/// A card filled with a procedural animated shimmer grid of colored pixels
/// that ripples outward from center on hover/focus and retreats on exit.
class PixelCard extends StatefulWidget {
  const PixelCard({
    super.key,
    required this.child,
    this.variant = PixelCardVariant.defaultVariant,
    this.gap,
    this.speed,
    this.colors,
    this.noFocus = false,
    this.borderRadius,
    this.backgroundColor,
    this.borderColor,
    this.padding = const EdgeInsets.all(24),
    this.width,
    this.height,
    this.onTap,
  });

  /// Content displayed above the animated pixel shimmer field.
  final Widget child;

  /// Preset color & density variant.
  final PixelCardVariant variant;

  /// Spacing in logical pixels between pixel centers. Overrides variant default.
  final double? gap;

  /// Shimmer speed factor (0..100). Overrides variant default.
  final double? speed;

  /// Custom pixel palette. Overrides variant default.
  final List<Color>? colors;

  /// When true, keyboard focus does not trigger the pixel ripple.
  final bool noFocus;

  /// Corner radius of the card.
  final BorderRadius? borderRadius;

  /// Card fill color behind the pixels.
  final Color? backgroundColor;

  /// Border stroke color.
  final Color? borderColor;

  /// Inner padding around [child].
  final EdgeInsetsGeometry padding;

  /// Optional explicit width.
  final double? width;

  /// Optional explicit height.
  final double? height;

  /// Optional tap callback.
  final VoidCallback? onTap;

  @override
  State<PixelCard> createState() => _PixelCardState();
}

class _PixelCardState extends State<PixelCard>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final FocusNode _focusNode = FocusNode();

  List<_PixelCell> _pixels = const [];
  Size _lastSize = Size.zero;
  bool _isHovered = false;
  bool _isFocused = false;
  bool _isAppearing = false;
  Duration _lastTick = Duration.zero;
  int _paintVersion = 0;

  bool get _isActive => _isHovered || (!widget.noFocus && _isFocused);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(PixelCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.variant != widget.variant ||
        oldWidget.gap != widget.gap ||
        oldWidget.speed != widget.speed ||
        oldWidget.colors != widget.colors) {
      _lastSize = Size.zero;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (_isFocused != _focusNode.hasFocus) {
      _isFocused = _focusNode.hasFocus;
      _triggerAnimation(_isActive);
    }
  }

  void _rebuildPixels(Size size, bool reducedMotion) {
    if (size == _lastSize || size.isEmpty) return;
    _lastSize = size;

    final config = _variantConfigs[widget.variant]!;
    final gap = (widget.gap ?? config.gap).clamp(3.0, 24.0);
    final rawSpeed = (widget.speed ?? config.speed).clamp(0.0, 100.0);
    final effectiveSpeed = reducedMotion ? 0.0 : rawSpeed * 0.001;
    final palette =
        (widget.colors != null && widget.colors!.isNotEmpty)
            ? widget.colors!
            : config.colors;

    final rng = math.Random(42 ^ widget.variant.index);
    final cx = size.width / 2;
    final cy = size.height / 2;
    final cells = <_PixelCell>[];

    for (double x = gap * 0.5; x < size.width; x += gap) {
      for (double y = gap * 0.5; y < size.height; y += gap) {
        final dx = x - cx;
        final dy = y - cy;
        final distance = math.sqrt(dx * dx + dy * dy);
        final delay = reducedMotion ? 0.0 : distance * 0.45;
        final color = palette[rng.nextInt(palette.length)];
        final maxSize = math.max(1.2, (gap * 0.36) + rng.nextDouble() * (gap * 0.28));
        final speed = (rng.nextDouble() * 0.07 + 0.025) * (effectiveSpeed * 45 + 1.0);
        final sizeStep = rng.nextDouble() * 0.35 + 0.2;

        cells.add(
          _PixelCell(
            x: x,
            y: y,
            color: color,
            speed: speed,
            delay: delay,
            maxSize: maxSize,
            sizeStep: sizeStep,
          ),
        );
      }
    }
    _pixels = cells;
  }

  void _triggerAnimation(bool appear) {
    _isAppearing = appear;
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      for (final p in _pixels) {
        p.size = appear ? p.maxSize * 0.65 : 0;
        p.isIdle = !appear;
      }
      setState(() => _paintVersion++);
      return;
    }

    _lastTick = Duration.zero;
    if (!_ticker.isActive) {
      _ticker.start();
    }
    setState(() {});
  }

  void _onTick(Duration elapsed) {
    final dtMs = _lastTick == Duration.zero
        ? 16.67
        : (elapsed - _lastTick).inMicroseconds / 1000.0;
    _lastTick = elapsed;
    final dtScale = (dtMs / 16.67).clamp(0.25, 3.0);

    bool allIdle = true;
    for (final pixel in _pixels) {
      if (_isAppearing) {
        pixel.appear(dtScale);
      } else {
        pixel.disappear(dtScale);
      }
      if (!pixel.isIdle) {
        allIdle = false;
      }
    }

    if (allIdle && !_isAppearing) {
      _ticker.stop();
    }

    if (mounted) {
      setState(() => _paintVersion++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final radius = widget.borderRadius ?? theme.borderRadiusLg;
    final bg = widget.backgroundColor ?? theme.surface;
    final border = widget.borderColor ??
        (_isActive ? theme.borderStrong : theme.border);
    final config = _variantConfigs[widget.variant]!;
    final accent = (widget.colors != null && widget.colors!.isNotEmpty)
        ? widget.colors!.last
        : config.colors.last;

    return Focus(
      focusNode: _focusNode,
      canRequestFocus: !widget.noFocus,
      child: MouseRegion(
        cursor: widget.onTap != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: (_) {
          _isHovered = true;
          _triggerAnimation(true);
        },
        onExit: (_) {
          _isHovered = false;
          _triggerAnimation(_isActive);
        },
        child: GestureDetector(
          onTap: () {
            if (widget.onTap != null) {
              widget.onTap!();
            } else {
              _isHovered = !_isHovered;
              _triggerAnimation(_isHovered);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: radius,
              border: Border.all(
                color: _isActive ? accent.withValues(alpha: 0.55) : border,
                width: 1,
              ),
              boxShadow: _isActive
                  ? [
                      BoxShadow(
                        color: accent.withValues(alpha: theme.isDark ? 0.16 : 0.12),
                        blurRadius: 28,
                        spreadRadius: -4,
                      ),
                    ]
                  : theme.floatingShadow,
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final hasBoundedSize =
                      constraints.hasBoundedWidth && constraints.hasBoundedHeight;
                  return Stack(
                    fit: hasBoundedSize ? StackFit.expand : StackFit.passthrough,
                    children: [
                      Positioned.fill(
                        child: LayoutBuilder(
                          builder: (context, box) {
                            _rebuildPixels(box.biggest, reducedMotion);
                            return RepaintBoundary(
                              child: CustomPaint(
                                painter: _PixelGridPainter(
                                  pixels: _pixels,
                                  version: _paintVersion,
                                  opacity: theme.isDark ? 0.85 : 0.65,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: Alignment.center,
                                radius: 0.9,
                                colors: [
                                  bg.withValues(alpha: 0.0),
                                  bg.withValues(alpha: 0.45),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: widget.padding,
                        child: widget.child,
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
}

class _PixelGridPainter extends CustomPainter {
  _PixelGridPainter({
    required this.pixels,
    required this.version,
    required this.opacity,
  });

  final List<_PixelCell> pixels;
  final int version;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (pixels.isEmpty) return;
    final paint = Paint()..style = PaintingStyle.fill;

    for (final pixel in pixels) {
      final s = pixel.size;
      if (s <= 0.05) continue;
      final half = s * 0.5;
      paint.color = pixel.color.withValues(alpha: opacity);
      canvas.drawRect(
        Rect.fromLTRB(
          pixel.x - half,
          pixel.y - half,
          pixel.x + half,
          pixel.y + half,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_PixelGridPainter oldDelegate) =>
      oldDelegate.version != version || oldDelegate.pixels != pixels;
}
