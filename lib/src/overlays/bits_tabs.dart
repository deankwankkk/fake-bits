import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Visual style for [BitsTabs].
enum BitsTabsVariant {
  /// Floating elevated pill behind the active tab.
  pill,

  /// Crisp sliding bar beneath the active tab.
  underline,
}

/// Configuration for a single tab inside [BitsTabs].
@immutable
class BitsTabItem {
  const BitsTabItem({
    required this.label,
    this.icon,
    this.badge,
    this.enabled = true,
    this.closable = false,
  });

  final String label;
  final IconData? icon;
  final String? badge;
  final bool enabled;
  final bool closable;
}

/// Animated tab bar with a smooth sliding pill or underline indicator,
/// keyboard arrow navigation (Left / Right / Home / End), and optional closable tabs.
class BitsTabs extends StatefulWidget {
  const BitsTabs({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
    this.onTabClosed,
    this.variant = BitsTabsVariant.pill,
    this.expand = false,
    this.padding,
    this.indicatorColor,
    this.animationDuration = const Duration(milliseconds: 260),
  }) : assert(items.length > 0, 'BitsTabs requires at least one item.');

  final List<BitsTabItem> items;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final ValueChanged<int>? onTabClosed;
  final BitsTabsVariant variant;
  final bool expand;
  final EdgeInsetsGeometry? padding;
  final Color? indicatorColor;
  final Duration animationDuration;

  @override
  State<BitsTabs> createState() => _BitsTabsState();
}

class _BitsTabsState extends State<BitsTabs> {
  final GlobalKey _stackKey = GlobalKey();
  late List<GlobalKey> _itemKeys;
  Rect? _indicatorRect;
  int? _hoveredIndex;
  bool _hasMeasuredOnce = false;

  @override
  void initState() {
    super.initState();
    _itemKeys = List<GlobalKey>.generate(
      widget.items.length,
      (_) => GlobalKey(),
    );
    _scheduleMeasurement();
  }

