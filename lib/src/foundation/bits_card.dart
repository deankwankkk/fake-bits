import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Clean shadcn-inspired surface card with optional header (title/subtitle/trailing),
/// body, footer, and interactive hover border lift.
class BitsCard extends StatefulWidget {
  const BitsCard({
    super.key,
    this.child,
    this.header,
    this.title,
    this.subtitle,
    this.headerTrailing,
    this.footer,
    this.padding,
    this.borderRadius,
    this.backgroundColor,
    this.hoverable = false,
    this.elevated = false,
    this.onTap,
  });

  final Widget? child;
  final Widget? header;
  final String? title;
  final String? subtitle;
  final Widget? headerTrailing;
  final Widget? footer;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final bool hoverable;
  final bool elevated;
  final VoidCallback? onTap;

  @override
  State<BitsCard> createState() => _BitsCardState();
}

class _BitsCardState extends State<BitsCard> {
  bool _hovered = false;

  bool get _interactive => widget.hoverable || widget.onTap != null;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 180);
    final radius = widget.borderRadius ?? theme.borderRadiusMd;
    final isHoverActive = _hovered && _interactive;
    final baseBg = widget.backgroundColor ??
        (widget.elevated ? theme.surfaceElevated : theme.surface);
    final pad = widget.padding ?? const EdgeInsets.all(20);

    final hasBuiltInHeader = widget.title != null ||
        widget.subtitle != null ||
        widget.headerTrailing != null;
    final hasHeader = widget.header != null || hasBuiltInHeader;

    final cardContent = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasHeader)
          Padding(
            padding: widget.child != null || widget.footer != null
                ? const EdgeInsets.fromLTRB(20, 18, 20, 14)
                : pad,
            child: widget.header ??
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.title != null)
                            Text(
                              widget.title!,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.2,
                                color: theme.foreground,
                                height: 1.25,
                              ),
                            ),
                          if (widget.subtitle != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              widget.subtitle!,
                              style: TextStyle(
                                fontSize: 13,
                                color: theme.mutedForeground,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (widget.headerTrailing != null) ...[
                      const SizedBox(width: 12),
                      widget.headerTrailing!,
                    ],
                  ],
                ),
          ),
        if (widget.child != null)
          Padding(
            padding: hasHeader
                ? const EdgeInsets.fromLTRB(20, 0, 20, 20)
                : pad,
            child: widget.child!,
          ),
        if (widget.footer != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: theme.border, width: 1),
              ),
              color: theme.isDark
                  ? Colors.white.withValues(alpha: 0.015)
                  : theme.background.withValues(alpha: 0.55),
            ),
            child: widget.footer!,
          ),
      ],
    );

    Widget card = AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: baseBg,
        borderRadius: radius,
        border: Border.all(
          color: isHoverActive ? theme.borderStrong : theme.border,
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: cardContent,
      ),
    );

    if (_interactive) {
      card = MouseRegion(
        cursor: widget.onTap != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: card,
        ),
      );
    }

    return card;
  }
}
