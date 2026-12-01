import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Data model for a single editorial showcase card in [AppleCardsCarousel].
@immutable
class AppleCardData {
  const AppleCardData({
    required this.category,
    required this.title,
    this.gradientColors,
    this.accentColor,
    this.artwork,
    this.detailContent,
  });

  /// Short eyebrow category label displayed at top-left (e.g. `"Artificial Intelligence"`).
  final String category;

  /// Bold editorial headline displayed beneath [category].
  final String title;

  /// Background gradient stops for the card artwork canvas.
  final List<Color>? gradientColors;

  /// Accent color for subtle atmospheric glow & highlights.
  final Color? accentColor;

  /// Optional custom foreground/background visual artwork widget inside the card.
  final Widget? artwork;

  /// Optional rich content rendered inside the expanded detail modal when the
  /// card is tapped. When null, a clean editorial article layout is rendered.
  final Widget? detailContent;
}

/// Editorial horizontal card carousel with animated modal expansion inspired by
/// Aceternity UI's Apple Cards Carousel.
///
/// Renders a smooth horizontal track of tall rounded cards with crisp `←` / `→`
/// circular navigation controls anchored below-right. Tapping any card opens a
/// full animated editorial modal sheet with blurred backdrop and ESC/backdrop
/// dismissal.
class AppleCardsCarousel extends StatefulWidget {
  const AppleCardsCarousel({
    super.key,
    required this.cards,
    this.cardWidth = 264.0,
    this.cardHeight = 388.0,
    this.spacing = 16.0,
    this.borderRadius = 26.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 16.0),
    this.onCardTap,
  });

  final List<AppleCardData> cards;

  /// Width of each editorial card.
  final double cardWidth;

  /// Height of each editorial card.
  final double cardHeight;

  /// Horizontal spacing between cards.
  final double spacing;

  /// Corner radius of each card.
  final double borderRadius;

  /// Horizontal padding around the scrollable track.
  final EdgeInsetsGeometry padding;

  /// Optional callback invoked when a card is tapped (in addition to opening
  /// the modal detail view).
  final ValueChanged<int>? onCardTap;

  @override
  State<AppleCardsCarousel> createState() => _AppleCardsCarouselState();
}

