import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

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

/// Prompt starter cards / follow-up suggestion chips with staggered fade-in
/// entrance and crisp hover border emphasis.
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
                    width: widget.cardWidth,
                    onTap: widget.onSelected != null
                        ? () => widget.onSelected!(widget.items[i])
                        : null,
                  )
                : _SuggestionChip(
                    item: widget.items[i],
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

class _SuggestionChip extends StatefulWidget {
  const _SuggestionChip({
    required this.item,
    this.onTap,
  });

  final AiSuggestionItem item;
  final VoidCallback? onTap;

  @override
  State<_SuggestionChip> createState() => _SuggestionChipState();
}

class _SuggestionChipState extends State<_SuggestionChip> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 140);

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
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
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: _hovered ? theme.surfaceHover : theme.surface,
              borderRadius: theme.borderRadiusMd,
              border: Border.all(
                color: _hovered
                    ? theme.primary.withValues(alpha: theme.isDark ? 0.55 : 0.45)
                    : theme.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.item.icon != null) ...[
                  Icon(
                    widget.item.icon,
                    size: 14,
                    color: _hovered ? theme.primary : theme.mutedForeground,
                  ),
                  const SizedBox(width: 7),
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
                const SizedBox(width: 6),
                AnimatedSlide(
                  offset: _hovered ? const Offset(0.15, 0) : Offset.zero,
                  duration: duration,
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 13,
                    color: _hovered ? theme.foreground : theme.mutedForeground,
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

class _SuggestionCard extends StatefulWidget {
  const _SuggestionCard({
    required this.item,
    required this.width,
    this.onTap,
  });

  final AiSuggestionItem item;
  final double width;
  final VoidCallback? onTap;

  @override
  State<_SuggestionCard> createState() => _SuggestionCardState();
}

class _SuggestionCardState extends State<_SuggestionCard> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 150);

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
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
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: _hovered ? theme.surfaceHover : theme.surface,
              borderRadius: theme.borderRadiusMd,
              border: Border.all(
                color: _hovered
                    ? theme.primary.withValues(alpha: theme.isDark ? 0.55 : 0.45)
                    : theme.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    if (widget.item.icon != null)
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: _hovered
                              ? theme.primary.withValues(
                                  alpha: theme.isDark ? 0.18 : 0.10,
                                )
                              : theme.surfaceElevated,
                          borderRadius: BorderRadius.circular(theme.radiusSm),
                          border: Border.all(
                            color: _hovered
                                ? theme.primary.withValues(alpha: 0.35)
                                : theme.border,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          widget.item.icon,
                          size: 14.5,
                          color: _hovered ? theme.primary : theme.foreground,
                        ),
                      ),
                    if (widget.item.tag != null) ...[
                      if (widget.item.icon != null) const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.surfaceElevated,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: theme.border),
                        ),
                        child: Text(
                          widget.item.tag!,
                          style: TextStyle(
                            color: theme.mutedForeground,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    AnimatedOpacity(
                      opacity: _hovered ? 1.0 : 0.45,
                      duration: duration,
                      child: Icon(
                        Icons.north_east_rounded,
                        size: 14,
                        color:
                            _hovered ? theme.foreground : theme.mutedForeground,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  widget.item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.foreground,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                    letterSpacing: -0.1,
                  ),
                ),
                if (widget.item.subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    widget.item.subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.mutedForeground,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
