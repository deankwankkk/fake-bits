import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Descriptor for an option inside [BitsSelect].
@immutable
class BitsSelectOption<T> {
  const BitsSelectOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.disabled = false,
  });

  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
  final bool disabled;
}

/// Custom overlay dropdown selector with smooth open/close transitions,
/// optional search filtering, Escape/Arrow keyboard navigation, and checkmarks.
class BitsSelect<T> extends StatefulWidget {
  const BitsSelect({
    super.key,
    required this.options,
    required this.onChanged,
    this.value,
    this.label,
    this.placeholder = 'Select an option',
    this.helperText,
    this.errorText,
    this.searchable = false,
    this.searchHint = 'Search...',
    this.emptyText = 'No matching options',
    this.enabled = true,
    this.maxDropdownHeight = 260,
    this.prefixIcon,
    this.clearable = false,
    this.onCleared,
  });

  final List<BitsSelectOption<T>> options;
  final ValueChanged<T>? onChanged;
  final T? value;
  final String? label;
  final String placeholder;
  final String? helperText;
  final String? errorText;
  final bool searchable;
  final String searchHint;
  final String emptyText;
  final bool enabled;
  final double maxDropdownHeight;
  final IconData? prefixIcon;
  final bool clearable;
  final VoidCallback? onCleared;

  @override
  State<BitsSelect<T>> createState() => _BitsSelectState<T>();
}