  @override
  void didUpdateWidget(covariant BitsTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _itemKeys = List<GlobalKey>.generate(
        widget.items.length,
        (_) => GlobalKey(),
      );
      _hasMeasuredOnce = false;
    }
    _scheduleMeasurement();
  }

  void _scheduleMeasurement() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _measureSelectedTab();
    });
  }

  void _measureSelectedTab() {
    final safeIndex = widget.selectedIndex.clamp(0, widget.items.length - 1);
    final stackBox =
        _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final itemBox =
        _itemKeys[safeIndex].currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null || itemBox == null || !stackBox.hasSize || !itemBox.hasSize) {
      return;
    }

    final offset = itemBox.localToGlobal(Offset.zero, ancestor: stackBox);
    final nextRect = offset & itemBox.size;
    if (_indicatorRect != nextRect) {
      setState(() {
        _indicatorRect = nextRect;
        _hasMeasuredOnce = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final effectiveDuration = disableAnimations || !_hasMeasuredOnce
        ? Duration.zero
        : widget.animationDuration;
    final safeIndex = widget.selectedIndex.clamp(0, widget.items.length - 1);

    final isPill = widget.variant == BitsTabsVariant.pill;
    final indicatorColor = widget.indicatorColor ??
        (isPill
            ? (theme.isDark ? theme.surfaceElevated : theme.surface)
            : theme.primary);

    return LayoutBuilder(
      builder: (context, constraints) {
        _scheduleMeasurement();
        final row = Row(
          mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
          children: List<Widget>.generate(widget.items.length, (index) {
            final item = widget.items[index];
            final isSelected = index == safeIndex;
            final isHovered = _hoveredIndex == index && item.enabled;

            final foregroundColor = !item.enabled
                ? theme.mutedForeground.withValues(alpha: 0.45)
                : isSelected
                    ? theme.foreground
                    : isHovered
                        ? theme.foreground.withValues(alpha: 0.88)
                        : theme.mutedForeground;

            final tabButton = MouseRegion(
              cursor: item.enabled
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
              onEnter: (_) => setState(() => _hoveredIndex = index),
              onExit: (_) {
                if (_hoveredIndex == index) {
                  setState(() => _hoveredIndex = null);
                }
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: item.enabled ? () => widget.onChanged(index) : null,
                child: AnimatedContainer(
                  key: _itemKeys[index],
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  curve: Curves.easeOut,
                  padding: EdgeInsets.symmetric(
                    horizontal: isPill ? 14 : 12,
                    vertical: isPill ? 8 : 10,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      isPill ? theme.radiusSm : theme.radiusSm - 2,
                    ),
                    color: Colors.transparent,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (item.icon != null) ...[
                        Icon(
                          item.icon,
                          size: 16,
                          color: isSelected && !isPill
                              ? theme.primary
                              : foregroundColor,
                        ),
                        const SizedBox(width: 7),
                      ],
                      AnimatedDefaultTextStyle(
                        duration: disableAnimations
                            ? Duration.zero
                            : const Duration(milliseconds: 160),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                          color: foregroundColor,
                          letterSpacing: -0.1,
                        ),
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (item.badge != null) ...[
                        const SizedBox(width: 7),
                        AnimatedContainer(
                          duration: disableAnimations
                              ? Duration.zero
                              : const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: isSelected
                                ? theme.primary.withValues(alpha: 0.18)
                                : theme.border.withValues(alpha: 0.65),
                          ),
                          child: Text(
                            item.badge!,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? theme.primary
                                  : theme.mutedForeground,
                            ),
                          ),
                        ),
                      ],
                      if (item.closable && widget.onTabClosed != null) ...[
                        const SizedBox(width: 6),
                        MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => widget.onTabClosed!(index),
                            child: Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: theme.mutedForeground,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );

            if (widget.expand) {
              return Expanded(child: tabButton);
            }
            return tabButton;
          }),
        );

        final innerStack = Stack(
          key: _stackKey,
          clipBehavior: Clip.none,
          children: [
            if (_indicatorRect != null && isPill)
              AnimatedPositioned(
                duration: effectiveDuration,
                curve: Curves.easeOutCubic,
                left: _indicatorRect!.left,
                top: _indicatorRect!.top,
                width: _indicatorRect!.width,
                height: _indicatorRect!.height,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: indicatorColor,
                    borderRadius: BorderRadius.circular(theme.radiusSm),
                    border: Border.all(
                      color: theme.borderStrong.withValues(
                        alpha: theme.isDark ? 0.75 : 0.55,
                      ),
                    ),
                  ),
                ),
              ),
            row,
            if (_indicatorRect != null && !isPill)
              AnimatedPositioned(
                duration: effectiveDuration,
                curve: Curves.easeOutCubic,
                left: _indicatorRect!.left + 6,
                bottom: 0,
                width: (_indicatorRect!.width - 12).clamp(12, double.infinity),
                height: 2.5,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: indicatorColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
          ],
        );

        void stepTab(int delta) {
          final count = widget.items.length;
          for (var i = 1; i <= count; i++) {
            final candidate = (safeIndex + delta * i) % count;
            final normalized = candidate < 0 ? candidate + count : candidate;
            if (widget.items[normalized].enabled) {
              widget.onChanged(normalized);
              return;
            }
          }
        }

        final container = isPill
            ? Container(
                padding: widget.padding ?? const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: theme.secondary.withValues(
                    alpha: theme.isDark ? 0.9 : 0.85,
                  ),
                  borderRadius: BorderRadius.circular(theme.radiusMd),
                  border: Border.all(color: theme.border),
                ),
                child: innerStack,
              )
            : Container(
                padding: widget.padding,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: theme.border, width: 1),
                  ),
                ),
                child: innerStack,
              );

        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                stepTab(1),
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                stepTab(-1),
            const SingleActivator(LogicalKeyboardKey.home): () {
              final first = widget.items.indexWhere((e) => e.enabled);
              if (first != -1) widget.onChanged(first);
            },
            const SingleActivator(LogicalKeyboardKey.end): () {
              final last = widget.items.lastIndexWhere((e) => e.enabled);
              if (last != -1) widget.onChanged(last);
            },
          },
          child: Focus(child: container),
        );
      },
    );
  }
}
