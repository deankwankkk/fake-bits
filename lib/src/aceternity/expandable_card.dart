import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Data model for an interactive row in [ExpandableCardList].
@immutable
class ExpandableCardItem {
  const ExpandableCardItem({
    required this.title,
    required this.subtitle,
    required this.description,
    this.ctaText = 'View',
    this.onCtaTap,
    this.thumbnail,
    this.accentColor,
    this.gradientColors,
    this.icon,
    this.detailContent,
    this.tag,
  });

  /// Primary row title.
  final String title;

  /// Secondary subtitle displayed beneath [title].
  final String subtitle;

  /// Expanded body description displayed inside the opened detail card.
  final String description;

  /// Label for the trailing CTA pill button (default `'View'`).
  final String ctaText;

  /// Optional callback invoked when the CTA button inside the expanded card is
  /// tapped.
  final VoidCallback? onCtaTap;

  /// Optional custom thumbnail artwork widget. When null, a curated gradient +
  /// geometric icon thumbnail is rendered.
  final Widget? thumbnail;

  /// Accent color used for fallback thumbnail gradients and highlights.
  final Color? accentColor;

  /// Optional custom gradient stops for the fallback thumbnail and hero banner.
  final List<Color>? gradientColors;

  /// Optional icon displayed inside the fallback thumbnail artwork.
  final IconData? icon;

  /// Optional additional rich content rendered beneath [description] inside the
  /// expanded overlay card.
  final Widget? detailContent;

  /// Optional badge tag displayed on the hero artwork inside the expanded card.
  final String? tag;
}

/// Interactive expandable card list inspired by Aceternity UI's Expandable Card.
///
/// Renders a clean vertical list of media/feature rows with rounded thumbnail
/// art, title, subtitle, and pill CTA. Tapping any row smoothly morphs open an
/// expanded rich overlay card with hero artwork header, description body, CTA
/// button, blurred backdrop click dismissal, and `ESC` keyboard dismissal.
class ExpandableCardList extends StatefulWidget {
  const ExpandableCardList({
    super.key,
    required this.items,
    this.onItemTap,
    this.spacing = 8.0,
    this.borderRadius = 16.0,
    this.maxWidth = 640.0,
  });

  final List<ExpandableCardItem> items;

  /// Optional callback invoked with the tapped item index when a row opens.
  final ValueChanged<int>? onItemTap;

  /// Vertical spacing between list rows (default `8.0`).
  final double spacing;

  /// Corner radius for each list row (default `16.0`).
  final double borderRadius;

  /// Maximum width of the centered card list (default `640.0`).
  final double? maxWidth;

  @override
  State<ExpandableCardList> createState() => _ExpandableCardListState();
}

class _ExpandableCardListState extends State<ExpandableCardList> {
  final List<GlobalKey> _rowKeys = [];

  @override
  void initState() {
    super.initState();
    _syncKeys();
  }

  @override
  void didUpdateWidget(ExpandableCardList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _syncKeys();
    }
  }

  void _syncKeys() {
    _rowKeys
      ..clear()
      ..addAll(List.generate(widget.items.length, (_) => GlobalKey()));
  }

  void _openExpandedCard(BuildContext context, int index) {
    widget.onItemTap?.call(index);
    final item = widget.items[index];
    final bits = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    // Capture source row center for a subtle origin-aware launch offset.
    Offset originOffset = Offset.zero;
    final rowCtx = _rowKeys[index].currentContext;
    if (rowCtx != null) {
      final box = rowCtx.findRenderObject() as RenderBox?;
      if (box != null && box.hasSize) {
        final screenSize = MediaQuery.sizeOf(context);
        final rowCenter = box.localToGlobal(box.size.center(Offset.zero));
        final screenCenter = screenSize.center(Offset.zero);
        originOffset = Offset(
          ((rowCenter.dx - screenCenter.dx) / screenSize.width)
              .clamp(-0.22, 0.22),
          ((rowCenter.dy - screenCenter.dy) / screenSize.height)
              .clamp(-0.24, 0.24),
        );
      }
    }

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close expanded card',
      barrierColor: Colors.black.withValues(alpha: 0.54),
      transitionDuration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 320),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return _ExpandedCardOverlay(
          item: item,
          index: index,
          bits: bits,
        );
      },
      transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return BackdropFilter(
          filter: ui.ImageFilter.blur(
            sigmaX: 8.0 * curved.value,
            sigmaY: 8.0 * curved.value,
          ),
          child: FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: originOffset,
                end: Offset.zero,
              ).animate(curved),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.88, end: 1.0).animate(curved),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    final bits = BitsTheme.of(context);

    Widget list = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.items.length; i++) ...[
          _ExpandableRowTile(
            key: _rowKeys[i],
            item: widget.items[i],
            index: i,
            borderRadius: widget.borderRadius,
            bits: bits,
            onTap: () => _openExpandedCard(context, i),
          ),
          if (i < widget.items.length - 1) SizedBox(height: widget.spacing),
        ],
      ],
    );

    if (widget.maxWidth != null) {
      list = Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: widget.maxWidth!),
          child: list,
        ),
      );
    }

    return list;
  }
}

class _ExpandableRowTile extends StatefulWidget {
  const _ExpandableRowTile({
    super.key,
    required this.item,
    required this.index,
    required this.borderRadius,
    required this.bits,
    required this.onTap,
  });

  final ExpandableCardItem item;
  final int index;
  final double borderRadius;
  final BitsThemeData bits;
  final VoidCallback onTap;

  @override
  State<_ExpandableRowTile> createState() => _ExpandableRowTileState();
}

