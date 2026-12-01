import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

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

/// Anchored searchable model picker popover grouped by provider, featuring a
/// live [AiPrismOrb] trigger chip, translucent Neural Prism dropdown panel,
/// semantic capability chips, and a visual context-window capacity bar.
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
    with TickerProviderStateMixin {
  final LayerLink _layerLink = LayerLink();
  final GlobalKey _triggerKey = GlobalKey();
  late final AnimationController _animController;
  late final AnimationController _borderController;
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
      duration: const Duration(milliseconds: 170),
      reverseDuration: const Duration(milliseconds: 120),
    );
    _borderController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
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
    _borderController.dispose();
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
      _borderController.repeat();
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
    _borderController.stop();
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
    final ai = AiNeuralColors.of(theme);
    final grouped = _groupedFilteredModels;
    final width = math.min(widget.popoverWidth, screenWidth - 24);
    final overflowRight = (triggerGlobalX + width) - (screenWidth - 12);
    final dxOffset = overflowRight > 0 ? -overflowRight : 0.0;

    final panelBg = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark ? 0.55 : 0.3,
    )!
        .withValues(alpha: theme.isDark ? 0.90 : 0.94);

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
                      borderRadius: theme.borderRadiusMd,
                      border: Border.all(
                        color: Color.lerp(
                          theme.borderStrong,
                          ai.cyan,
                          theme.isDark ? 0.32 : 0.24,
                        )!,
                      ),
                      boxShadow: [
                        ...theme.floatingShadow,
                        BoxShadow(
                          color: ai.cyan.withValues(
                            alpha: theme.isDark ? 0.14 : 0.08,
                          ),
                          blurRadius: 20,
                          spreadRadius: -2,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        (theme.radiusMd - 1).clamp(0.0, 999.0),
                      ),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                        child: ColoredBox(
                          color: panelBg,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Top 1.5px neural gradient hairline
                              Container(
                                height: 1.5,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [ai.cyan, ai.violet, ai.emerald],
                                  ),
                                ),
                              ),
                              // Search header
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.surfaceElevated.withValues(
                                    alpha: theme.isDark ? 0.45 : 0.55,
                                  ),
                                  border: Border(
                                    bottom: BorderSide(
                                      color: theme.border.withValues(alpha: 0.9),
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.search_rounded,
                                      size: 15,
                                      color: ai.cyan.withValues(
                                        alpha: theme.isDark ? 0.9 : 0.8,
                                      ),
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
                                        cursorColor: ai.cyan,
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
                                            fontSize: 12.5,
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
                                    : RepaintBoundary(
                                        child: Builder(
                                          builder: (context) {
                                            final rows = <Object>[
                                              for (final entry
                                                  in grouped.entries) ...[
                                                entry.key,
                                                ...entry.value,
                                              ],
                                            ];
                                            final modelCount =
                                                rows.length - grouped.length;
                                            return SizedBox(
                                              height: math.min(
                                                grouped.length * 28.0 +
                                                    modelCount * 64.0 +
                                                    12.0,
                                                290.0,
                                              ),
                                              child: ListView.builder(
                                                padding:
                                                    const EdgeInsets.all(6),
                                                itemCount: rows.length,
                                                itemBuilder: (context, idx) {
                                                  final row = rows[idx];
                                                  if (row is String) {
                                                    return Padding(
                                                      padding: const EdgeInsets
                                                          .fromLTRB(
                                                        8,
                                                        8,
                                                        8,
                                                        4,
                                                      ),
                                                      child: Row(
                                                        children: [
                                                          Container(
                                                            width: 5,
                                                            height: 5,
                                                            decoration:
                                                                BoxDecoration(
                                                              color: ai.violet,
                                                              shape: BoxShape
                                                                  .circle,
                                                              boxShadow: [
                                                                BoxShadow(
                                                                  color: ai
                                                                      .violet
                                                                      .withValues(
                                                                    alpha: 0.55,
                                                                  ),
                                                                  blurRadius: 4,
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                              width: 6),
                                                          Flexible(
                                                            child: Text(
                                                              row.toUpperCase(),
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                              style: TextStyle(
                                                                color: theme
                                                                    .mutedForeground,
                                                                fontSize: 10,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                                letterSpacing:
                                                                    0.85,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    );
                                                  }
                                                  final model =
                                                      row as AiModelOption;
                                                  return _ModelOptionTile(
                                                    model: model,
                                                    selected: model.id ==
                                                        widget.selectedId,
                                                    onTap: () => _select(model),
                                                  );
                                                },
                                              ),
                                            );
                                          },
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
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final selected = _selectedModel;

    final baseBg = Color.lerp(
      theme.surfaceElevated,
      ai.surfaceTint,
      theme.isDark ? 0.5 : 0.3,
    )!;
    final activeBg = Color.lerp(
      theme.surfaceHover,
      ai.cyan,
      theme.isDark ? 0.09 : 0.06,
    )!;
    final borderColor = _isOpen
        ? ai.cyan.withValues(alpha: theme.isDark ? 0.65 : 0.55)
        : (_hovered
            ? ai.cyan.withValues(alpha: theme.isDark ? 0.48 : 0.40)
            : Color.lerp(theme.border, ai.cyan, theme.isDark ? 0.16 : 0.12)!);
    final ctxFg = theme.isDark
        ? Color.lerp(ai.cyan, Colors.white, 0.25)!
        : Color.lerp(ai.cyan, const Color(0xFF0C4A6E), 0.35)!;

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
          child: AnimatedBuilder(
            animation: _borderController,
            builder: (context, child) {
              return CustomPaint(
                foregroundPainter: _isOpen
                    ? AiNeuralBorderPainter(
                        progress: disableAnimations
                            ? 0.0
                            : _borderController.value,
                        colors: ai.spectrum,
                        radius: theme.borderRadiusSm,
                        strokeWidth: 1.5,
                        intensity: theme.isDark ? 0.92 : 0.78,
                      )
                    : null,
                child: child,
              );
            },
            child: AnimatedContainer(
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 9 : 11,
                vertical: widget.compact ? 5.5 : 7,
              ),
              decoration: BoxDecoration(
                color: _isOpen || _hovered ? activeBg : baseBg,
                borderRadius: theme.borderRadiusSm,
                border: Border.all(color: borderColor),
                boxShadow: (_isOpen || _hovered)
                    ? [
                        BoxShadow(
                          color: ai.cyan.withValues(
                            alpha: _isOpen
                                ? (theme.isDark ? 0.24 : 0.14)
                                : (theme.isDark ? 0.14 : 0.08),
                          ),
                          blurRadius: _isOpen ? 14 : 10,
                          spreadRadius: -1,
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected != null)
                    AiPrismOrb(
                      size: widget.compact ? 16 : 18,
                      active: _isOpen || _hovered,
                      showSparkle: true,
                    )
                  else
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            ai.cyan.withValues(alpha: 0.7),
                            ai.violet.withValues(alpha: 0.7),
                          ],
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      selected?.name ?? widget.placeholder,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected != null
                            ? theme.foreground
                            : theme.mutedForeground,
                        fontSize: widget.compact ? 12 : 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.15,
                      ),
                    ),
                  ),
                  if (selected?.contextWindow != null && !widget.compact) ...[
                    const SizedBox(width: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5.5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: ai.cyan.withValues(
                          alpha: theme.isDark ? 0.14 : 0.10,
                        ),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: ai.cyan.withValues(
                            alpha: theme.isDark ? 0.36 : 0.28,
                          ),
                        ),
                      ),
                      child: Text(
                        selected!.contextWindow!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: ctxFg,
                          fontSize: 10,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 5),
                  AnimatedRotation(
                    turns: _isOpen ? 0.5 : 0.0,
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 160),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 15,
                      color: _isOpen || _hovered
                          ? ai.cyan
                          : theme.mutedForeground,
                    ),
                  ),
                ],
              ),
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

  static double _parseContextRatio(String raw) {
    final cleaned = raw.trim().toUpperCase().replaceAll(',', '');
    final match = RegExp(r'^(\d+(?:\.\d+)?)\s*([KMB])?').firstMatch(cleaned);
    if (match == null) return 0.45;
    final base = double.tryParse(match.group(1)!) ?? 128;
    final unit = match.group(2);
    final tokens = switch (unit) {
      'B' => base * 1000000000.0,
      'M' => base * 1000000.0,
      'K' => base * 1000.0,
      _ => base,
    };
    const minTokens = 16000.0;
    const maxTokens = 2000000.0;
    if (tokens <= minTokens) return 0.18;
    if (tokens >= maxTokens) return 1.0;
    final ratio = math.log(tokens / minTokens) / math.log(maxTokens / minTokens);
    return ratio.clamp(0.18, 1.0);
  }

  static Color _capabilityAccent(String cap, AiNeuralColors ai) {
    final lower = cap.toLowerCase();
    if (lower.contains('reason') ||
        lower.contains('think') ||
        lower.contains('deep') ||
        lower.contains('agent') ||
        lower.contains('pro')) {
      return ai.violet;
    }
    if (lower.contains('vision') ||
        lower.contains('image') ||
        lower.contains('multi') ||
        lower.contains('audio') ||
        lower.contains('search') ||
        lower.contains('web')) {
      return ai.cyan;
    }
    if (lower.contains('tool') ||
        lower.contains('fast') ||
        lower.contains('code') ||
        lower.contains('flash') ||
        lower.contains('mini') ||
        lower.contains('speed') ||
        lower.contains('json')) {
      return ai.emerald;
    }
    return ai.cyan;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final bg = widget.selected
        ? ai.cyan.withValues(alpha: theme.isDark ? 0.12 : 0.09)
        : (_hovered
            ? ai.cyan.withValues(alpha: theme.isDark ? 0.06 : 0.05)
            : ai.cyan.withValues(alpha: 0.0));

    final borderColor = widget.selected
        ? ai.cyan.withValues(alpha: theme.isDark ? 0.48 : 0.38)
        : (_hovered
            ? ai.cyan.withValues(alpha: theme.isDark ? 0.24 : 0.18)
            : ai.cyan.withValues(alpha: 0.0));

    final badgeFg = theme.isDark
        ? Color.lerp(ai.violet, Colors.white, 0.25)!
        : Color.lerp(ai.violet, const Color(0xFF4C1D95), 0.35)!;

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
              : const Duration(milliseconds: 130),
          padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 8.5),
          margin: const EdgeInsets.symmetric(vertical: 1.5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: theme.borderRadiusSm,
            border: Border.all(color: borderColor),
            boxShadow: widget.selected && theme.isDark
                ? [
                    BoxShadow(
                      color: ai.cyan.withValues(alpha: 0.12),
                      blurRadius: 10,
                    ),
                  ]
                : null,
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
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: (widget.selected
                                      ? ai.cyan
                                      : theme.mutedForeground)
                                  .withValues(alpha: theme.isDark ? 0.16 : 0.10),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              widget.model.icon,
                              size: 12.5,
                              color: widget.selected
                                  ? ai.cyan
                                  : theme.mutedForeground,
                            ),
                          ),
                          const SizedBox(width: 7),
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
                              horizontal: 5.5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: ai.violet.withValues(
                                alpha: theme.isDark ? 0.22 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: ai.violet.withValues(
                                  alpha: theme.isDark ? 0.42 : 0.30,
                                ),
                              ),
                            ),
                            child: Text(
                              widget.model.badge!,
                              style: TextStyle(
                                color: badgeFg,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (widget.model.description != null) ...[
                      const SizedBox(height: 3),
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
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 5,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (widget.model.contextWindow != null)
                            _ContextCapacityBadge(
                              label: widget.model.contextWindow!,
                              ratio: _parseContextRatio(
                                widget.model.contextWindow!,
                              ),
                              ai: ai,
                            ),
                          for (final cap in widget.model.capabilities)
                            _SemanticCapabilityBadge(
                              label: cap,
                              accent: _capabilityAccent(cap, ai),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 20,
                height: 20,
                child: widget.selected
                    ? Container(
                        decoration: BoxDecoration(
                          color: ai.cyan.withValues(
                            alpha: theme.isDark ? 0.22 : 0.14,
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: ai.cyan.withValues(alpha: 0.55),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.check_rounded,
                          size: 13,
                          color: theme.isDark
                              ? Color.lerp(ai.cyan, Colors.white, 0.25)!
                              : Color.lerp(ai.cyan, const Color(0xFF0C4A6E), 0.3)!,
                        ),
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

class _ContextCapacityBadge extends StatelessWidget {
  const _ContextCapacityBadge({
    required this.label,
    required this.ratio,
    required this.ai,
  });

  final String label;
  final double ratio;
  final AiNeuralColors ai;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final labelColor = theme.isDark
        ? Color.lerp(ai.cyan, Colors.white, 0.28)!
        : Color.lerp(ai.cyan, const Color(0xFF0C4A6E), 0.35)!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: theme.surfaceElevated.withValues(
          alpha: theme.isDark ? 0.85 : 0.95,
        ),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: Color.lerp(theme.border, ai.cyan, 0.28)!,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: labelColor,
              fontSize: 10,
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 5),
          Container(
            width: 30,
            height: 4,
            decoration: BoxDecoration(
              color: theme.border.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(999),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: ratio,
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [ai.cyan, ai.violet],
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SemanticCapabilityBadge extends StatelessWidget {
  const _SemanticCapabilityBadge({
    required this.label,
    required this.accent,
  });

  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final textColor = theme.isDark
        ? Color.lerp(accent, Colors.white, 0.26)!
        : Color.lerp(accent, Colors.black, 0.32)!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 2),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: theme.isDark ? 0.14 : 0.10),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: accent.withValues(alpha: theme.isDark ? 0.34 : 0.26),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
