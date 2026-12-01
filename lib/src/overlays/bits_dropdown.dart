import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Menu entry for [BitsDropdownMenu].
@immutable
class BitsMenuItem {
  const BitsMenuItem({
    this.label,
    this.icon,
    this.shortcut,
    this.destructive = false,
    this.divider = false,
    this.enabled = true,
    this.onTap,
  });

  /// Convenience constructor for a hairline menu divider.
  const BitsMenuItem.divider()
      : label = null,
        icon = null,
        shortcut = null,
        destructive = false,
        divider = true,
        enabled = false,
        onTap = null;

  final String? label;
  final IconData? icon;
  final String? shortcut;
  final bool destructive;
  final bool divider;
  final bool enabled;
  final VoidCallback? onTap;
}

/// Anchored dropdown menu overlay with hover highlights, keyboard navigation,
/// icons, and keyboard shortcut badges.
class BitsDropdownMenu extends StatefulWidget {
  const BitsDropdownMenu({
    super.key,
    required this.items,
    required this.child,
    this.width = 224,
    this.offset = 6,
    this.alignEnd = false,
    this.onOpenChanged,
  });

  final List<BitsMenuItem> items;
  final Widget child;
  final double width;
  final double offset;
  final bool alignEnd;
  final ValueChanged<bool>? onOpenChanged;

  @override
  State<BitsDropdownMenu> createState() => _BitsDropdownMenuState();
}

