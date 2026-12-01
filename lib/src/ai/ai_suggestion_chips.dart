import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Layout presentation mode for [AiSuggestionChips].
enum AiSuggestionLayout {
  /// Compact horizontal-wrapping follow-up chips.
  chips,

  /// Structured prompt starter cards with title, subtitle, and hover arrow.
  cards,
}

/// Descriptor for a prompt starter or follow-up suggestion in [AiSuggestionChips].
@immutable
class AiSuggestionItem {
  const AiSuggestionItem({
    required this.title,
    this.subtitle,
    this.prompt,
    this.icon,
    this.tag,
  });

  final String title;
  final String? subtitle;

  /// Prompt payload forwarded when selected; defaults to [title] if omitted.
  final String? prompt;
  final IconData? icon;
  final String? tag;

  String get effectivePrompt => prompt ?? title;
}

/// Perplexity / Gemini-inspired prompt starter cards and follow-up suggestion
/// chips with staggered fade-in entrance, pointer-tracking radial glow wash,
/// tinted icon micro-badges, and animated hover arrows.
class AiSuggestionChips extends StatefulWidget {
  const AiSuggestionChips({
    super.key,
    required this.items,
    required this.onSelected,
    this.layout = AiSuggestionLayout.chips,
    this.spacing = 8,
    this.runSpacing = 8,
    this.cardWidth = 240,
    this.staggerDuration = const Duration(milliseconds: 55),
    this.itemFadeDuration = const Duration(milliseconds: 280),
  });

  final List<AiSuggestionItem> items;
  final ValueChanged<AiSuggestionItem>? onSelected;
  final AiSuggestionLayout layout;
  final double spacing;
  final double runSpacing;
  final double cardWidth;
  final Duration staggerDuration;
  final Duration itemFadeDuration;

  @override
  State<AiSuggestionChips> createState() => _AiSuggestionChipsState();
}

class _AiSuggestionChipsState extends State<AiSuggestionChips>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;

  Duration get _totalDuration {
    if (widget.items.isEmpty) return widget.itemFadeDuration;
    final staggerMs =
        (widget.items.length - 1) * widget.staggerDuration.inMilliseconds;
    return Duration(
      milliseconds: staggerMs + widget.itemFadeDuration.inMilliseconds,
    );
  }

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: _totalDuration,
    )..forward();
  }

  @override
  void didUpdateWidget(covariant AiSuggestionChips oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _entranceController.duration = _totalDuration;
      _entranceController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  Animation<double> _itemAnimation(int index) {
    final totalMs = _totalDuration.inMilliseconds;
    if (totalMs <= 0) return const AlwaysStoppedAnimation<double>(1.0);

    final start =
        (index * widget.staggerDuration.inMilliseconds / totalMs).clamp(0.0, 0.9);
    final end = ((index * widget.staggerDuration.inMilliseconds +
                widget.itemFadeDuration.inMilliseconds) /
            totalMs)
        .clamp(start + 0.05, 1.0);

    return CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Wrap(
      spacing: widget.spacing,
      runSpacing: widget.runSpacing,
      children: [
        for (var i = 0; i < widget.items.length; i++)
          _StaggeredEntranceItem(
            animation: disableAnimations
                ? const AlwaysStoppedAnimation<double>(1.0)
                : _itemAnimation(i),
            disableAnimations: disableAnimations,
            child: widget.layout == AiSuggestionLayout.cards
                ? _SuggestionCard(
                    item: widget.items[i],
                    index: i,
                    width: widget.cardWidth,
                    onTap: widget.onSelected != null
                        ? () => widget.onSelected!(widget.items[i])
                        : null,
                  )
                : _SuggestionChip(
                    item: widget.items[i],
                    index: i,
                    onTap: widget.onSelected != null
                        ? () => widget.onSelected!(widget.items[i])
                        : null,
                  ),
          ),
      ],
    );
  }
}

class _StaggeredEntranceItem extends StatelessWidget {
  const _StaggeredEntranceItem({
    required this.animation,
    required this.disableAnimations,
    required this.child,
  });

  final Animation<double> animation;
  final bool disableAnimations;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (disableAnimations) return child;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = animation.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 10),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _RadialGlowPainter extends CustomPainter {
  const _RadialGlowPainter({
    required this.center,
    required this.primary,
    required this.secondary,
    required this.opacity,
    required this.radiusFactor,
  });

  final Offset? center;
  final Color primary;
  final Color secondary;
  final double opacity;
  final double radiusFactor;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0.005 || size.isEmpty) return;
    final focus = center ?? Offset(size.width * 0.25, size.height * 0.25);
    final radius = size.longestSide * radiusFactor;
    final rect = Rect.fromCircle(center: focus, radius: radius);

    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          primary.withValues(alpha: opacity),
          secondary.withValues(alpha: opacity * 0.42),
          primary.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.48, 1.0],
      ).createShader(rect);

    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _RadialGlowPainter oldDelegate) =>
      oldDelegate.center != center ||
      oldDelegate.opacity != opacity ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary;
}

