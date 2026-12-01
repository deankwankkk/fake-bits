import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Data model for a single card in [CardHoverEffect].
@immutable
class HoverEffectItem {
  const HoverEffectItem({
    required this.title,
    required this.description,
    this.icon,
    this.badge,
    this.linkLabel,
    this.onTap,
  });

  /// Bold card headline.
  final String title;

  /// Supporting descriptive copy beneath [title].
  final String description;

  /// Optional leading icon displayed above [title].
  final IconData? icon;

  /// Optional corner pill badge text.
  final String? badge;

  /// Optional subtle footer link text (e.g. `"Learn more"`).
  final String? linkLabel;

  /// Optional per-card tap callback.
  final VoidCallback? onTap;
}

/// Responsive card grid with a single fluidly gliding background highlight pill
/// inspired by Aceternity UI's Card Hover Effect.
///
/// As the pointer moves across cards, a single shared rounded backdrop pill
/// glides smoothly via [AnimatedPositioned] behind the active card with spring-
/// like easing, replicating Framer Motion's `layoutId="hoverBackground"`.
class CardHoverEffect extends StatefulWidget {
  const CardHoverEffect({
    super.key,
    required this.items,
    this.crossAxisCount = 3,
    this.highlightColor,
    this.spacing = 12.0,
    this.onItemTap,
    this.borderRadius = 20.0,
    this.cardHeight = 176.0,
  });

  final List<HoverEffectItem> items;

  /// Target column count on desktop widths (default `3`). Automatically adapts
  /// down to `2` or `1` columns on narrower viewports.
  final int crossAxisCount;

  /// Color of the shared sliding background highlight pill. Defaults to an
  /// adaptive tinted surface derived from [BitsTheme].
  final Color? highlightColor;

  /// Space between adjacent highlight cells (default `12.0`).
  final double spacing;

  /// Optional grid-level tap callback invoked with the tapped card's index.
  final ValueChanged<int>? onItemTap;

  /// Corner radius of each card (the outer highlight pill automatically adopts
  /// a concentric outer radius).
  final double borderRadius;

  /// Uniform height of each card cell so the gliding highlight pill aligns
  /// cleanly across rows and columns.
  final double cardHeight;

  @override
  State<CardHoverEffect> createState() => _CardHoverEffectState();
}

class _CardHoverEffectState extends State<CardHoverEffect> {
  int? _hoveredIndex;
  int _lastActiveIndex = 0;

  @override
  void didUpdateWidget(CardHoverEffect oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items.isEmpty) {
      _hoveredIndex = null;
      _lastActiveIndex = 0;
    } else {
      if (_hoveredIndex != null && _hoveredIndex! >= widget.items.length) {
        _hoveredIndex = null;
      }
      if (_lastActiveIndex >= widget.items.length) {
        _lastActiveIndex = widget.items.length - 1;
      }
    }
  }

  void _setHovered(int? index) {
    if (index == _hoveredIndex) return;
    setState(() {
      _hoveredIndex = index;
      if (index != null) {
        _lastActiveIndex = index;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    final bits = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final effectiveHighlight = widget.highlightColor ??
        (bits.isDark
            ? const Color(0xFF27272A).withValues(alpha: 0.90)
            : const Color(0xFFE2E8F0).withValues(alpha: 0.92));

    // Each cell wraps the card in a concentric padding halo so the gliding
    // highlight pill frames the hovered card cleanly (matching Aceternity).
    final cellPadding = (widget.spacing * 0.5).clamp(4.0, 12.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 900.0;

        final maxCols = widget.crossAxisCount.clamp(1, 6);
        final responsiveCols = maxW < 520.0
            ? 1
            : (maxW < 820.0 ? math.min(2, maxCols) : maxCols);
        final cols = responsiveCols.clamp(1, widget.items.length);
        final rows = (widget.items.length / cols).ceil();

        final cellWidth = maxW / cols;
        final cellHeight = widget.cardHeight + cellPadding * 2;
        final totalHeight = rows * cellHeight;

        final activeIdx = _hoveredIndex ?? _lastActiveIndex;
        final activeRow = activeIdx ~/ cols;
        final activeCol = activeIdx % cols;
        final pillLeft = activeCol * cellWidth;
        final pillTop = activeRow * cellHeight;
        final outerRadius = widget.borderRadius + cellPadding * 0.65;

        return MouseRegion(
          onExit: (_) => _setHovered(null),
          child: SizedBox(
            width: maxW,
            height: totalHeight,
            child: Stack(
              children: [
                // Single shared gliding background highlight pill
                AnimatedPositioned(
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  left: pillLeft,
                  top: pillTop,
                  width: cellWidth,
                  height: cellHeight,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      opacity: _hoveredIndex != null ? 1.0 : 0.0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: effectiveHighlight,
                          borderRadius: BorderRadius.circular(outerRadius),
                        ),
                      ),
                    ),
                  ),
                ),

                // Foreground bordered cards placed cleanly over the pill
                for (var i = 0; i < widget.items.length; i++)
                  Positioned(
                    left: (i % cols) * cellWidth,
                    top: (i ~/ cols) * cellHeight,
                    width: cellWidth,
                    height: cellHeight,
                    child: Padding(
                      padding: EdgeInsets.all(cellPadding),
                      child: _HoverGridCard(
                        item: widget.items[i],
                        isHovered: _hoveredIndex == i,
                        borderRadius: widget.borderRadius,
                        bits: bits,
                        onHoverEnter: () => _setHovered(i),
                        onTap: () {
                          widget.items[i].onTap?.call();
                          widget.onItemTap?.call(i);
                        },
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

class _HoverGridCard extends StatelessWidget {
  const _HoverGridCard({
    required this.item,
    required this.isHovered,
    required this.borderRadius,
    required this.bits,
    required this.onHoverEnter,
    required this.onTap,
  });

  final HoverEffectItem item;
  final bool isHovered;
  final double borderRadius;
  final BitsThemeData bits;
  final VoidCallback onHoverEnter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cardBg = bits.isDark ? const Color(0xFF0A0A0D) : bits.surface;
    final borderColor = isHovered ? bits.borderStrong : bits.border;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHoverEnter(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(20.0),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: borderColor,
              width: 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.icon != null || item.badge != null) ...[
                Row(
                  children: [
                    if (item.icon != null)
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: isHovered
                              ? bits.primary.withValues(alpha: 0.14)
                              : bits.surfaceElevated,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isHovered
                                ? bits.primary.withValues(alpha: 0.32)
                                : bits.border,
                          ),
                        ),
                        child: Icon(
                          item.icon,
                          size: 16,
                          color: isHovered ? bits.primary : bits.foreground,
                        ),
                      ),
                    const Spacer(),
                    if (item.badge != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: bits.surfaceElevated,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: bits.border),
                        ),
                        child: Text(
                          item.badge!,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: bits.mutedForeground,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: bits.foreground,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Text(
                  item.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: bits.mutedForeground,
                  ),
                ),
              ),
              if (item.linkLabel != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.linkLabel!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isHovered ? bits.primary : bits.mutedForeground,
                        ),
                      ),
                      const SizedBox(width: 4),
                      AnimatedSlide(
                        offset: isHovered
                            ? const Offset(0.18, 0)
                            : Offset.zero,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 13,
                          color:
                              isHovered ? bits.primary : bits.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