class _BitsDropdownMenuState extends State<BitsDropdownMenu>
    with SingleTickerProviderStateMixin {
  final LayerLink _layerLink = LayerLink();
  final FocusNode _menuFocusNode = FocusNode();
  late final AnimationController _controller;
  late final CurvedAnimation _curved;
  OverlayEntry? _entry;
  bool _isOpen = false;
  int _activeIndex = -1;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 165),
      reverseDuration: const Duration(milliseconds: 120),
    );
    _curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  void dispose() {
    _removeEntry();
    _curved.dispose();
    _controller.dispose();
    _menuFocusNode.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_isOpen) {
      _close();
    } else {
      _open();
    }
  }

  void _open() {
    if (_isOpen) return;
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    _isOpen = true;
    _activeIndex = -1;
    widget.onOpenChanged?.call(true);

    _entry = OverlayEntry(
      builder: (overlayContext) {
        final theme = BitsTheme.of(context);
        final targetAnchor =
            widget.alignEnd ? Alignment.bottomRight : Alignment.bottomLeft;
        final followerAnchor =
            widget.alignEnd ? Alignment.topRight : Alignment.topLeft;

        return BitsTheme(
          data: theme,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: _close,
                ),
              ),
              CompositedTransformFollower(
                link: _layerLink,
                showWhenUnlinked: false,
                targetAnchor: targetAnchor,
                followerAnchor: followerAnchor,
                offset: Offset(0, widget.offset),
                child: CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.escape): _close,
                    const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                        _moveSelection(1),
                    const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                        _moveSelection(-1),
                    const SingleActivator(LogicalKeyboardKey.enter):
                        _activateSelected,
                  },
                  child: Focus(
                    focusNode: _menuFocusNode,
                    autofocus: true,
                    child: FadeTransition(
                      opacity: _curved,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.95, end: 1.0)
                            .animate(_curved),
                        alignment: followerAnchor,
                        child: Material(
                          type: MaterialType.transparency,
                          child: Container(
                            width: widget.width,
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: theme.surfaceElevated,
                              borderRadius: theme.borderRadiusMd,
                              border: Border.all(
                                color: theme.borderStrong.withValues(
                                  alpha: 0.85,
                                ),
                              ),
                              boxShadow: theme.floatingShadow,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: List<Widget>.generate(
                                widget.items.length,
                                (index) {
                                  final item = widget.items[index];
                                  if (item.divider) {
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                        horizontal: 6,
                                      ),
                                      child: Divider(
                                        height: 1,
                                        thickness: 1,
                                        color: theme.border,
                                      ),
                                    );
                                  }

                                  final isActive = _activeIndex == index;
                                  final isEnabled = item.enabled;
                                  final textColor = !isEnabled
                                      ? theme.mutedForeground.withValues(
                                          alpha: 0.45,
                                        )
                                      : item.destructive
                                          ? theme.destructive
                                          : theme.foreground;

                                  final rowBg = !isActive || !isEnabled
                                      ? theme.surfaceHover.withValues(alpha: 0.0)
                                      : item.destructive
                                          ? theme.destructive.withValues(
                                              alpha: 0.14,
                                            )
                                          : theme.surfaceHover;

                                  return MouseRegion(
                                    cursor: isEnabled
                                        ? SystemMouseCursors.click
                                        : SystemMouseCursors.basic,
                                    onEnter: (_) {
                                      if (isEnabled && _activeIndex != index) {
                                        _activeIndex = index;
                                        _entry?.markNeedsBuild();
                                      }
                                    },
                                    onExit: (_) {
                                      if (_activeIndex == index) {
                                        _activeIndex = -1;
                                        _entry?.markNeedsBuild();
                                      }
                                    },
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: isEnabled
                                          ? () => _selectItem(item)
                                          : null,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: rowBg,
                                          borderRadius: BorderRadius.circular(
                                            theme.radiusSm - 1,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            if (item.icon != null) ...[
                                              Icon(
                                                item.icon,
                                                size: 15,
                                                color: item.destructive
                                                    ? theme.destructive
                                                    : isActive
                                                        ? theme.foreground
                                                        : theme.mutedForeground,
                                              ),
                                              const SizedBox(width: 9),
                                            ],
                                            Expanded(
                                              child: Text(
                                                item.label ?? '',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500,
                                                  color: textColor,
                                                ),
                                              ),
                                            ),
                                            if (item.shortcut != null) ...[
                                              const SizedBox(width: 10),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 5,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: theme.secondary
                                                      .withValues(alpha: 0.9),
                                                  borderRadius:
                                                      BorderRadius.circular(5),
                                                  border: Border.all(
                                                    color: theme.border,
                                                  ),
                                                ),
                                                child: Text(
                                                  item.shortcut!,
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w600,
                                                    color:
                                                        theme.mutedForeground,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    overlay.insert(_entry!);
    if (disableAnimations) {
      _controller.value = 1.0;
    } else {
      _controller.forward(from: 0.0);
    }
  }

  void _moveSelection(int delta) {
    final selectable = <int>[];
    for (var i = 0; i < widget.items.length; i++) {
      final item = widget.items[i];
      if (!item.divider && item.enabled) {
        selectable.add(i);
      }
    }
    if (selectable.isEmpty) return;

    final currentPos = selectable.indexOf(_activeIndex);
    final nextPos = currentPos == -1
        ? (delta > 0 ? 0 : selectable.length - 1)
        : (currentPos + delta) % selectable.length;
    _activeIndex = selectable[nextPos < 0 ? selectable.length - 1 : nextPos];
    _entry?.markNeedsBuild();
  }

  void _activateSelected() {
    if (_activeIndex >= 0 && _activeIndex < widget.items.length) {
      final item = widget.items[_activeIndex];
      if (!item.divider && item.enabled) {
        _selectItem(item);
      }
    }
  }

  void _selectItem(BitsMenuItem item) {
    _close();
    item.onTap?.call();
  }

  Future<void> _close() async {
    if (!_isOpen) return;
    _isOpen = false;
    widget.onOpenChanged?.call(false);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!disableAnimations) {
      await _controller.reverse();
    } else {
      _controller.value = 0.0;
    }
    if (!mounted || !_isOpen) {
      _removeEntry();
    }
  }

  void _removeEntry() {
    _entry?.remove();
    _entry = null;
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _toggle,
        child: widget.child,
      ),
    );
  }
}
