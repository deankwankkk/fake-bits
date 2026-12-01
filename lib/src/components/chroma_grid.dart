import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Descriptor for a single vibrant card inside [ChromaGrid].
@immutable
class ChromaGridItem {
  const ChromaGridItem({
    required this.title,
    this.subtitle,
    this.handle,
    this.location,
    this.icon,
    this.avatar,
    this.borderColor = const Color(0xFF4F46E5),
    this.gradient,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? handle;
  final String? location;
  final IconData? icon;
  final Widget? avatar;
  final Color borderColor;
  final Gradient? gradient;
  final VoidCallback? onTap;
}

/// Card grid covered by a subtle desaturated monochrome veil that reveals vivid
/// full-color gradients inside a smooth radial spotlight following the cursor
/// across the entire grid.
class ChromaGrid extends StatefulWidget {
  const ChromaGrid({
    super.key,
    required this.items,
    this.columns = 3,
    this.cardAspectRatio = 0.82,
    this.spacing = 16,
    this.radius = 260,
    this.damping = 0.14,
    this.borderRadius,
    this.onItemTap,
  });

  /// Items displayed in the chroma spotlight grid.
  final List<ChromaGridItem> items;

  /// Number of columns on wide viewports (responsive fallback on narrow widths).
  final int columns;

  /// Aspect ratio (`width / height`) of each card.
  final double cardAspectRatio;

  /// Spacing between cards.
  final double spacing;

  /// Radius of the vivid color spotlight circle following the pointer.
  final double radius;

  /// Smoothing factor for spotlight cursor lag (`0.05..0.35`).
  final double damping;

  /// Corner radius for each card.
  final BorderRadius? borderRadius;

  /// Global tap handler receiving the tapped item index.
  final ValueChanged<int>? onItemTap;

  @override
  State<ChromaGrid> createState() => _ChromaGridState();
}

class _ChromaGridState extends State<ChromaGrid>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Offset _currentPos = Offset.zero;
  Offset _targetPos = Offset.zero;
  double _spotlightOpacity = 0.0;
  double _targetOpacity = 0.0;
  int _hoveredIndex = -1;
  Duration _lastTick = Duration.zero;
  bool _hasPosition = false;

  static const List<double> _grayscaleMatrix = <double>[
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0,      0,      0,      1, 0,
  ];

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
        _currentPos = _targetPos;
        _spotlightOpacity = _targetOpacity;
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
        : ((elapsed - _lastTick).inMicroseconds / 1000000.0)
            .clamp(0.001, 0.05);
    _lastTick = elapsed;

    final factor = 1.0 - math.pow(1.0 - widget.damping.clamp(0.05, 0.4), dt * 60);
    _currentPos = Offset.lerp(_currentPos, _targetPos, factor)!;
    _spotlightOpacity += (_targetOpacity - _spotlightOpacity) * factor;

    final posSettled = (_currentPos - _targetPos).distance < 0.35;
    final alphaSettled = (_spotlightOpacity - _targetOpacity).abs() < 0.005;
    if (posSettled && alphaSettled) {
      _currentPos = _targetPos;
      _spotlightOpacity = _targetOpacity;
      _ticker.stop();
    }

    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final radius = widget.borderRadius ?? theme.borderRadiusLg;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 720.0;
        final cols = maxW < 460
            ? 1
            : maxW < 720
                ? math.min(2, widget.columns)
                : widget.columns;
        final cardW = (maxW - widget.spacing * (cols - 1)) / cols;
        final cardH = cardW / widget.cardAspectRatio;
        final rows = (widget.items.length / cols).ceil();
        final totalH = rows == 0
            ? 0.0
            : rows * cardH + math.max(0, rows - 1) * widget.spacing;

        Widget buildGridLayer({required bool interactive}) {
          return SizedBox(
            width: maxW,
            height: totalH,
            child: Stack(
              children: [
                for (var i = 0; i < widget.items.length; i++)
                  Positioned(
                    left: (i % cols) * (cardW + widget.spacing),
                    top: (i ~/ cols) * (cardH + widget.spacing),
                    width: cardW,
                    height: cardH,
                    child: _ChromaCard(
                      item: widget.items[i],
                      theme: theme,
                      radius: radius,
                      isHovered: _hoveredIndex == i,
                      interactive: interactive,
                      onHoverChanged: (hovering) {
                        if (hovering) {
                          setState(() => _hoveredIndex = i);
                        } else if (_hoveredIndex == i) {
                          setState(() => _hoveredIndex = -1);
                        }
                      },
                      onTap: () {
                        widget.items[i].onTap?.call();
                        widget.onItemTap?.call(i);
                      },
                    ),
                  ),
              ],
            ),
          );
        }

        return MouseRegion(
          onEnter: (e) {
            if (!_hasPosition) {
              _currentPos = e.localPosition;
              _hasPosition = true;
            }
            _targetPos = e.localPosition;
            _targetOpacity = 1.0;
            _ensureTicking();
          },
          onHover: (e) {
            if (!_hasPosition) {
              _currentPos = e.localPosition;
              _hasPosition = true;
            }
            _targetPos = e.localPosition;
            _targetOpacity = 1.0;
            _ensureTicking();
          },
          onExit: (_) {
            _targetOpacity = 0.0;
            _hoveredIndex = -1;
            _ensureTicking();
          },
          child: SizedBox(
            width: maxW,
            height: totalH,
            child: Stack(
              children: [
                // Base interactive layer veiled in desaturated monochrome.
                ColorFiltered(
                  colorFilter: const ColorFilter.matrix(_grayscaleMatrix),
                  child: Opacity(
                    opacity: theme.isDark ? 0.62 : 0.72,
                    child: buildGridLayer(interactive: true),
                  ),
                ),

                // Vivid full-color spotlight reveal masked smoothly by cursor.
                if (_spotlightOpacity > 0.005)
                  IgnorePointer(
                    child: Opacity(
                      opacity: _spotlightOpacity.clamp(0.0, 1.0),
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (bounds) {
                          return RadialGradient(
                            center: Alignment(
                              (bounds.width > 0
                                      ? (_currentPos.dx / bounds.width) * 2 - 1
                                      : 0.0)
                                  .clamp(-2.0, 2.0),
                              (bounds.height > 0
                                      ? (_currentPos.dy / bounds.height) * 2 - 1
                                      : 0.0)
                                  .clamp(-2.0, 2.0),
                            ),
                            radius: widget.radius /
                                math.max(1.0, math.min(bounds.width, bounds.height)),
                            colors: const [
                              Colors.white,
                              Colors.white,
                              Color(0x88FFFFFF),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.35, 0.68, 1.0],
                          ).createShader(bounds);
                        },
                        child: buildGridLayer(interactive: false),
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
}

class _ChromaCard extends StatelessWidget {
  const _ChromaCard({
    required this.item,
    required this.theme,
    required this.radius,
    required this.isHovered,
    required this.interactive,
    required this.onHoverChanged,
    required this.onTap,
  });

  final ChromaGridItem item;
  final BitsThemeData theme;
  final BorderRadius radius;
  final bool isHovered;
  final bool interactive;
  final ValueChanged<bool> onHoverChanged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gradient = item.gradient ??
        LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            item.borderColor.withValues(alpha: 0.92),
            HSLColor.fromColor(item.borderColor)
                .withHue((HSLColor.fromColor(item.borderColor).hue + 34) % 360)
                .withLightness(theme.isDark ? 0.14 : 0.24)
                .toColor(),
          ],
        );

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: radius,
        border: Border.all(
          color: item.borderColor.withValues(alpha: isHovered ? 0.95 : 0.55),
          width: isHovered ? 1.8 : 1.2,
        ),
        boxShadow: isHovered
            ? [
                BoxShadow(
                  color: item.borderColor.withValues(alpha: 0.34),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Upper visual portrait / emblem area.
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: RadialGradient(
                      center: const Alignment(-0.3, -0.4),
                      radius: 1.1,
                      colors: [
                        Colors.white.withValues(alpha: 0.28),
                        item.borderColor.withValues(alpha: 0.22),
                        Colors.black.withValues(alpha: 0.28),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                      width: 1,
                    ),
                  ),
                  child: Center(
                    child: item.avatar ??
                        Icon(
                          item.icon ?? Icons.auto_awesome_rounded,
                          size: 46,
                          color: Colors.white.withValues(alpha: 0.94),
                        ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (item.handle != null)
                    Text(
                      item.handle!,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
              if (item.subtitle != null || item.location != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (item.subtitle != null)
                      Expanded(
                        child: Text(
                          item.subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    if (item.location != null)
                      Text(
                        item.location!,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 11.5,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (!interactive) return card;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHoverChanged(true),
      onExit: (_) => onHoverChanged(false),
      child: GestureDetector(
        onTap: onTap,
        child: card,
      ),
    );
  }
}
