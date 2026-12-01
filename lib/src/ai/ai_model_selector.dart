import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Descriptor for an AI model option inside [AiModelSelector].
@immutable
class AiModelOption {
  const AiModelOption({
    required this.id,
    required this.name,
    required this.provider,
    this.contextWindow,
    this.capabilities = const [],
    this.description,
    this.badge,
    this.icon,
  });

  final String id;
  final String name;
  final String provider;

  /// Context window label such as `'200K'` or `'1M'`.
  final String? contextWindow;

  /// Capability badges such as `['Vision', 'Reasoning', 'Fast']`.
  final List<String> capabilities;
  final String? description;
  final String? badge;
  final IconData? icon;
}

/// Anchored searchable model picker popover grouped by provider, displaying
/// context window tags (`200K`) and capability badges (`Vision`, `Reasoning`,
/// `Fast`).
class AiModelSelector extends StatefulWidget {
  const AiModelSelector({
    super.key,
    required this.models,
    required this.selectedId,
    required this.onChanged,
    this.placeholder = 'Select model',
    this.searchHint = 'Search models or capabilities...',
    this.emptyText = 'No matching models',
    this.popoverWidth = 340,
    this.maxPopoverHeight = 360,
    this.enabled = true,
    this.compact = false,
  });

  final List<AiModelOption> models;
  final String? selectedId;
  final ValueChanged<AiModelOption>? onChanged;
  final String placeholder;
  final String searchHint;
  final String emptyText;
  final double popoverWidth;
  final double maxPopoverHeight;
  final bool enabled;
  final bool compact;

  @override
  State<AiModelSelector> createState() => _AiModelSelectorState();
}