class _AppleCardsCarouselState extends State<AppleCardsCarousel>
    with SingleTickerProviderStateMixin {
  late final ScrollController _scrollController;
  late final AnimationController _entranceController;

  bool _canScrollLeft = false;
  bool _canScrollRight = true;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_syncScrollButtons);
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    )..forward();

    WidgetsBinding.instance.addPostFrameCallback((_) => _syncScrollButtons());
  }

  @override
  void didUpdateWidget(AppleCardsCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cards.length != widget.cards.length ||
        oldWidget.cardWidth != widget.cardWidth ||
        oldWidget.spacing != widget.spacing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncScrollButtons());
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_syncScrollButtons)
      ..dispose();
    _entranceController.dispose();
    super.dispose();
  }

  void _syncScrollButtons() {
    if (!mounted || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final left = pos.pixels > 2.0;
    final right = pos.pixels < pos.maxScrollExtent - 2.0;
    if (left != _canScrollLeft || right != _canScrollRight) {
      setState(() {
        _canScrollLeft = left;
        _canScrollRight = right;
      });
    }
  }

  void _scrollBy(int direction) {
    if (!_scrollController.hasClients) return;
    final step = widget.cardWidth + widget.spacing;
    final target = (_scrollController.offset + direction * step).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _scrollController.jumpTo(target);
    } else {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _openCardModal(BuildContext context, int index) {
    widget.onCardTap?.call(index);
    final card = widget.cards[index];
    final bits = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss card detail',
      barrierColor: Colors.black.withValues(alpha: 0.56),
      transitionDuration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 340),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return _AppleCardDetailModal(
          card: card,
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
            sigmaX: 10.0 * curved.value,
            sigmaY: 10.0 * curved.value,
          ),
          child: FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.06),
                end: Offset.zero,
              ).animate(curved),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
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
    if (widget.cards.isEmpty) return const SizedBox.shrink();
    final bits = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: widget.cardHeight + 16.0,
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: (_) {
              _syncScrollButtons();
              return false;
            },
            child: ListView.separated(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: widget.padding.add(
                const EdgeInsets.symmetric(vertical: 8.0),
              ),
              itemCount: widget.cards.length,
              separatorBuilder: (_, _) => SizedBox(width: widget.spacing),
              itemBuilder: (context, index) {
                final card = widget.cards[index];
                final delay = (index * 0.1).clamp(0.0, 0.55);
                final end = (delay + 0.45).clamp(0.0, 1.0);
                final cardAnim = disableAnimations
                    ? const AlwaysStoppedAnimation<double>(1.0)
                    : CurvedAnimation(
                        parent: _entranceController,
                        curve: Interval(delay, end, curve: Curves.easeOutCubic),
                      );

                return AnimatedBuilder(
                  animation: cardAnim,
                  builder: (context, child) {
                    return Opacity(
                      opacity: cardAnim.value,
                      child: Transform.translate(
                        offset: Offset(0, (1.0 - cardAnim.value) * 20.0),
                        child: child,
                      ),
                    );
                  },
                  child: _AppleEditorialCard(
                    card: card,
                    index: index,
                    width: widget.cardWidth,
                    height: widget.cardHeight,
                    borderRadius: widget.borderRadius,
                    onTap: () => _openCardModal(context, index),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Bottom-right circular ← / → navigation buttons
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _CarouselNavButton(
                icon: Icons.arrow_back_rounded,
                enabled: _canScrollLeft,
                bits: bits,
                tooltip: 'Previous',
                onTap: () => _scrollBy(-1),
              ),
              const SizedBox(width: 10),
              _CarouselNavButton(
                icon: Icons.arrow_forward_rounded,
                enabled: _canScrollRight,
                bits: bits,
                tooltip: 'Next',
                onTap: () => _scrollBy(1),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AppleEditorialCard extends StatefulWidget {
  const _AppleEditorialCard({
    required this.card,
    required this.index,
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.onTap,
  });

  final AppleCardData card;
  final int index;
  final double width;
  final double height;
  final double borderRadius;
  final VoidCallback onTap;

  @override
  State<_AppleEditorialCard> createState() => _AppleEditorialCardState();
}

class _AppleEditorialCardState extends State<_AppleEditorialCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = _resolvePalette(widget.card, widget.index);
    final accent = widget.card.accentColor ?? palette.last;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _isHovered && !disableAnimations ? 1.02 : 1.0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: palette,
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: _isHovered ? 0.24 : 0.11),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: _isHovered ? 0.34 : 0.20,
                  ),
                  blurRadius: _isHovered ? 26 : 16,
                  offset: Offset(0, _isHovered ? 12 : 8),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Built-in architectural orb artwork or custom artwork
                widget.card.artwork ??
                    _EditorialArtworkBackdrop(
                      accent: accent,
                      seed: widget.index,
                    ),

                // Top dark readability scrim (Apple editorial pattern)
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.56),
                          Colors.black.withValues(alpha: 0.14),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.42, 0.72],
                      ),
                    ),
                  ),
                ),

                // Top-left category & title
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.card.category,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.85),
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.card.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 22.0,
                          fontWeight: FontWeight.w700,
                          height: 1.18,
                          letterSpacing: -0.5,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),

                // Subtle bottom-right "+" circular affordance
                Positioned(
                  right: 18,
                  bottom: 18,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(
                        alpha: _isHovered ? 0.72 : 0.46,
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(
                          alpha: _isHovered ? 0.36 : 0.18,
                        ),
                      ),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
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

class _CarouselNavButton extends StatefulWidget {
  const _CarouselNavButton({
    required this.icon,
    required this.enabled,
    required this.bits,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final BitsThemeData bits;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_CarouselNavButton> createState() => _CarouselNavButtonState();
}

class _CarouselNavButtonState extends State<_CarouselNavButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.enabled
        ? (_hovered ? widget.bits.surfaceHover : widget.bits.surfaceElevated)
        : widget.bits.surface.withValues(alpha: 0.5);

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: widget.enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.enabled ? widget.onTap : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bg,
              border: Border.all(
                color: widget.enabled
                    ? (_hovered ? widget.bits.borderStrong : widget.bits.border)
                    : widget.bits.border.withValues(alpha: 0.45),
              ),
            ),
            child: Icon(
              widget.icon,
              size: 18,
              color: widget.enabled
                  ? widget.bits.foreground
                  : widget.bits.mutedForeground.withValues(alpha: 0.4),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppleCardDetailModal extends StatelessWidget {
  const _AppleCardDetailModal({
    required this.card,
    required this.index,
    required this.bits,
  });

  final AppleCardData card;
  final int index;
  final BitsThemeData bits;

  @override
  Widget build(BuildContext context) {
    final palette = _resolvePalette(card, index);
    final accent = card.accentColor ?? palette.last;
    final size = MediaQuery.sizeOf(context);
    final dialogWidth = math.min(size.width - 32.0, 680.0);
    final maxDialogHeight = math.min(size.height - 64.0, 640.0);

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
              width: dialogWidth,
              constraints: BoxConstraints(maxHeight: maxDialogHeight),
              decoration: BoxDecoration(
                color: bits.surface,
                borderRadius: BorderRadius.circular(28.0),
                border: Border.all(color: bits.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.42),
                    blurRadius: 48,
                    offset: const Offset(0, 20),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Top header & close button
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28, 22, 20, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                card.category,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: bits.primary,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                card.title,
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  height: 1.15,
                                  letterSpacing: -0.7,
                                  color: bits.foreground,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        _ModalCloseButton(
                          bits: bits,
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                      ],
                    ),
                  ),

                  // Scrollable body
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Hero artwork preview banner
                          Container(
                            height: 200,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: palette,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: card.artwork ??
                                _EditorialArtworkBackdrop(
                                  accent: accent,
                                  seed: index,
                                ),
                          ),
                          const SizedBox(height: 22),

                          // Rich detail content
                          card.detailContent ??
                              Container(
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                  color: bits.surfaceElevated,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: bits.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Designed for effortless clarity.',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: bits.foreground,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Every surface, transition, and typographic hierarchy is calibrated to keep focus on what matters most. Fluid motion curves respond instantaneously to gesture velocity while preserving visual calm across light and dark environments.',
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        height: 1.6,
                                        color: bits.mutedForeground,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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

class _ModalCloseButton extends StatefulWidget {
  const _ModalCloseButton({required this.bits, required this.onTap});

  final BitsThemeData bits;
  final VoidCallback onTap;

  @override
  State<_ModalCloseButton> createState() => _ModalCloseButtonState();
}

class _ModalCloseButtonState extends State<_ModalCloseButton> {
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
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _hovered
                ? widget.bits.surfaceHover
                : widget.bits.surfaceElevated,
            border: Border.all(color: widget.bits.border),
          ),
          child: Icon(
            Icons.close_rounded,
            size: 18,
            color: widget.bits.foreground,
          ),
        ),
      ),
    );
  }
}

