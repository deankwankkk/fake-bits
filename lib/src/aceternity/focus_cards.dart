import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Data model for a single card in [FocusCards].
@immutable
class FocusCardData {
  const FocusCardData({
    required this.title,
    this.subtitle,
    this.imageProvider,
    this.child,
    this.gradientColors,
    this.badge,
    this.onTap,
  });

  /// Primary title revealed smoothly along the bottom edge on hover.
  final String title;

  /// Optional secondary caption displayed beneath [title] on hover.
  final String? subtitle;

  /// Optional background image provider.
  final ImageProvider? imageProvider;

  /// Optional custom widget rendered as the card visual content.
  final Widget? child;

  /// Optional fallback gradient colors when neither [child] nor [imageProvider]
  /// is specified.
  final List<Color>? gradientColors;

  /// Optional corner pill badge label.
  final String? badge;

  /// Optional card-specific tap callback.
  final VoidCallback? onTap;
}

/// Interactive focus-highlight card grid inspired by Aceternity UI's Focus Cards.
///
/// Hovering any card smoothly sharpens and reveals its title overlay while all
/// sibling cards blur (`ImageFilter.blur`), scale down slightly, and dim.
class FocusCards extends StatefulWidget {
  const FocusCards({
    super.key,
    required this.cards,
    this.crossAxisCount,
    this.spacing = 20.0,
    this.cardHeight = 300.0,
    this.borderRadius = 16.0,
    this.blurAmount = 4.5,
    this.unfocusedScale = 0.97,
    this.unfocusedOpacity = 0.62,
    this.duration = const Duration(milliseconds: 280),
    this.onCardTap,
  });

  final List<FocusCardData> cards;

  /// Fixed column count. When null, adapts responsively (`1` / `2` / `3`).
  final int? crossAxisCount;

  /// Horizontal and vertical spacing between cards.
  final double spacing;

  /// Height of each card in the grid.
  final double cardHeight;

  /// Corner radius of each card.
  final double borderRadius;

  /// Gaussian blur sigma applied to unfocused sibling cards.
  final double blurAmount;

  /// Scale factor applied to unfocused sibling cards (default `0.97`).
  final double unfocusedScale;

  /// Opacity applied to unfocused sibling cards.
  final double unfocusedOpacity;

  /// Transition duration for blur, scale, opacity, and title slide animations.
  final Duration duration;

  /// Optional tap callback invoked with the tapped card's index.
  final ValueChanged<int>? onCardTap;

  @override
  State<FocusCards> createState() => _FocusCardsState();
}

class _FocusCardsState extends State<FocusCards> {
  int? _hoveredIndex;

  @override
  void didUpdateWidget(FocusCards oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_hoveredIndex != null && _hoveredIndex! >= widget.cards.length) {
      _hoveredIndex = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.cards.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 960.0;
        final cols = widget.crossAxisCount ??
            (maxW < 540 ? 1 : (maxW < 860 ? 2 : 3));
        final effectiveCols = cols.clamp(1, widget.cards.length);
        final itemWidth =
            (maxW - widget.spacing * (effectiveCols - 1)) / effectiveCols;

        return Wrap(
          spacing: widget.spacing,
          runSpacing: widget.spacing,
          children: List.generate(widget.cards.length, (index) {
            final card = widget.cards[index];
            final isHovered = _hoveredIndex == index;
            final isUnfocused = _hoveredIndex != null && !isHovered;

            return SizedBox(
              width: itemWidth,
              height: widget.cardHeight,
              child: _FocusCardTile(
                index: index,
                data: card,
                isHovered: isHovered,
                isUnfocused: isUnfocused,
                borderRadius: widget.borderRadius,
                blurAmount: widget.blurAmount,
                unfocusedScale: widget.unfocusedScale,
                unfocusedOpacity: widget.unfocusedOpacity,
                duration: widget.duration,
                onHoverChanged: (hovering) {
                  setState(() {
                    if (hovering) {
                      _hoveredIndex = index;
                    } else if (_hoveredIndex == index) {
                      _hoveredIndex = null;
                    }
                  });
                },
                onTap: () {
                  card.onTap?.call();
                  widget.onCardTap?.call(index);
                },
              ),
            );
          }),
        );
      },
    );
  }
}

