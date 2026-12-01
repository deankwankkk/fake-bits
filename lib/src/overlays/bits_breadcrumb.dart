import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Separator style displayed between [BitsBreadcrumbItem] entries.
enum BitsBreadcrumbSeparator {
  chevron,
  slash,
  dot,
}

/// Single navigation node in [BitsBreadcrumb].
@immutable
class BitsBreadcrumbItem {
  const BitsBreadcrumbItem({
    required this.label,
    this.icon,
    this.onTap,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
}

/// Clickable breadcrumb navigation trail with chevron, slash, or dot separators.
class BitsBreadcrumb extends StatelessWidget {
  const BitsBreadcrumb({
    super.key,
    required this.items,
    this.separator = BitsBreadcrumbSeparator.chevron,
    this.customSeparator,
    this.maxItems,
    this.spacing = 6,
  });

  final List<BitsBreadcrumbItem> items;
  final BitsBreadcrumbSeparator separator;
  final Widget? customSeparator;
  final int? maxItems;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final theme = BitsTheme.of(context);

    final displayEntries = <_BreadcrumbEntry>[];
    if (maxItems != null && maxItems! >= 3 && items.length > maxItems!) {
      displayEntries.add(_BreadcrumbEntry.item(items.first, isCurrent: false));
      displayEntries.add(const _BreadcrumbEntry.ellipsis());
      final tailCount = maxItems! - 2;
      final tailStart = items.length - tailCount;
      for (var i = tailStart; i < items.length; i++) {
        displayEntries.add(
          _BreadcrumbEntry.item(items[i], isCurrent: i == items.length - 1),
        );
      }
    } else {
      for (var i = 0; i < items.length; i++) {
        displayEntries.add(
          _BreadcrumbEntry.item(items[i], isCurrent: i == items.length - 1),
        );
      }
    }

    final sepWidget = customSeparator ?? _buildDefaultSeparator(theme);
    final children = <Widget>[];
    for (var i = 0; i < displayEntries.length; i++) {
      if (i > 0) {
        children.add(sepWidget);
      }
      final entry = displayEntries[i];
      if (entry.isEllipsis) {
        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '...',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: theme.mutedForeground,
              ),
            ),
          ),
        );
      } else {
        children.add(
          _BreadcrumbChip(
            item: entry.item!,
            isCurrent: entry.isCurrent,
          ),
        );
      }
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: spacing,
      runSpacing: 4,
      children: children,
    );
  }

  Widget _buildDefaultSeparator(BitsThemeData theme) {
    final color = theme.mutedForeground.withValues(alpha: 0.55);
    return switch (separator) {
      BitsBreadcrumbSeparator.chevron => Icon(
          Icons.chevron_right_rounded,
          size: 15,
          color: color,
        ),
      BitsBreadcrumbSeparator.slash => Text(
          '/',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      BitsBreadcrumbSeparator.dot => Container(
          width: 4,
          height: 4,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
    };
  }
}

class _BreadcrumbEntry {
  const _BreadcrumbEntry.item(this.item, {required this.isCurrent})
      : isEllipsis = false;

  const _BreadcrumbEntry.ellipsis()
      : item = null,
        isCurrent = false,
        isEllipsis = true;

  final BitsBreadcrumbItem? item;
  final bool isCurrent;
  final bool isEllipsis;
}

class _BreadcrumbChip extends StatefulWidget {
  const _BreadcrumbChip({
    required this.item,
    required this.isCurrent,
  });

  final BitsBreadcrumbItem item;
  final bool isCurrent;

  @override
  State<_BreadcrumbChip> createState() => _BreadcrumbChipState();
}

class _BreadcrumbChipState extends State<_BreadcrumbChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final clickable = !widget.isCurrent && widget.item.onTap != null;

    final fgColor = widget.isCurrent
        ? theme.foreground
        : _hovered && clickable
            ? theme.foreground
            : theme.mutedForeground;

    return MouseRegion(
      cursor: clickable ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: clickable ? widget.item.onTap : null,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 130),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.item.icon != null) ...[
                Icon(
                  widget.item.icon,
                  size: 14,
                  color: widget.isCurrent ? theme.primary : fgColor,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                widget.item.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      widget.isCurrent ? FontWeight.w600 : FontWeight.w500,
                  color: fgColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
