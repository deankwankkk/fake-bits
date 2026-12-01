import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Builder signature for custom rows inside [BitsAnimatedList].
typedef BitsAnimatedListItemBuilder<T> = Widget Function(
  BuildContext context,
  T item,
  int index,
  bool isSelected,
);

/// Scrollable list with staggered entrance animations, arrow-key + mouse
/// selection highlight, and dynamic top/bottom fade edge masks.
class BitsAnimatedList<T> extends StatefulWidget {
  const BitsAnimatedList({
    super.key,
    required this.items,
    this.itemBuilder,
    this.onItemSelected,
    this.initialSelectedIndex = -1,
    this.showGradients = true,
    this.enableArrowNavigation = true,
    this.displayScrollbar = true,
    this.height = 340,
    this.itemSpacing = 10,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    this.gradientColor,
    this.borderRadius,
  });

  /// Data items rendered inside the list.
  final List<T> items;

  /// Optional custom row builder. If omitted, renders a sleek theme-aware row
  /// using `item.toString()`.
  final BitsAnimatedListItemBuilder<T>? itemBuilder;

  /// Called when a row is clicked or confirmed via Enter.
  final void Function(T item, int index)? onItemSelected;

  /// Initially highlighted index (`-1` for none).
  final int initialSelectedIndex;

  /// Whether top & bottom edge fade masks are shown based on scroll offset.
  final bool showGradients;

  /// Enables Up/Down/Tab/Enter keyboard navigation when focused.
  final bool enableArrowNavigation;

  /// Shows a minimal custom scrollbar when true.
  final bool displayScrollbar;

  /// Height constraint of the scrollable viewport.
  final double height;

  /// Vertical spacing between rows.
  final double itemSpacing;

  /// Padding inside the scroll viewport.
  final EdgeInsetsGeometry padding;

  /// Edge fade mask color. Defaults to theme surface/background.
  final Color? gradientColor;

  /// Corner radius for the outer list container and default row cards.
  final BorderRadius? borderRadius;

  @override
  State<BitsAnimatedList<T>> createState() => _BitsAnimatedListState<T>();
}

class _BitsAnimatedListState<T> extends State<BitsAnimatedList<T>> {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  late final ValueNotifier<int> _selectedIndex;
  final ValueNotifier<double> _topGradientOpacity = ValueNotifier<double>(0.0);
  final ValueNotifier<double> _bottomGradientOpacity =
      ValueNotifier<double>(1.0);
  final Map<int, GlobalKey> _rowKeys = {};
  Offset? _lastPointerGlobalPos;
  bool _isUserScrolling = false;