class _FocusCardTile extends StatelessWidget {
  const _FocusCardTile({
    required this.index,
    required this.data,
    required this.isHovered,
    required this.isUnfocused,
    required this.borderRadius,
    required this.blurAmount,
    required this.unfocusedScale,
    required this.unfocusedOpacity,
    required this.duration,
    required this.onHoverChanged,
    required this.onTap,
  });

  static const _fallbackPalettes = <List<Color>>[
    [Color(0xFF0F172A), Color(0xFF1D4ED8), Color(0xFF38BDF8)],
    [Color(0xFF1E1B4B), Color(0xFF6D28D9), Color(0xFFEC4899)],
    [Color(0xFF064E3B), Color(0xFF059669), Color(0xFF34D399)],
    [Color(0xFF451A03), Color(0xFFD97706), Color(0xFFFBBF24)],
    [Color(0xFF18181B), Color(0xFF3F3F46), Color(0xFF71717A)],
    [Color(0xFF3B0764), Color(0xFF9333EA), Color(0xFF22D3EE)],
  ];

  final int index;
  final FocusCardData data;
  final bool isHovered;
  final bool isUnfocused;
  final double borderRadius;
  final double blurAmount;
  final double unfocusedScale;
  final double unfocusedOpacity;
  final Duration duration;
  final ValueChanged<bool> onHoverChanged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final effectiveDuration = disableAnimations ? Duration.zero : duration;
    final radius = BorderRadius.circular(borderRadius);
    final palette = data.gradientColors ??
        _fallbackPalettes[index % _fallbackPalettes.length];

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHoverChanged(true),
      onExit: (_) => onHoverChanged(false),
      child: GestureDetector(
        onTap: onTap,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: isUnfocused ? 1.0 : 0.0),
          duration: effectiveDuration,
          curve: Curves.easeOutCubic,
          builder: (context, blurT, child) {
            final sigma = blurAmount * blurT;
            final scale = 1.0 + (unfocusedScale - 1.0) * blurT;
            final opacity = 1.0 + (unfocusedOpacity - 1.0) * blurT;

            Widget content = child!;
            if (sigma > 0.05) {
              content = ImageFiltered(
                imageFilter: ui.ImageFilter.blur(
                  sigmaX: sigma,
                  sigmaY: sigma,
                  tileMode: TileMode.clamp,
                ),
                child: content,
              );
            }

            return Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: scale,
                child: content,
              ),
            );
          },
          child: AnimatedContainer(
            duration: effectiveDuration,
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: isHovered
                    ? theme.foreground.withValues(alpha: 0.35)
                    : theme.border,
                width: isHovered ? 1.25 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: isHovered
                        ? (theme.isDark ? 0.45 : 0.16)
                        : (theme.isDark ? 0.22 : 0.06),
                  ),
                  blurRadius: isHovered ? 24 : 12,
                  offset: Offset(0, isHovered ? 10 : 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Background media / custom child / gradient artwork.
                  if (data.child != null)
                    data.child!
                  else if (data.imageProvider != null)
                    Image(
                      image: data.imageProvider!,
                      fit: BoxFit.cover,
                    )
                  else
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: palette,
                        ),
                      ),
                    ),

                  // Optional top-left pill badge.
                  if (data.badge != null)
                    Positioned(
                      top: 14,
                      left: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.48),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                        child: Text(
                          data.badge!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),

                  // Hover dark scrim + rising title overlay.
                  AnimatedOpacity(
                    opacity: isHovered ? 1.0 : 0.0,
                    duration: effectiveDuration,
                    curve: Curves.easeOutCubic,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.25),
                            Colors.black.withValues(alpha: 0.82),
                          ],
                          stops: const [0.35, 0.65, 1.0],
                        ),
                      ),
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: AnimatedSlide(
                            offset: isHovered
                                ? Offset.zero
                                : const Offset(0, 0.25),
                            duration: effectiveDuration,
                            curve: Curves.easeOutCubic,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  data.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                if (data.subtitle != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    data.subtitle!,
                                    style: TextStyle(
                                      color: Colors.white
                                          .withValues(alpha: 0.78),
                                      fontSize: 13,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