class _EditorialArtworkBackdrop extends StatelessWidget {
  const _EditorialArtworkBackdrop({
    required this.accent,
    required this.seed,
  });

  final Color accent;
  final int seed;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _EditorialArtPainter(accent: accent, seed: seed),
    );
  }
}

class _EditorialArtPainter extends CustomPainter {
  const _EditorialArtPainter({required this.accent, required this.seed});

  final Color accent;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * (0.28 + (seed % 3) * 0.22);
    final cy = size.height * 0.72;
    final r = math.max(size.width, size.height) * 0.55;

    // Soft atmospheric orb
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: 0.45),
            accent.withValues(alpha: 0.12),
            Colors.transparent,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
    );

    // Architectural concentric arcs
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = Colors.white.withValues(alpha: 0.12);
    for (var i = 1; i <= 4; i++) {
      canvas.drawCircle(
        Offset(size.width * 0.5, size.height * 0.76),
        size.width * (0.18 * i),
        ringPaint,
      );
    }

    // Subtle specular diagonal ribbon
    final ribbonRect = Rect.fromLTWH(
      -size.width * 0.2,
      size.height * 0.48,
      size.width * 1.4,
      size.height * 0.22,
    );
    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.6);
    canvas.rotate(-0.26 + (seed % 2) * 0.12);
    canvas.translate(-size.width * 0.5, -size.height * 0.6);
    canvas.drawRect(
      ribbonRect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            Colors.white.withValues(alpha: 0.08),
            Colors.transparent,
          ],
        ).createShader(ribbonRect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EditorialArtPainter oldDelegate) {
    return oldDelegate.accent != accent || oldDelegate.seed != seed;
  }
}

List<Color> _resolvePalette(AppleCardData card, int index) {
  if (card.gradientColors != null && card.gradientColors!.length >= 2) {
    return card.gradientColors!;
  }
  if (card.accentColor != null) {
    return [
      Color.lerp(const Color(0xFF0B0D14), card.accentColor!, 0.24)!,
      Color.lerp(const Color(0xFF141824), card.accentColor!, 0.55)!,
    ];
  }
  const curated = [
    [Color(0xFF101828), Color(0xFF1E3A8A), Color(0xFF38BDF8)],
    [Color(0xFF181028), Color(0xFF4C1D95), Color(0xFFC084FC)],
    [Color(0xFF0E1D1B), Color(0xFF115E59), Color(0xFF2DD4BF)],
    [Color(0xFF241216), Color(0xFF881337), Color(0xFFFB7185)],
    [Color(0xFF1F1810), Color(0xFF92400E), Color(0xFFFBBF24)],
  ];
  return curated[index % curated.length];
}