class _ExpandableRowTileState extends State<_ExpandableRowTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bits = widget.bits;
    final palette = _resolveItemPalette(widget.item, widget.index);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _hovered ? bits.surfaceHover : bits.surface,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(
              color: _hovered ? bits.borderStrong : bits.border,
            ),
          ),
          child: Row(
            children: [
              // Rounded thumbnail art
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: palette,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: widget.item.thumbnail ??
                    _DefaultThumbnailArt(
                      icon: widget.item.icon ?? Icons.auto_awesome_rounded,
                      size: 24,
                    ),
              ),
              const SizedBox(width: 14),

              // Title & Subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                        color: bits.foreground,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.item.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: bits.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Signature Aceternity pill CTA shifting to accent/primary on hover
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _hovered ? bits.primary : bits.surfaceElevated,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _hovered ? bits.primary : bits.border,
                  ),
                ),
                child: Text(
                  widget.item.ctaText,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _hovered ? bits.primaryForeground : bits.foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpandedCardOverlay extends StatelessWidget {
  const _ExpandedCardOverlay({
    required this.item,
    required this.index,
    required this.bits,
  });

  final ExpandableCardItem item;
  final int index;
  final BitsThemeData bits;

  @override
  Widget build(BuildContext context) {
    final palette = _resolveItemPalette(item, index);
    final size = MediaQuery.sizeOf(context);
    final cardWidth = math.min(size.width - 32.0, 520.0);
    final maxCardHeight = math.min(size.height - 64.0, 620.0);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          Navigator.of(context).maybePop();
        },
      },
      child: Focus(
        autofocus: true,
        child: Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: cardWidth,
              constraints: BoxConstraints(maxHeight: maxCardHeight),
              decoration: BoxDecoration(
                color: bits.surface,
                borderRadius: BorderRadius.circular(26.0),
                border: Border.all(color: bits.borderStrong),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.44),
                    blurRadius: 46,
                    offset: const Offset(0, 20),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Hero header artwork with floating circular close button
                  SizedBox(
                    height: 214,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: palette,
                            ),
                          ),
                          child: item.thumbnail ??
                              _DefaultThumbnailArt(
                                icon: item.icon ?? Icons.auto_awesome_rounded,
                                size: 54,
                              ),
                        ),
                        // Soft bottom vignette
                        IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.14),
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.36),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (item.tag != null)
                          Positioned(
                            left: 18,
                            bottom: 14,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.22),
                                ),
                              ),
                              child: Text(
                                item.tag!,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          top: 14,
                          right: 14,
                          child: _OverlayCloseCircle(
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Title, Subtitle & Action Pill header row
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                  color: bits.foreground,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.subtitle,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: bits.mutedForeground,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        _OverlayCtaButton(
                          label: item.ctaText,
                          bits: bits,
                          onTap: () {
                            if (item.onCtaTap != null) {
                              item.onCtaTap!.call();
                            } else {
                              Navigator.of(context).maybePop();
                            }
                          },
                        ),
                      ],
                    ),
                  ),

                  Divider(
                    height: 1,
                    thickness: 1,
                    color: bits.border.withValues(alpha: 0.7),
                  ),

                  // Scrollable description & optional rich detail content
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.description,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.62,
                              color: bits.mutedForeground,
                            ),
                          ),
                          if (item.detailContent != null) ...[
                            const SizedBox(height: 16),
                            item.detailContent!,
                          ],
                        ],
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

class _OverlayCloseCircle extends StatefulWidget {
  const _OverlayCloseCircle({required this.onTap});
  final VoidCallback onTap;

  @override
  State<_OverlayCloseCircle> createState() => _OverlayCloseCircleState();
}

class _OverlayCloseCircleState extends State<_OverlayCloseCircle> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: _hovered ? 0.78 : 0.56),
            border: Border.all(
              color: Colors.white.withValues(alpha: _hovered ? 0.42 : 0.22),
            ),
          ),
          child: const Icon(
            Icons.close_rounded,
            size: 16,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _OverlayCtaButton extends StatefulWidget {
  const _OverlayCtaButton({
    required this.label,
    required this.bits,
    required this.onTap,
  });

  final String label;
  final BitsThemeData bits;
  final VoidCallback onTap;

  @override
  State<_OverlayCtaButton> createState() => _OverlayCtaButtonState();
}

class _OverlayCtaButtonState extends State<_OverlayCtaButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: _hovered
                ? Color.lerp(widget.bits.primary, Colors.white, 0.12)
                : widget.bits.primary,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: widget.bits.primaryForeground,
            ),
          ),
        ),
      ),
    );
  }
}

class _DefaultThumbnailArt extends StatelessWidget {
  const _DefaultThumbnailArt({
    required this.icon,
    required this.size,
  });

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Subtle geometric sheen circles
        Positioned(
          right: -size * 0.35,
          top: -size * 0.35,
          child: Container(
            width: size * 1.9,
            height: size * 1.9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.12),
            ),
          ),
        ),
        Center(
          child: Icon(
            icon,
            size: size,
            color: Colors.white.withValues(alpha: 0.92),
          ),
        ),
      ],
    );
  }
}

List<Color> _resolveItemPalette(ExpandableCardItem item, int index) {
  if (item.gradientColors != null && item.gradientColors!.length >= 2) {
    return item.gradientColors!;
  }
  if (item.accentColor != null) {
    return [
      Color.lerp(const Color(0xFF0F172A), item.accentColor!, 0.45)!,
      item.accentColor!,
    ];
  }
  const palettes = [
    [Color(0xFF1E1B4B), Color(0xFF4F46E5)],
    [Color(0xFF064E3B), Color(0xFF10B981)],
    [Color(0xFF4C0519), Color(0xFFE11D48)],
    [Color(0xFF0C4A6E), Color(0xFF0EA5E9)],
    [Color(0xFF451A03), Color(0xFFF59E0B)],
  ];
  return palettes[index % palettes.length];
}