class _SuggestionChip extends StatefulWidget {
  const _SuggestionChip({
    required this.item,
    required this.index,
    this.onTap,
  });

  final AiSuggestionItem item;
  final int index;
  final VoidCallback? onTap;

  @override
  State<_SuggestionChip> createState() => _SuggestionChipState();
}

class _SuggestionChipState extends State<_SuggestionChip> {
  bool _hovered = false;
  bool _pressed = false;
  Offset? _pointerPos;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 150);

    final accent = widget.index.isEven ? ai.cyan : ai.violet;
    final secondary = widget.index.isEven ? ai.violet : ai.emerald;
    final iconFg = theme.isDark
        ? Color.lerp(accent, Colors.white, 0.22)!
        : Color.lerp(accent, Colors.black, 0.22)!;

    final baseBg = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark ? 0.5 : 0.25,
    )!;
    final hoverBg = Color.lerp(
      theme.surfaceElevated,
      accent,
      theme.isDark ? 0.10 : 0.06,
    )!;

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (event) => setState(() {
        _hovered = true;
        _pointerPos = event.localPosition;
      }),
      onHover: (event) {
        if (!_hovered) {
          setState(() {
            _hovered = true;
            _pointerPos = event.localPosition;
          });
        } else {
          setState(() => _pointerPos = event.localPosition);
        }
      },
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
        _pointerPos = null;
      }),
      child: GestureDetector(
        onTapDown: widget.onTap != null
            ? (_) => setState(() => _pressed = true)
            : null,
        onTapUp: widget.onTap != null
            ? (_) => setState(() => _pressed = false)
            : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1.0,
          duration: duration,
          child: AnimatedContainer(
            duration: duration,
            decoration: BoxDecoration(
              color: _hovered ? hoverBg : baseBg,
              borderRadius: theme.borderRadiusMd,
              border: Border.all(
                color: _hovered
                    ? accent.withValues(alpha: theme.isDark ? 0.62 : 0.48)
                    : Color.lerp(
                        theme.border,
                        accent,
                        theme.isDark ? 0.16 : 0.12,
                      )!,
              ),
              boxShadow: _hovered
                  ? [
                      BoxShadow(
                        color: accent.withValues(
                          alpha: theme.isDark ? 0.20 : 0.10,
                        ),
                        blurRadius: 12,
                        spreadRadius: -1,
                      ),
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                (theme.radiusMd - 1).clamp(0.0, 999.0),
              ),
              child: CustomPaint(
                painter: _RadialGlowPainter(
                  center: _pointerPos,
                  primary: accent,
                  secondary: secondary,
                  opacity: _hovered ? (theme.isDark ? 0.22 : 0.13) : 0.0,
                  radiusFactor: 0.9,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(7.5, 6, 10, 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.item.icon != null) ...[
                        AnimatedContainer(
                          duration: duration,
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: accent.withValues(
                              alpha: _hovered
                                  ? (theme.isDark ? 0.24 : 0.18)
                                  : (theme.isDark ? 0.14 : 0.11),
                            ),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: accent.withValues(
                                alpha: _hovered
                                    ? (theme.isDark ? 0.48 : 0.36)
                                    : (theme.isDark ? 0.26 : 0.20),
                              ),
                              width: 0.8,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            widget.item.icon,
                            size: 13,
                            color: iconFg,
                          ),
                        ),
                        const SizedBox(width: 7.5),
                      ],
                      Flexible(
                        child: Text(
                          widget.item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.foreground,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      AnimatedSlide(
                        offset: _hovered ? const Offset(0.18, 0) : Offset.zero,
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 13.5,
                          color: _hovered
                              ? iconFg
                              : theme.mutedForeground.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SuggestionCard extends StatefulWidget {
  const _SuggestionCard({
    required this.item,
    required this.index,
    required this.width,
    this.onTap,
  });

  final AiSuggestionItem item;
  final int index;
  final double width;
  final VoidCallback? onTap;

  @override
  State<_SuggestionCard> createState() => _SuggestionCardState();
}

class _SuggestionCardState extends State<_SuggestionCard> {
  bool _hovered = false;
  bool _pressed = false;
  Offset? _pointerPos;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 160);

    final accent = widget.index.isEven ? ai.cyan : ai.violet;
    final secondary = widget.index.isEven ? ai.violet : ai.emerald;
    final iconFg = theme.isDark
        ? Color.lerp(accent, Colors.white, 0.24)!
        : Color.lerp(accent, Colors.black, 0.24)!;

    final baseBg = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark ? 0.55 : 0.30,
    )!;
    final hoverBg = Color.lerp(
      theme.surfaceElevated,
      accent,
      theme.isDark ? 0.09 : 0.05,
    )!;

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (event) => setState(() {
        _hovered = true;
        _pointerPos = event.localPosition;
      }),
      onHover: (event) {
        if (!_hovered) {
          setState(() {
            _hovered = true;
            _pointerPos = event.localPosition;
          });
        } else {
          setState(() => _pointerPos = event.localPosition);
        }
      },
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
        _pointerPos = null;
      }),
      child: GestureDetector(
        onTapDown: widget.onTap != null
            ? (_) => setState(() => _pressed = true)
            : null,
        onTapUp: widget.onTap != null
            ? (_) => setState(() => _pressed = false)
            : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: _pressed ? 0.985 : 1.0,
          duration: duration,
          child: AnimatedContainer(
            duration: duration,
            width: widget.width,
            decoration: BoxDecoration(
              color: _hovered ? hoverBg : baseBg,
              borderRadius: theme.borderRadiusMd,
              border: Border.all(
                color: _hovered
                    ? accent.withValues(alpha: theme.isDark ? 0.62 : 0.48)
                    : Color.lerp(
                        theme.border,
                        accent,
                        theme.isDark ? 0.16 : 0.12,
                      )!,
              ),
              boxShadow: _hovered
                  ? [
                      BoxShadow(
                        color: accent.withValues(
                          alpha: theme.isDark ? 0.20 : 0.10,
                        ),
                        blurRadius: 16,
                        spreadRadius: -2,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                (theme.radiusMd - 1).clamp(0.0, 999.0),
              ),
              child: CustomPaint(
                painter: _RadialGlowPainter(
                  center: _pointerPos,
                  primary: accent,
                  secondary: secondary,
                  opacity: _hovered ? (theme.isDark ? 0.20 : 0.12) : 0.0,
                  radiusFactor: 0.95,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                if (widget.item.icon != null)
                                  AnimatedContainer(
                                    duration: duration,
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: accent.withValues(
                                        alpha: _hovered
                                            ? (theme.isDark ? 0.24 : 0.16)
                                            : (theme.isDark ? 0.14 : 0.11),
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        theme.radiusSm,
                                      ),
                                      border: Border.all(
                                        color: accent.withValues(
                                          alpha: _hovered
                                              ? (theme.isDark ? 0.50 : 0.38)
                                              : (theme.isDark ? 0.28 : 0.22),
                                        ),
                                      ),
                                      boxShadow: _hovered && theme.isDark
                                          ? [
                                              BoxShadow(
                                                color: accent.withValues(
                                                  alpha: 0.22,
                                                ),
                                                blurRadius: 8,
                                              ),
                                            ]
                                          : null,
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      widget.item.icon,
                                      size: 15,
                                      color: iconFg,
                                    ),
                                  ),
                                if (widget.item.tag != null) ...[
                                  if (widget.item.icon != null)
                                    const SizedBox(width: 8),
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6.5,
                                        vertical: 2.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: accent.withValues(
                                          alpha: theme.isDark ? 0.13 : 0.09,
                                        ),
                                        borderRadius: BorderRadius.circular(5),
                                        border: Border.all(
                                          color: accent.withValues(
                                            alpha: theme.isDark ? 0.30 : 0.22,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        widget.item.tag!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: iconFg,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          AnimatedContainer(
                            duration: duration,
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: _hovered
                                  ? accent.withValues(
                                      alpha: theme.isDark ? 0.18 : 0.12,
                                    )
                                  : accent.withValues(alpha: 0.0),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: AnimatedSlide(
                              offset:
                                  _hovered ? const Offset(0.14, 0) : Offset.zero,
                              duration: duration,
                              curve: Curves.easeOutCubic,
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                size: 14,
                                color: _hovered
                                    ? iconFg
                                    : theme.mutedForeground
                                        .withValues(alpha: 0.55),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 11),
                      Text(
                        widget.item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.foreground,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.32,
                          letterSpacing: -0.1,
                        ),
                      ),
                      if (widget.item.subtitle != null) ...[
                        const SizedBox(height: 4.5),
                        Text(
                          widget.item.subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.mutedForeground,
                            fontSize: 12,
                            height: 1.42,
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
      ),
    );
  }
}