  @override
  void initState() {
    super.initState();
    _selectedIndex = ValueNotifier<int>(widget.initialSelectedIndex);
    _scrollController.addListener(_updateGradientOpacities);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateGradientOpacities();
    });
  }

  @override
  void didUpdateWidget(BitsAnimatedList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedIndex.value >= widget.items.length) {
      _selectedIndex.value = widget.items.length - 1;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateGradientOpacities();
    });
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_updateGradientOpacities)
      ..dispose();
    _focusNode.dispose();
    _selectedIndex.dispose();
    _topGradientOpacity.dispose();
    _bottomGradientOpacity.dispose();
    super.dispose();
  }

  GlobalKey _keyFor(int index) => _rowKeys.putIfAbsent(index, GlobalKey.new);

  void _updateGradientOpacities() {
    if (!mounted || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final top = (pos.pixels / 48.0).clamp(0.0, 1.0);
    final remaining = pos.maxScrollExtent - pos.pixels;
    final bottom = pos.maxScrollExtent <= 1
        ? 0.0
        : (remaining / 48.0).clamp(0.0, 1.0);

    if ((top - _topGradientOpacity.value).abs() > 0.015) {
      _topGradientOpacity.value = top;
    }
    if ((bottom - _bottomGradientOpacity.value).abs() > 0.015) {
      _bottomGradientOpacity.value = bottom;
    }
  }

  void _scrollToIndex(int index) {
    final ctx = _rowKeys[index]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
      return;
    }
    if (_scrollController.hasClients && widget.items.isNotEmpty) {
      final estOffset =
          (index / math.max(1, widget.items.length - 1)) *
          _scrollController.position.maxScrollExtent;
      _scrollController.animateTo(
        estOffset.clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
      );
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!widget.enableArrowNavigation || widget.items.isEmpty) {
      return KeyEventResult.ignored;
    }
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      final next = (_selectedIndex.value + 1).clamp(0, widget.items.length - 1);
      _selectedIndex.value = next;
      _scrollToIndex(next);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      final prev = (_selectedIndex.value <= 0 ? 0 : _selectedIndex.value - 1);
      _selectedIndex.value = prev;
      _scrollToIndex(prev);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      final idx = _selectedIndex.value;
      if (idx >= 0 && idx < widget.items.length) {
        widget.onItemSelected?.call(widget.items[idx], idx);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final radius = widget.borderRadius ?? theme.borderRadiusLg;
    final fadeColor = widget.gradientColor ?? theme.background;
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final listView = NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollStartNotification) {
          _isUserScrolling = true;
        } else if (notification is ScrollEndNotification) {
          _isUserScrolling = false;
        }
        return false;
      },
      child: RepaintBoundary(
        child: ListView.separated(
          controller: _scrollController,
          padding: widget.padding,
          itemCount: widget.items.length,
          separatorBuilder: (_, _) => SizedBox(height: widget.itemSpacing),
          itemBuilder: (context, index) {
            final item = widget.items[index];
            return _AnimatedListRow(
              key: _keyFor(index),
              index: index,
              reducedMotion: reducedMotion,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                onHover: (event) {
                  if (_isUserScrolling) return;
                  final prev = _lastPointerGlobalPos;
                  _lastPointerGlobalPos = event.position;
                  if (prev != null &&
                      (event.position - prev).distanceSquared < 2.25) {
                    return;
                  }
                  if (_selectedIndex.value != index) {
                    _selectedIndex.value = index;
                  }
                },
                child: GestureDetector(
                  onTap: () {
                    _focusNode.requestFocus();
                    _selectedIndex.value = index;
                    widget.onItemSelected?.call(item, index);
                  },
                  child: ValueListenableBuilder<int>(
                    valueListenable: _selectedIndex,
                    builder: (context, selectedIdx, _) {
                      final isSelected = index == selectedIdx;
                      return widget.itemBuilder != null
                          ? widget.itemBuilder!(context, item, index, isSelected)
                          : _DefaultListTile(
                              label: item.toString(),
                              index: index,
                              isSelected: isSelected,
                              theme: theme,
                            );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );

    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _handleKeyEvent,
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: fadeColor,
          borderRadius: radius,
          border: Border.all(color: theme.border, width: 1),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            children: [
              widget.displayScrollbar
                  ? Scrollbar(
                      controller: _scrollController,
                      radius: const Radius.circular(99),
                      thickness: 5,
                      child: listView,
                    )
                  : ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context)
                          .copyWith(scrollbars: false),
                      child: listView,
                    ),
              if (widget.showGradients) ...[
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 48,
                  child: IgnorePointer(
                    child: ValueListenableBuilder<double>(
                      valueListenable: _topGradientOpacity,
                      builder: (context, opacity, child) => Opacity(
                        opacity: opacity,
                        child: child,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              fadeColor,
                              fadeColor.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 60,
                  child: IgnorePointer(
                    child: ValueListenableBuilder<double>(
                      valueListenable: _bottomGradientOpacity,
                      builder: (context, opacity, child) => Opacity(
                        opacity: opacity,
                        child: child,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              fadeColor,
                              fadeColor.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedListRow extends StatefulWidget {
  const _AnimatedListRow({
    super.key,
    required this.index,
    required this.reducedMotion,
    required this.child,
  });

  final int index;
  final bool reducedMotion;
  final Widget child;

  @override
  State<_AnimatedListRow> createState() => _AnimatedListRowState();
}

class _AnimatedListRowState extends State<_AnimatedListRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    if (widget.reducedMotion) {
      _controller.value = 1.0;
    } else {
      final delayMs = math.min(widget.index, 8) * 35;
      Future<void>.delayed(Duration(milliseconds: delayMs), () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_controller.value);
        final scale = 0.92 + 0.08 * t;
        final dy = (1.0 - t) * 14.0;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..multiply(Matrix4.translationValues(0, dy, 0))
              ..multiply(Matrix4.diagonal3Values(scale, scale, 1)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _DefaultListTile extends StatelessWidget {
  const _DefaultListTile({
    required this.label,
    required this.index,
    required this.isSelected,
    required this.theme,
  });

  final String label;
  final int index;
  final bool isSelected;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isSelected ? theme.surfaceHover : theme.surface,
        borderRadius: theme.borderRadiusMd,
        border: Border.all(
          color: isSelected
              ? theme.primary.withValues(alpha: 0.65)
              : theme.border,
          width: 1,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: theme.primary.withValues(alpha: 0.14),
                  blurRadius: 16,
                  spreadRadius: -2,
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected
                  ? theme.primary.withValues(alpha: 0.2)
                  : theme.secondary,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '${index + 1}',
              style: TextStyle(
                color: isSelected ? theme.primary : theme.mutedForeground,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: theme.foreground,
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
          AnimatedOpacity(
            opacity: isSelected ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 160),
            child: Icon(
              Icons.arrow_forward_rounded,
              size: 16,
              color: theme.primary,
            ),
          ),
        ],
      ),
    );
  }
}