class _BitsSelectState<T> extends State<BitsSelect<T>>
    with SingleTickerProviderStateMixin {
  final LayerLink _layerLink = LayerLink();
  final GlobalKey _triggerKey = GlobalKey();
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;
  late final FocusNode _triggerFocusNode;
  late final FocusNode _dropdownFocusNode;
  late final TextEditingController _searchController;

  OverlayEntry? _overlayEntry;
  bool _isOpen = false;
  bool _hovered = false;
  bool _focused = false;
  bool _openUpward = false;
  String _query = '';
  final ValueNotifier<int> _highlightedIndex = ValueNotifier<int>(-1);
  Offset? _lastPointerGlobalPos;
  bool _isUserScrolling = false;

  bool get _enabled => widget.enabled && widget.onChanged != null;

  BitsSelectOption<T>? get _selectedOption {
    for (final option in widget.options) {
      if (option.value == widget.value) return option;
    }
    return null;
  }

  List<BitsSelectOption<T>> get _filteredOptions {
    if (!widget.searchable || _query.trim().isEmpty) return widget.options;
    final lower = _query.trim().toLowerCase();
    return widget.options
        .where(
          (o) =>
              o.label.toLowerCase().contains(lower) ||
              (o.subtitle?.toLowerCase().contains(lower) ?? false),
        )
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 170),
      reverseDuration: const Duration(milliseconds: 120),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _scaleAnim = Tween<double>(begin: 0.96, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: Curves.easeOutCubic,
      ),
    );
    _triggerFocusNode = FocusNode()..addListener(_onTriggerFocus);
    _dropdownFocusNode = FocusNode();
    _searchController = TextEditingController();
  }

  @override
  void didUpdateWidget(covariant BitsSelect<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _overlayEntry?.markNeedsBuild();
      });
    }
  }

  @override
  void dispose() {
    _removeOverlayImmediate();
    _triggerFocusNode.removeListener(_onTriggerFocus);
    _triggerFocusNode.dispose();
    _dropdownFocusNode.dispose();
    _searchController.dispose();
    _highlightedIndex.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _onTriggerFocus() {
    if (_focused != _triggerFocusNode.hasFocus) {
      setState(() => _focused = _triggerFocusNode.hasFocus);
    }
  }

  void _toggleDropdown() {
    if (!_enabled) return;
    if (_isOpen) {
      _closeDropdown();
    } else {
      _openDropdown();
    }
  }

  void _openDropdown() {
    if (_isOpen) return;
    final renderBox =
        _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final size = renderBox.size;
    final offset = renderBox.localToGlobal(Offset.zero);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final spaceBelow = screenHeight - (offset.dy + size.height) - 16;
    final spaceAbove = offset.dy - 16;
    _openUpward =
        spaceBelow < math.min(widget.maxDropdownHeight, 200) && spaceAbove > spaceBelow;

    _query = '';
    _searchController.clear();
    final filtered = _filteredOptions;
    _highlightedIndex.value =
        filtered.indexWhere((o) => o.value == widget.value);

    _overlayEntry = _buildOverlayEntry(size.width, size.height);
    Overlay.of(context, rootOverlay: true).insert(_overlayEntry!);

    setState(() => _isOpen = true);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _animController.value = 1.0;
    } else {
      _animController.forward(from: 0.0);
    }

    if (!widget.searchable) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_isOpen) _dropdownFocusNode.requestFocus();
      });
    }
  }

  Future<void> _closeDropdown({bool restoreFocus = true}) async {
    if (!_isOpen) return;
    setState(() => _isOpen = false);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!disableAnimations) {
      await _animController.reverse();
    } else {
      _animController.value = 0.0;
    }
    _removeOverlayImmediate();
    if (restoreFocus && mounted) {
      _triggerFocusNode.requestFocus();
    }
  }

  void _removeOverlayImmediate() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _selectOption(BitsSelectOption<T> option) {
    if (option.disabled) return;
    widget.onChanged?.call(option.value);
    _closeDropdown();
  }

  void _moveHighlight(int delta) {
    final options = _filteredOptions;
    if (options.isEmpty) return;
    var index = _highlightedIndex.value;
    for (var i = 0; i < options.length; i++) {
      index = (index + delta) % options.length;
      if (index < 0) index += options.length;
      if (!options[index].disabled) {
        _highlightedIndex.value = index;
        return;
      }
    }
  }

  OverlayEntry _buildOverlayEntry(double triggerWidth, double triggerHeight) {
    final theme = BitsTheme.of(context);
    return OverlayEntry(
      builder: (overlayContext) {
        final filtered = _filteredOptions;
        return Stack(
          children: [
            // Tap-outside barrier
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => _closeDropdown(restoreFocus: false),
              ),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              targetAnchor:
                  _openUpward ? Alignment.topLeft : Alignment.bottomLeft,
              followerAnchor:
                  _openUpward ? Alignment.bottomLeft : Alignment.topLeft,
              offset: Offset(0, _openUpward ? -6 : 6),
              child: Material(
                color: Colors.transparent,
                child: Focus(
                  focusNode: _dropdownFocusNode,
                  onKeyEvent: (_, event) {
                    if (event is! KeyDownEvent) return KeyEventResult.ignored;
                    if (event.logicalKey == LogicalKeyboardKey.escape) {
                      _closeDropdown();
                      return KeyEventResult.handled;
                    }
                    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                      _moveHighlight(1);
                      return KeyEventResult.handled;
                    }
                    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                      _moveHighlight(-1);
                      return KeyEventResult.handled;
                    }
                    if (event.logicalKey == LogicalKeyboardKey.enter) {
                      final hi = _highlightedIndex.value;
                      if (hi >= 0 && hi < filtered.length) {
                        _selectOption(filtered[hi]);
                        return KeyEventResult.handled;
                      }
                    }
                    return KeyEventResult.ignored;
                  },
                  child: FadeTransition(
                    opacity: _fadeAnim,
                    child: ScaleTransition(
                      scale: _scaleAnim,
                      alignment: _openUpward
                          ? Alignment.bottomCenter
                          : Alignment.topCenter,
                      child: Container(
                        width: triggerWidth,
                        constraints: BoxConstraints(
                          maxHeight: widget.maxDropdownHeight,
                        ),
                        decoration: BoxDecoration(
                          color: theme.surfaceElevated,
                          borderRadius: theme.borderRadiusMd,
                          border: Border.all(color: theme.borderStrong, width: 1),
                          boxShadow: theme.floatingShadow,
                        ),
                        child: ClipRRect(
                          borderRadius: theme.borderRadiusMd,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.searchable)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: theme.border,
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.search_rounded,
                                        size: 16,
                                        color: theme.mutedForeground,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: TextField(
                                          controller: _searchController,
                                          autofocus: true,
                                          onChanged: (v) {
                                            _query = v;
                                            _highlightedIndex.value = 0;
                                            _overlayEntry?.markNeedsBuild();
                                          },
                                          cursorColor: theme.primary,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            color: theme.foreground,
                                          ),
                                          decoration: InputDecoration(
                                            isCollapsed: true,
                                            border: InputBorder.none,
                                            hintText: widget.searchHint,
                                            hintStyle: TextStyle(
                                              fontSize: 13.5,
                                              color: theme.mutedForeground
                                                  .withValues(alpha: 0.7),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (filtered.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 20,
                                  ),
                                  child: Text(
                                    widget.emptyText,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: theme.mutedForeground,
                                    ),
                                  ),
                                )
                              else
                                Flexible(
                                  child: RepaintBoundary(
                                    child: NotificationListener<
                                        ScrollNotification>(
                                      onNotification: (n) {
                                        if (n is ScrollStartNotification) {
                                          _isUserScrolling = true;
                                        } else if (n is ScrollEndNotification) {
                                          _isUserScrolling = false;
                                        }
                                        return false;
                                      },
                                      child: SizedBox(
                                        height: math.min(
                                          filtered.fold<double>(
                                                10.0,
                                                (sum, o) =>
                                                    sum +
                                                    (o.subtitle != null
                                                        ? 52.0
                                                        : 38.0),
                                              ),
                                          math.max(
                                            80.0,
                                            widget.maxDropdownHeight -
                                                (widget.searchable
                                                    ? 44.0
                                                    : 0.0),
                                          ),
                                        ),
                                        child: ListView.builder(
                                          padding: const EdgeInsets.all(5),
                                          itemCount: filtered.length,
                                          itemBuilder: (_, index) {
                                            final option = filtered[index];
                                            final selected =
                                                option.value == widget.value;
                                            return _SelectOptionRow<T>(
                                              option: option,
                                              selected: selected,
                                              index: index,
                                              highlightedIndexListenable:
                                                  _highlightedIndex,
                                              theme: theme,
                                              onHover: (event) {
                                                if (_isUserScrolling) return;
                                                final prev =
                                                    _lastPointerGlobalPos;
                                                _lastPointerGlobalPos =
                                                    event.position;
                                                if (prev != null &&
                                                    (event.position - prev)
                                                            .distanceSquared <
                                                        2.25) {
                                                  return;
                                                }
                                                if (_highlightedIndex.value !=
                                                    index) {
                                                  _highlightedIndex.value =
                                                      index;
                                                }
                                              },
                                              onTap: () =>
                                                  _selectOption(option),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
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
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 160);
    final selected = _selectedOption;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final active = _isOpen || _focused;
    final ringColor = hasError ? theme.destructive : theme.primary;
    final borderColor = hasError
        ? theme.destructive
        : active
            ? theme.primary
            : (_hovered && _enabled)
                ? theme.borderStrong
                : theme.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: hasError ? theme.destructive : theme.foreground,
            ),
          ),
          const SizedBox(height: 6),
        ],
        CompositedTransformTarget(
          link: _layerLink,
          child: FocusableActionDetector(
            focusNode: _triggerFocusNode,
            enabled: _enabled,
            mouseCursor: _enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onShowHoverHighlight: (v) => setState(() => _hovered = v),
            shortcuts: const <ShortcutActivator, Intent>{
              SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
              SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
              SingleActivator(LogicalKeyboardKey.arrowDown): ActivateIntent(),
            },
            actions: <Type, Action<Intent>>{
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  _toggleDropdown();
                  return null;
                },
              ),
            },
            child: GestureDetector(
              key: _triggerKey,
              behavior: HitTestBehavior.opaque,
              onTap: _toggleDropdown,
              child: AnimatedOpacity(
                opacity: _enabled ? 1.0 : 0.5,
                duration: duration,
                child: AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: theme.surface,
                    borderRadius: theme.borderRadiusSm,
                    border: Border.all(
                      color: active && !hasError
                          ? borderColor.withValues(alpha: theme.isDark ? 0.85 : 0.75)
                          : borderColor,
                      width: active ? 1.25 : 1.0,
                    ),
                    boxShadow: active
                        ? [
                            BoxShadow(
                              color: ringColor.withValues(
                                alpha: theme.isDark ? 0.18 : 0.09,
                              ),
                              blurRadius: 8,
                              spreadRadius: 0,
                            ),
                          ]
                        : const [],
                  ),
                  child: Row(
                    children: [
                      if (selected?.icon != null) ...[
                        Icon(
                          selected!.icon,
                          size: 17,
                          color: theme.foreground,
                        ),
                        const SizedBox(width: 8),
                      ] else if (widget.prefixIcon != null) ...[
                        Icon(
                          widget.prefixIcon,
                          size: 17,
                          color: theme.mutedForeground,
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          selected?.label ?? widget.placeholder,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            color: selected != null
                                ? theme.foreground
                                : theme.mutedForeground.withValues(alpha: 0.75),
                          ),
                        ),
                      ),
                      if (widget.clearable &&
                          _enabled &&
                          selected != null) ...[
                        const SizedBox(width: 4),
                        MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              if (_isOpen) _closeDropdown(restoreFocus: false);
                              widget.onCleared?.call();
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.close_rounded,
                                size: 15,
                                color: theme.mutedForeground,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 4),
                      AnimatedRotation(
                        turns: _isOpen ? 0.5 : 0.0,
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 19,
                          color: theme.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (hasError || widget.helperText != null) ...[
          const SizedBox(height: 6),
          Text(
            hasError ? widget.errorText! : widget.helperText!,
            style: TextStyle(
              fontSize: 12,
              color: hasError ? theme.destructive : theme.mutedForeground,
            ),
          ),
        ],
      ],
    );
  }
}

class _SelectOptionRow<T> extends StatelessWidget {
  const _SelectOptionRow({
    required this.option,
    required this.selected,
    required this.index,
    required this.highlightedIndexListenable,
    required this.theme,
    required this.onHover,
    required this.onTap,
  });

  final BitsSelectOption<T> option;
  final bool selected;
  final int index;
  final ValueNotifier<int> highlightedIndexListenable;
  final BitsThemeData theme;
  final PointerHoverEventListener onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: option.disabled
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onHover: onHover,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: option.disabled ? null : onTap,
        child: Opacity(
          opacity: option.disabled ? 0.42 : 1.0,
          child: ValueListenableBuilder<int>(
            valueListenable: highlightedIndexListenable,
            builder: (context, highlightedIdx, child) {
              final highlighted = highlightedIdx == index;
              final bg = highlighted && !option.disabled
                  ? theme.surfaceHover
                  : selected
                      ? theme.primary
                          .withValues(alpha: theme.isDark ? 0.14 : 0.08)
                      : theme.surfaceHover.withValues(alpha: 0.0);
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(theme.radiusSm - 1),
                ),
                child: child,
              );
            },
            child: Row(
              children: [
                if (option.icon != null) ...[
                  Icon(
                    option.icon,
                    size: 16,
                    color: selected ? theme.primary : theme.mutedForeground,
                  ),
                  const SizedBox(width: 9),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        option.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w400,
                          color: theme.foreground,
                        ),
                      ),
                      if (option.subtitle != null) ...[
                        const SizedBox(height: 1),
                        Text(
                          option.subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: theme.mutedForeground,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 8),
                  Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: theme.primary,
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