class _AiModelSelectorState extends State<AiModelSelector>
    with SingleTickerProviderStateMixin {
  final LayerLink _layerLink = LayerLink();
  final GlobalKey _triggerKey = GlobalKey();
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;

  OverlayEntry? _overlayEntry;
  bool _isOpen = false;
  bool _hovered = false;
  bool _openUpward = false;
  String _query = '';

  bool get _enabled => widget.enabled && widget.onChanged != null;

  AiModelOption? get _selectedModel {
    for (final model in widget.models) {
      if (model.id == widget.selectedId) return model;
    }
    return null;
  }

  Map<String, List<AiModelOption>> get _groupedFilteredModels {
    final lower = _query.trim().toLowerCase();
    final grouped = <String, List<AiModelOption>>{};
    for (final model in widget.models) {
      final matches = lower.isEmpty ||
          model.name.toLowerCase().contains(lower) ||
          model.provider.toLowerCase().contains(lower) ||
          (model.description?.toLowerCase().contains(lower) ?? false) ||
          model.capabilities.any((c) => c.toLowerCase().contains(lower));
      if (matches) {
        grouped.putIfAbsent(model.provider, () => []).add(model);
      }
    }
    return grouped;
  }

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 165),
      reverseDuration: const Duration(milliseconds: 115),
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
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
  }

  @override
  void didUpdateWidget(covariant AiModelSelector oldWidget) {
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
    _searchController.dispose();
    _searchFocusNode.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _toggle() {
    if (!_enabled) return;
    if (_isOpen) {
      _close();
    } else {
      _open();
    }
  }

  void _open() {
    if (_isOpen) return;
    final renderBox =
        _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final offset = renderBox.localToGlobal(Offset.zero);
    final triggerSize = renderBox.size;
    final media = MediaQuery.of(context);
    final spaceBelow =
        media.size.height - (offset.dy + triggerSize.height) - 16;
    final spaceAbove = offset.dy - 16;
    final desiredHeight = math.min(widget.maxPopoverHeight, 320.0);
    _openUpward = spaceBelow < desiredHeight && spaceAbove > spaceBelow;

    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    _query = '';
    _searchController.clear();
    _isOpen = true;

    _overlayEntry = OverlayEntry(
      builder: (overlayContext) => _buildPopoverOverlay(
        overlayContext,
        triggerSize: triggerSize,
        screenWidth: media.size.width,
        triggerGlobalX: offset.dx,
      ),
    );

    Overlay.of(context, rootOverlay: true).insert(_overlayEntry!);

    if (disableAnimations) {
      _animController.value = 1.0;
    } else {
      _animController.forward(from: 0);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isOpen && mounted) {
        _searchFocusNode.requestFocus();
      }
    });
    setState(() {});
  }

  Future<void> _close() async {
    if (!_isOpen) return;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!disableAnimations) {
      await _animController.reverse();
    }
    if (!mounted) return;
    _removeOverlayImmediate();
    setState(() {});
  }

  void _removeOverlayImmediate() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    _isOpen = false;
  }

  void _select(AiModelOption option) {
    widget.onChanged?.call(option);
    _close();
  }

  Widget _buildPopoverOverlay(
    BuildContext overlayContext, {
    required Size triggerSize,
    required double screenWidth,
    required double triggerGlobalX,
  }) {
    final theme = BitsTheme.of(context);
    final grouped = _groupedFilteredModels;
    final width = math.min(widget.popoverWidth, screenWidth - 24);
    final overflowRight = (triggerGlobalX + width) - (screenWidth - 12);
    final dxOffset = overflowRight > 0 ? -overflowRight : 0.0;

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _close,
            child: const SizedBox.expand(),
          ),
        ),
        CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          targetAnchor:
              _openUpward ? Alignment.topLeft : Alignment.bottomLeft,
          followerAnchor:
              _openUpward ? Alignment.bottomLeft : Alignment.topLeft,
          offset: Offset(dxOffset, _openUpward ? -6 : 6),
          child: Focus(
            onKeyEvent: (_, event) {
              if (event is KeyDownEvent &&
                  event.logicalKey == LogicalKeyboardKey.escape) {
                _close();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: FadeTransition(
              opacity: _fadeAnim,
              child: ScaleTransition(
                scale: _scaleAnim,
                alignment:
                    _openUpward ? Alignment.bottomLeft : Alignment.topLeft,
                child: Material(
                  type: MaterialType.transparency,
                  child: Container(
                    width: width,
                    constraints: BoxConstraints(
                      maxHeight: widget.maxPopoverHeight,
                    ),
                    decoration: BoxDecoration(
                      color: theme.surface,
                      borderRadius: theme.borderRadiusMd,
                      border: Border.all(color: theme.borderStrong),
                      boxShadow: theme.floatingShadow,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: theme.border),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                size: 15,
                                color: theme.mutedForeground,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  focusNode: _searchFocusNode,
                                  onChanged: (value) {
                                    _query = value;
                                    _overlayEntry?.markNeedsBuild();
                                  },
                                  cursorColor: theme.primary,
                                  style: TextStyle(
                                    color: theme.foreground,
                                    fontSize: 13,
                                  ),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.zero,
                                    hintText: widget.searchHint,
                                    hintStyle: TextStyle(
                                      color: theme.mutedForeground,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                              if (_query.isNotEmpty)
                                GestureDetector(
                                  onTap: () {
                                    _query = '';
                                    _searchController.clear();
                                    _overlayEntry?.markNeedsBuild();
                                  },
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 14,
                                    color: theme.mutedForeground,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Flexible(
                          child: grouped.isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Text(
                                    widget.emptyText,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: theme.mutedForeground,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                )
                              : ListView(
                                  shrinkWrap: true,
                                  padding: const EdgeInsets.all(6),
                                  children: [
                                    for (final entry in grouped.entries) ...[
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          8,
                                          8,
                                          8,
                                          4,
                                        ),
                                        child: Text(
                                          entry.key.toUpperCase(),
                                          style: TextStyle(
                                            color: theme.mutedForeground,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                      ),
                                      for (final model in entry.value)
                                        _ModelOptionTile(
                                          model: model,
                                          selected:
                                              model.id == widget.selectedId,
                                          onTap: () => _select(model),
                                        ),
                                    ],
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final selected = _selectedModel;

    return CompositedTransformTarget(
      link: _layerLink,
      child: MouseRegion(
        key: _triggerKey,
        cursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: _toggle,
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 140),
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 9 : 11,
              vertical: widget.compact ? 5.5 : 7,
            ),
            decoration: BoxDecoration(
              color: _isOpen || _hovered
                  ? theme.surfaceHover
                  : theme.surfaceElevated,
              borderRadius: theme.borderRadiusSm,
              border: Border.all(
                color: _isOpen || _hovered ? theme.borderStrong : theme.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected?.icon != null)
                  Icon(
                    selected!.icon,
                    size: 14,
                    color: theme.primary,
                  )
                else
                  Container(
                    width: 6.5,
                    height: 6.5,
                    decoration: BoxDecoration(
                      color: selected != null
                          ? theme.primary
                          : theme.mutedForeground,
                      shape: BoxShape.circle,
                    ),
                  ),
                const SizedBox(width: 7),
                Text(
                  selected?.name ?? widget.placeholder,
                  style: TextStyle(
                    color: selected != null
                        ? theme.foreground
                        : theme.mutedForeground,
                    fontSize: widget.compact ? 12 : 13,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.1,
                  ),
                ),
                if (selected?.contextWindow != null && !widget.compact) ...[
                  const SizedBox(width: 7),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: theme.surface,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: theme.border),
                    ),
                    child: Text(
                      selected!.contextWindow!,
                      style: TextStyle(
                        color: theme.mutedForeground,
                        fontSize: 10,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 5),
                AnimatedRotation(
                  turns: _isOpen ? 0.5 : 0.0,
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 15,
                    color: theme.mutedForeground,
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

class _ModelOptionTile extends StatefulWidget {
  const _ModelOptionTile({
    required this.model,
    required this.selected,
    required this.onTap,
  });

  final AiModelOption model;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_ModelOptionTile> createState() => _ModelOptionTileState();
}

class _ModelOptionTileState extends State<_ModelOptionTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final bg = widget.selected
        ? theme.primary.withValues(alpha: theme.isDark ? 0.14 : 0.08)
        : (_hovered
            ? theme.surfaceHover
            : theme.surfaceHover.withValues(alpha: 0.0));

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
          margin: const EdgeInsets.symmetric(vertical: 1.5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: theme.borderRadiusSm,
            border: Border.all(
              color: widget.selected
                  ? theme.primary.withValues(alpha: 0.35)
                  : theme.primary.withValues(alpha: 0.0),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        if (widget.model.icon != null) ...[
                          Icon(
                            widget.model.icon,
                            size: 14,
                            color: widget.selected
                                ? theme.primary
                                : theme.mutedForeground,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            widget.model.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: theme.foreground,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.1,
                            ),
                          ),
                        ),
                        if (widget.model.badge != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: theme.primary.withValues(
                                alpha: theme.isDark ? 0.22 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              widget.model.badge!,
                              style: TextStyle(
                                color: theme.foreground,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (widget.model.description != null) ...[
                      const SizedBox(height: 2.5),
                      Text(
                        widget.model.description!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.mutedForeground,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                    if (widget.model.contextWindow != null ||
                        widget.model.capabilities.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 5,
                        runSpacing: 4,
                        children: [
                          if (widget.model.contextWindow != null)
                            _MetaBadge(
                              label: widget.model.contextWindow!,
                              isMonospace: true,
                              emphasized: true,
                            ),
                          for (final cap in widget.model.capabilities)
                            _MetaBadge(label: cap),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 18,
                height: 18,
                child: widget.selected
                    ? Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: theme.primary,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({
    required this.label,
    this.isMonospace = false,
    this.emphasized = false,
  });

  final String label;
  final bool isMonospace;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.5),
      decoration: BoxDecoration(
        color: emphasized ? theme.surfaceElevated : theme.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: emphasized ? theme.borderStrong : theme.border,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: emphasized ? theme.foreground : theme.mutedForeground,
          fontSize: 10,
          fontFamily: isMonospace ? 'monospace' : null,
          fontWeight: emphasized ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }
}
