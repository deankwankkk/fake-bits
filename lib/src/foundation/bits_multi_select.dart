import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';
import 'bits_select.dart';

/// Multi-selection dropdown combobox with removable selected chips,
/// live search filtering, checkboxes, Select All / Clear footer, and Esc dismiss.
class BitsMultiSelect<T> extends StatefulWidget {
  const BitsMultiSelect({
    super.key,
    required this.options,
    required this.selectedValues,
    required this.onChanged,
    this.label,
    this.placeholder = 'Select items...',
    this.searchable = true,
    this.searchHint = 'Search options...',
    this.maxDropdownHeight = 260,
    this.enabled = true,
  });

  final List<BitsSelectOption<T>> options;
  final Set<T> selectedValues;
  final ValueChanged<Set<T>> onChanged;
  final String? label;
  final String placeholder;
  final bool searchable;
  final String searchHint;
  final double maxDropdownHeight;
  final bool enabled;

  @override
  State<BitsMultiSelect<T>> createState() => _BitsMultiSelectState<T>();
}

class _BitsMultiSelectState<T> extends State<BitsMultiSelect<T>>
    with SingleTickerProviderStateMixin {
  final LayerLink _layerLink = LayerLink();
  final GlobalKey _triggerKey = GlobalKey();
  late final AnimationController _animController;
  late final CurvedAnimation _curved;
  final TextEditingController _searchController = TextEditingController();
  OverlayEntry? _entry;
  bool _isOpen = false;
  bool _hovered = false;
  bool _openUpward = false;
  String _query = '';

  List<BitsSelectOption<T>> get _filtered {
    final q = _query.trim().toLowerCase();
    if (!widget.searchable || q.isEmpty) return widget.options;
    return widget.options
        .where((o) =>
            o.label.toLowerCase().contains(q) ||
            (o.subtitle?.toLowerCase().contains(q) ?? false))
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 165),
      reverseDuration: const Duration(milliseconds: 120),
    );
    _curved = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  void didUpdateWidget(covariant BitsMultiSelect<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _entry?.markNeedsBuild();
      });
    }
  }

  @override
  void dispose() {
    _removeImmediate();
    _searchController.dispose();
    _curved.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _toggle() {
    if (!widget.enabled) return;
    if (_isOpen) {
      _close();
    } else {
      _open();
    }
  }

  void _toggleValue(T value) {
    final next = Set<T>.from(widget.selectedValues);
    if (!next.remove(value)) {
      next.add(value);
    }
    widget.onChanged(next);
    _entry?.markNeedsBuild();
  }

  void _open() {
    if (_isOpen) return;
    final box = _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final pos = box.localToGlobal(Offset.zero);
    final screenH = MediaQuery.sizeOf(context).height;
    final spaceBelow = screenH - (pos.dy + box.size.height) - 16;
    final spaceAbove = pos.dy - 16;
    _openUpward = spaceBelow < math.min(widget.maxDropdownHeight, 220) &&
        spaceAbove > spaceBelow;

    _query = '';
    _searchController.clear();
    _isOpen = true;
    setState(() {});

    final triggerWidth = box.size.width;
    _entry = OverlayEntry(
      builder: (_) {
        final theme = BitsTheme.of(context);
        final items = _filtered;
        final enabledValues = widget.options
            .where((o) => !o.disabled)
            .map((o) => o.value)
            .toSet();
        final allSelected = enabledValues.isNotEmpty &&
            enabledValues.every(widget.selectedValues.contains);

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
                targetAnchor:
                    _openUpward ? Alignment.topLeft : Alignment.bottomLeft,
                followerAnchor:
                    _openUpward ? Alignment.bottomLeft : Alignment.topLeft,
                offset: Offset(0, _openUpward ? -6 : 6),
                child: CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.escape): _close,
                  },
                  child: FadeTransition(
                    opacity: _curved,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.96, end: 1.0)
                          .animate(_curved),
                      alignment: _openUpward
                          ? Alignment.bottomLeft
                          : Alignment.topLeft,
                      child: Material(
                        type: MaterialType.transparency,
                        child: Container(
                          width: triggerWidth,
                          constraints: BoxConstraints(
                            maxHeight: widget.maxDropdownHeight + 86,
                          ),
                          decoration: BoxDecoration(
                            color: theme.surfaceElevated,
                            borderRadius: theme.borderRadiusMd,
                            border: Border.all(color: theme.borderStrong),
                            boxShadow: theme.floatingShadow,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.searchable) ...[
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(10, 10, 10, 6),
                                  child: Container(
                                    height: 34,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10),
                                    decoration: BoxDecoration(
                                      color: theme.surface,
                                      borderRadius: theme.borderRadiusSm,
                                      border: Border.all(color: theme.border),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.search_rounded,
                                            size: 15,
                                            color: theme.mutedForeground),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: TextField(
                                            controller: _searchController,
                                            autofocus: true,
                                            onChanged: (v) {
                                              _query = v;
                                              _entry?.markNeedsBuild();
                                            },
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: theme.foreground,
                                            ),
                                            decoration: InputDecoration(
                                              isCollapsed: true,
                                              border: InputBorder.none,
                                              hintText: widget.searchHint,
                                              hintStyle: TextStyle(
                                                fontSize: 13,
                                                color: theme.mutedForeground
                                                    .withValues(alpha: 0.7),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                              Flexible(
                                child: items.isEmpty
                                    ? Padding(
                                        padding: const EdgeInsets.all(18),
                                        child: Text(
                                          'No matching options',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: theme.mutedForeground,
                                          ),
                                        ),
                                      )
                                    : RepaintBoundary(
                                        child: SizedBox(
                                          height: math.min(
                                            items.length * 42.0 + 10.0,
                                            math.max(
                                              100.0,
                                              widget.maxDropdownHeight - 86.0,
                                            ),
                                          ),
                                          child: ListView.builder(
                                            padding: const EdgeInsets.all(5),
                                            itemCount: items.length,
                                            itemBuilder: (context, idx) {
                                              final opt = items[idx];
                                              final checked = widget
                                                  .selectedValues
                                                  .contains(opt.value);
                                              return _MultiSelectRow(
                                                option: opt,
                                                checked: checked,
                                                onTap: opt.disabled
                                                    ? null
                                                    : () =>
                                                        _toggleValue(opt.value),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                              ),
                              Divider(
                                  height: 1, thickness: 1, color: theme.border),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 8),
                                child: Row(
                                  children: [
                                    MouseRegion(
                                      cursor: SystemMouseCursors.click,
                                      child: GestureDetector(
                                        onTap: () {
                                          widget.onChanged(
                                            allSelected
                                                ? <T>{}
                                                : Set<T>.from(enabledValues),
                                          );
                                          _entry?.markNeedsBuild();
                                        },
                                        child: Text(
                                          allSelected
                                              ? 'Deselect all'
                                              : 'Select all',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: theme.primary,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    if (widget.selectedValues.isNotEmpty)
                                      MouseRegion(
                                        cursor: SystemMouseCursors.click,
                                        child: GestureDetector(
                                          onTap: () {
                                            widget.onChanged(<T>{});
                                            _entry?.markNeedsBuild();
                                          },
                                          child: Text(
                                            'Clear (${widget.selectedValues.length})',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: theme.mutedForeground,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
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
            ],
          ),
        );
      },
    );

    Overlay.of(context, rootOverlay: true).insert(_entry!);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _animController.value = 1.0;
    } else {
      _animController.forward(from: 0.0);
    }
  }

  Future<void> _close() async {
    if (!_isOpen) return;
    _isOpen = false;
    if (mounted) setState(() {});
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!disableAnimations) {
      await _animController.reverse();
    } else {
      _animController.value = 0.0;
    }
    _removeImmediate();
  }

  void _removeImmediate() {
    _entry?.remove();
    _entry = null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final selectedOpts = widget.options
        .where((o) => widget.selectedValues.contains(o.value))
        .toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: theme.foreground,
            ),
          ),
          const SizedBox(height: 8),
        ],
        CompositedTransformTarget(
          link: _layerLink,
          child: MouseRegion(
            cursor: widget.enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: GestureDetector(
              key: _triggerKey,
              behavior: HitTestBehavior.opaque,
              onTap: _toggle,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                constraints: const BoxConstraints(minHeight: 42),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: theme.surface,
                  borderRadius: theme.borderRadiusSm,
                  border: Border.all(
                    color: _isOpen
                        ? theme.primary.withValues(alpha: 0.85)
                        : _hovered
                            ? theme.borderStrong
                            : theme.border,
                    width: _isOpen ? 1.25 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: selectedOpts.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.only(left: 2),
                              child: Text(
                                widget.placeholder,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: theme.mutedForeground
                                      .withValues(alpha: 0.75),
                                ),
                              ),
                            )
                          : Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final opt in selectedOpts)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.secondary,
                                      borderRadius: BorderRadius.circular(
                                        math.max(4, theme.radiusSm - 2),
                                      ),
                                      border: Border.all(color: theme.border),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          opt.label,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: theme.foreground,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () => _toggleValue(opt.value),
                                          child: Icon(
                                            Icons.close_rounded,
                                            size: 13,
                                            color: theme.mutedForeground,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      _isOpen
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: theme.mutedForeground,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MultiSelectRow<T> extends StatefulWidget {
  const _MultiSelectRow({
    required this.option,
    required this.checked,
    required this.onTap,
  });

  final BitsSelectOption<T> option;
  final bool checked;
  final VoidCallback? onTap;

  @override
  State<_MultiSelectRow<T>> createState() => _MultiSelectRowState<T>();
}

class _MultiSelectRowState<T> extends State<_MultiSelectRow<T>> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return MouseRegion(
      cursor: widget.option.disabled
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: _hovered && !widget.option.disabled
                ? theme.surfaceHover
                : theme.surfaceHover.withValues(alpha: 0.0),
            borderRadius: BorderRadius.circular(theme.radiusSm),
          ),
          child: Row(
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: widget.checked
                      ? theme.primary
                      : theme.primary.withValues(alpha: 0.0),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: widget.checked ? theme.primary : theme.borderStrong,
                    width: 1.3,
                  ),
                ),
                alignment: Alignment.center,
                child: widget.checked
                    ? Icon(Icons.check_rounded,
                        size: 12, color: theme.primaryForeground)
                    : null,
              ),
              const SizedBox(width: 10),
              if (widget.option.icon != null) ...[
                Icon(widget.option.icon,
                    size: 15, color: theme.mutedForeground),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  widget.option.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                        widget.checked ? FontWeight.w600 : FontWeight.w400,
                    color: widget.option.disabled
                        ? theme.mutedForeground.withValues(alpha: 0.45)
                        : theme.foreground,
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
