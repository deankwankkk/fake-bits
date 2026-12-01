import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Descriptor for an attachment displayed inside [AiPromptComposer].
@immutable
class AiComposerAttachment {
  const AiComposerAttachment({
    required this.id,
    required this.name,
    this.meta,
    this.icon = Icons.insert_drive_file_outlined,
  });

  final String id;
  final String name;
  final String? meta;
  final IconData icon;
}

/// Modern AI prompt composer with auto-growing multiline input, Enter-to-send /
/// Shift+Enter newline handling, animated neural prism border, live prism orb,
/// model selector trigger chip, luminous capability pills (`Web Search`,
/// `Reasoning`, `Attach`), removable attachment chips, and a glowing Send /
/// Stop streaming action button.
class AiPromptComposer extends StatefulWidget {
  const AiPromptComposer({
    super.key,
    this.controller,
    this.focusNode,
    this.placeholder = 'Ask anything, or type / for commands...',
    this.onSend,
    this.onStop,
    this.isStreaming = false,
    this.enabled = true,
    this.modelLabel,
    this.onModelTap,
    this.modelSelector,
    this.showWebSearch = true,
    this.webSearchEnabled,
    this.onWebSearchChanged,
    this.showReasoning = true,
    this.reasoningEnabled,
    this.onReasoningChanged,
    this.showAttach = true,
    this.onAttachTap,
    this.attachments = const [],
    this.onRemoveAttachment,
    this.minLines = 1,
    this.maxLines = 6,
    this.leadingFooter,
    this.trailingFooter,
    this.borderRadius,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String placeholder;
  final ValueChanged<String>? onSend;
  final VoidCallback? onStop;
  final bool isStreaming;
  final bool enabled;

  /// Label displayed inside the built-in model selector trigger chip when
  /// [modelSelector] is not provided.
  final String? modelLabel;
  final VoidCallback? onModelTap;

  /// Optional custom widget (such as [AiModelSelector]) rendered in the model
  /// slot of the bottom toolbar.
  final Widget? modelSelector;

  final bool showWebSearch;
  final bool? webSearchEnabled;
  final ValueChanged<bool>? onWebSearchChanged;

  final bool showReasoning;
  final bool? reasoningEnabled;
  final ValueChanged<bool>? onReasoningChanged;

  final bool showAttach;
  final VoidCallback? onAttachTap;

  final List<AiComposerAttachment> attachments;
  final ValueChanged<AiComposerAttachment>? onRemoveAttachment;

  final int minLines;
  final int maxLines;
  final Widget? leadingFooter;
  final Widget? trailingFooter;
  final BorderRadius? borderRadius;

  @override
  State<AiPromptComposer> createState() => _AiPromptComposerState();
}

class _AiPromptComposerState extends State<AiPromptComposer>
    with TickerProviderStateMixin {
  TextEditingController? _internalController;
  FocusNode? _internalFocusNode;
  FocusOnKeyEventCallback? _previousOnKeyEvent;
  late final AnimationController _pulseController;
  late final AnimationController _borderController;

  bool _isFocused = false;
  bool _hasText = false;
  bool _localWebSearch = false;
  bool _localReasoning = false;
  bool _disableAnimations = false;

  TextEditingController get _controller =>
      widget.controller ?? _internalController!;

  FocusNode get _focusNode => widget.focusNode ?? _internalFocusNode!;

  bool get _webSearchActive => widget.webSearchEnabled ?? _localWebSearch;
  bool get _reasoningActive => widget.reasoningEnabled ?? _localReasoning;
  bool get _isEnergized => _isFocused || widget.isStreaming;

  bool get _canSend =>
      widget.enabled &&
      !widget.isStreaming &&
      (_hasText || widget.attachments.isNotEmpty);

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _internalController = TextEditingController();
    }
    if (widget.focusNode == null) {
      _internalFocusNode = FocusNode();
    }
    _hasText = _controller.text.trim().isNotEmpty;
    _controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
    _previousOnKeyEvent = _focusNode.onKeyEvent;
    _focusNode.onKeyEvent = _handleKeyEvent;

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _borderController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.isStreaming ? 2400 : 5200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _disableAnimations = reduce;
    _syncControllers();
  }

  void _syncControllers() {
    final targetBorderDuration = Duration(
      milliseconds: widget.isStreaming ? 2200 : (_isFocused ? 3200 : 5600),
    );
    if (_borderController.duration != targetBorderDuration) {
      _borderController.duration = targetBorderDuration;
      if (_borderController.isAnimating) {
        _borderController.repeat();
      }
    }

    if (_disableAnimations) {
      if (_borderController.isAnimating) _borderController.stop();
      if (_pulseController.isAnimating) {
        _pulseController.stop();
        _pulseController.value = 0;
      }
      return;
    }

    if (!_borderController.isAnimating) {
      _borderController.repeat();
    }

    if (widget.isStreaming) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else if (_pulseController.isAnimating || _pulseController.value != 0) {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void didUpdateWidget(covariant AiPromptComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onTextChanged);
      if (widget.controller == null && _internalController == null) {
        _internalController = TextEditingController();
      }
      _controller.addListener(_onTextChanged);
      _hasText = _controller.text.trim().isNotEmpty;
    }
    if (oldWidget.focusNode != widget.focusNode) {
      if (oldWidget.focusNode != null) {
        oldWidget.focusNode!.removeListener(_onFocusChanged);
        if (oldWidget.focusNode!.onKeyEvent == _handleKeyEvent) {
          oldWidget.focusNode!.onKeyEvent = _previousOnKeyEvent;
        }
      }
      if (widget.focusNode == null && _internalFocusNode == null) {
        _internalFocusNode = FocusNode();
      }
      _focusNode.addListener(_onFocusChanged);
      _previousOnKeyEvent = _focusNode.onKeyEvent;
      _focusNode.onKeyEvent = _handleKeyEvent;
    }
    if (oldWidget.isStreaming != widget.isStreaming) {
      _syncControllers();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChanged);
    if (widget.focusNode != null && _focusNode.onKeyEvent == _handleKeyEvent) {
      _focusNode.onKeyEvent = _previousOnKeyEvent;
    }
    _internalController?.dispose();
    _internalFocusNode?.dispose();
    _pulseController.dispose();
    _borderController.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final nextHasText = _controller.text.trim().isNotEmpty;
    if (nextHasText != _hasText) {
      setState(() => _hasText = nextHasText);
    }
  }

  void _onFocusChanged() {
    if (_isFocused != _focusNode.hasFocus) {
      setState(() => _isFocused = _focusNode.hasFocus);
      _syncControllers();
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final isEnter = event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter;
    if (!isEnter) return KeyEventResult.ignored;

    final isShift = HardwareKeyboard.instance.isShiftPressed;
    if (isShift) {
      return KeyEventResult.ignored;
    }
    if (_canSend) {
      _submit();
    }
    return KeyEventResult.handled;
  }

  void _submit() {
    if (!_canSend) return;
    final text = _controller.text.trim();
    widget.onSend?.call(text);
    if (widget.controller == null) {
      _controller.clear();
    }
  }

  void _toggleWebSearch() {
    if (!widget.enabled) return;
    final next = !_webSearchActive;
    if (widget.webSearchEnabled == null) {
      setState(() => _localWebSearch = next);
    }
    widget.onWebSearchChanged?.call(next);
  }

  void _toggleReasoning() {
    if (!widget.enabled) return;
    final next = !_reasoningActive;
    if (widget.reasoningEnabled == null) {
      setState(() => _localReasoning = next);
    }
    widget.onReasoningChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations = _disableAnimations;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final radius = widget.borderRadius ?? theme.borderRadiusLg;
    final energized = _isEnergized;

    final cardSurface = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark ? (energized ? 0.65 : 0.42) : (energized ? 0.55 : 0.30),
    )!;

    final targetIntensity = energized ? 0.95 : 0.28;
    final borderStroke = energized ? 1.65 : 1.1;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: targetIntensity),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, intensity, child) {
        return AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: cardSurface,
            borderRadius: radius,
            border: Border.all(
              color: theme.border.withValues(
                alpha: energized ? 0.0 : (theme.isDark ? 0.45 : 0.55),
              ),
              width: 1,
            ),
            boxShadow: energized
                ? [
                    BoxShadow(
                      color: ai.cyan.withValues(
                        alpha: theme.isDark ? 0.22 : 0.14,
                      ),
                      blurRadius: 22,
                      spreadRadius: -2,
                      offset: const Offset(-4, 6),
                    ),
                    BoxShadow(
                      color: ai.violet.withValues(
                        alpha: theme.isDark ? 0.20 : 0.12,
                      ),
                      blurRadius: 24,
                      spreadRadius: -2,
                      offset: const Offset(4, 6),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: ai.glow.withValues(
                        alpha: theme.isDark ? 0.08 : 0.05,
                      ),
                      blurRadius: 14,
                      spreadRadius: -4,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: AnimatedBuilder(
            animation: _borderController,
            builder: (context, innerChild) {
              return CustomPaint(
                foregroundPainter: AiNeuralBorderPainter(
                  progress: _borderController.value,
                  colors: ai.spectrum,
                  radius: radius,
                  strokeWidth: borderStroke,
                  intensity: intensity,
                ),
                child: innerChild,
              );
            },
            child: child,
          ),
        );
      },
      child: ClipRRect(
        borderRadius: radius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Sleek neural energy status accent strip along top edge
            SizedBox(
              height: widget.isStreaming ? 2.0 : 1.5,
              child: widget.isStreaming && !disableAnimations
                  ? AnimatedBuilder(
                      animation: _borderController,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: AiScanLinePainter(
                            progress: _borderController.value,
                            colors: [ai.cyan, ai.violet, ai.emerald],
                          ),
                        );
                      },
                    )
                  : DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            ai.cyan.withValues(alpha: 0.0),
                            ai.cyan.withValues(
                              alpha: energized
                                  ? (theme.isDark ? 0.72 : 0.58)
                                  : (theme.isDark ? 0.28 : 0.20),
                            ),
                            ai.violet.withValues(
                              alpha: energized
                                  ? (theme.isDark ? 0.72 : 0.58)
                                  : (theme.isDark ? 0.28 : 0.20),
                            ),
                            ai.emerald.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 0.32, 0.68, 1.0],
                        ),
                      ),
                    ),
            ),
            if (widget.attachments.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 11, 12, 0),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final attachment in widget.attachments)
                      _AttachmentChip(
                        attachment: attachment,
                        enabled: widget.enabled,
                        onRemove: widget.onRemoveAttachment != null
                            ? () => widget.onRemoveAttachment!(attachment)
                            : null,
                      ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 11, 14, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1, right: 10),
                    child: AiPrismOrb(
                      size: 20,
                      active: energized,
                      speaking: widget.isStreaming,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      enabled: widget.enabled,
                      minLines: widget.minLines,
                      maxLines: widget.maxLines,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      cursorColor: ai.cyan,
                      style: TextStyle(
                        color: theme.foreground,
                        fontSize: 14,
                        height: 1.5,
                        letterSpacing: -0.1,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                        hintText: widget.placeholder,
                        hintStyle: TextStyle(
                          color: theme.mutedForeground,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (widget.leadingFooter != null) widget.leadingFooter!,
                        if (widget.modelSelector != null)
                          widget.modelSelector!
                        else if (widget.modelLabel != null)
                          _ModelTriggerChip(
                            label: widget.modelLabel!,
                            enabled:
                                widget.enabled && widget.onModelTap != null,
                            onTap: widget.onModelTap,
                          ),
                        if (widget.showWebSearch)
                          _CapabilityPill(
                            icon: Icons.language_rounded,
                            label: 'Web Search',
                            active: _webSearchActive,
                            enabled: widget.enabled,
                            accentPrimary: ai.cyan,
                            accentSecondary: ai.emerald,
                            onTap: _toggleWebSearch,
                          ),
                        if (widget.showReasoning)
                          _CapabilityPill(
                            icon: Icons.auto_awesome_outlined,
                            label: 'Reasoning',
                            active: _reasoningActive,
                            enabled: widget.enabled,
                            accentPrimary: ai.violet,
                            accentSecondary: ai.cyan,
                            onTap: _toggleReasoning,
                          ),
                        if (widget.showAttach)
                          _CapabilityPill(
                            icon: Icons.attach_file_rounded,
                            label: 'Attach',
                            active: false,
                            enabled:
                                widget.enabled && widget.onAttachTap != null,
                            accentPrimary: ai.emerald,
                            accentSecondary: ai.cyan,
                            onTap: widget.onAttachTap,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (widget.trailingFooter != null) ...[
                    widget.trailingFooter!,
                    const SizedBox(width: 8),
                  ],
                  _SendStopButton(
                    isStreaming: widget.isStreaming,
                    canSend: _canSend,
                    pulseController: _pulseController,
                    borderController: _borderController,
                    disableAnimations: disableAnimations,
                    onSend: _submit,
                    onStop: widget.onStop,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModelTriggerChip extends StatefulWidget {
  const _ModelTriggerChip({
    required this.label,
    required this.enabled,
    this.onTap,
  });

  final String label;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  State<_ModelTriggerChip> createState() => _ModelTriggerChipState();
}

class _ModelTriggerChipState extends State<_ModelTriggerChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final activeHover = _hovered && widget.enabled;

    return MouseRegion(
      cursor: widget.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.enabled ? widget.onTap : null,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: activeHover
                ? Color.lerp(
                    theme.surfaceHover,
                    ai.cyan,
                    theme.isDark ? 0.12 : 0.08,
                  )
                : Color.lerp(
                    theme.surfaceElevated,
                    ai.surfaceTint,
                    theme.isDark ? 0.5 : 0.4,
                  ),
            borderRadius: theme.borderRadiusSm,
            border: Border.all(
              color: activeHover
                  ? ai.cyan.withValues(alpha: theme.isDark ? 0.55 : 0.45)
                  : theme.border,
            ),
            boxShadow: activeHover
                ? [
                    BoxShadow(
                      color: ai.cyan.withValues(
                        alpha: theme.isDark ? 0.18 : 0.10,
                      ),
                      blurRadius: 10,
                    ),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6.5,
                height: 6.5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [ai.cyan, ai.violet],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: ai.cyan.withValues(alpha: 0.65),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.foreground,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              const SizedBox(width: 3),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 14,
                color: theme.mutedForeground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CapabilityPill extends StatefulWidget {
  const _CapabilityPill({
    required this.icon,
    required this.label,
    required this.active,
    required this.enabled,
    required this.accentPrimary,
    required this.accentSecondary,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final bool enabled;
  final Color accentPrimary;
  final Color accentSecondary;
  final VoidCallback? onTap;

  @override
  State<_CapabilityPill> createState() => _CapabilityPillState();
}

class _CapabilityPillState extends State<_CapabilityPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final activeHover = _hovered && widget.enabled;

    final LinearGradient bgGradient;
    final Color border;
    final Color fg;

    if (widget.active) {
      bgGradient = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          widget.accentPrimary.withValues(alpha: theme.isDark ? 0.24 : 0.15),
          widget.accentSecondary.withValues(alpha: theme.isDark ? 0.18 : 0.11),
        ],
      );
      border = widget.accentPrimary.withValues(
        alpha: theme.isDark ? 0.65 : 0.50,
      );
      fg = theme.foreground;
    } else if (activeHover) {
      bgGradient = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          theme.surfaceHover,
          Color.lerp(
            theme.surfaceHover,
            widget.accentPrimary,
            theme.isDark ? 0.10 : 0.06,
          )!,
        ],
      );
      border = widget.accentPrimary.withValues(
        alpha: theme.isDark ? 0.34 : 0.28,
      );
      fg = theme.foreground;
    } else {
      bgGradient = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          widget.accentPrimary.withValues(alpha: 0.0),
          widget.accentSecondary.withValues(alpha: 0.0),
        ],
      );
      border = theme.border;
      fg = theme.mutedForeground;
    }

    return MouseRegion(
      cursor: widget.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.enabled ? widget.onTap : null,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            gradient: bgGradient,
            borderRadius: theme.borderRadiusSm,
            border: Border.all(color: border),
            boxShadow: widget.active
                ? [
                    BoxShadow(
                      color: widget.accentPrimary.withValues(
                        alpha: theme.isDark ? 0.24 : 0.14,
                      ),
                      blurRadius: 10,
                      spreadRadius: -1,
                    ),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.icon,
                size: 13.5,
                color: widget.active ? widget.accentPrimary : fg,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontSize: 12,
                    fontWeight:
                        widget.active ? FontWeight.w600 : FontWeight.w500,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              if (widget.active) ...[
                const SizedBox(width: 5),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: widget.accentPrimary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: widget.accentPrimary.withValues(alpha: 0.85),
                        blurRadius: 5,
                        spreadRadius: 0.5,
                      ),
                    ],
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

class _AttachmentChip extends StatefulWidget {
  const _AttachmentChip({
    required this.attachment,
    required this.enabled,
    this.onRemove,
  });

  final AiComposerAttachment attachment;
  final bool enabled;
  final VoidCallback? onRemove;

  @override
  State<_AttachmentChip> createState() => _AttachmentChipState();
}

class _AttachmentChipState extends State<_AttachmentChip> {
  bool _hovered = false;
  bool _closeHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 140),
        padding: const EdgeInsets.fromLTRB(8, 5, 6, 5),
        decoration: BoxDecoration(
          color: _hovered
              ? theme.surfaceHover
              : Color.lerp(
                  theme.surfaceElevated,
                  ai.surfaceTint,
                  theme.isDark ? 0.45 : 0.35,
                ),
          borderRadius: theme.borderRadiusSm,
          border: Border.all(
            color: _hovered
                ? ai.cyan.withValues(alpha: theme.isDark ? 0.50 : 0.40)
                : theme.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              widget.attachment.icon,
              size: 13.5,
              color: ai.cyan,
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: Text(
                widget.attachment.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.foreground,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (widget.attachment.meta != null) ...[
              const SizedBox(width: 5),
              Text(
                widget.attachment.meta!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.mutedForeground,
                  fontSize: 11,
                ),
              ),
            ],
            if (widget.onRemove != null) ...[
              const SizedBox(width: 4),
              MouseRegion(
                cursor: widget.enabled
                    ? SystemMouseCursors.click
                    : SystemMouseCursors.basic,
                onEnter: (_) => setState(() => _closeHovered = true),
                onExit: (_) => setState(() => _closeHovered = false),
                child: GestureDetector(
                  onTap: widget.enabled ? widget.onRemove : null,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: _closeHovered
                          ? theme.foreground.withValues(alpha: 0.12)
                          : theme.foreground.withValues(alpha: 0.0),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 12.5,
                      color: _closeHovered
                          ? theme.foreground
                          : theme.mutedForeground,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SendStopButton extends StatefulWidget {
  const _SendStopButton({
    required this.isStreaming,
    required this.canSend,
    required this.pulseController,
    required this.borderController,
    required this.disableAnimations,
    required this.onSend,
    this.onStop,
  });

  final bool isStreaming;
  final bool canSend;
  final AnimationController pulseController;
  final AnimationController borderController;
  final bool disableAnimations;
  final VoidCallback onSend;
  final VoidCallback? onStop;

  @override
  State<_SendStopButton> createState() => _SendStopButtonState();
}

class _SendStopButtonState extends State<_SendStopButton> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _interactive =>
      widget.isStreaming ? widget.onStop != null : widget.canSend;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final duration = widget.disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 160);
    final btnRadius = BorderRadius.circular(theme.radiusSm + 3);

    return MouseRegion(
      cursor: _interactive
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        onTapDown: _interactive ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _interactive ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          if (widget.isStreaming) {
            widget.onStop?.call();
          } else if (widget.canSend) {
            widget.onSend();
          }
        },
        child: AnimatedScale(
          scale: _pressed ? 0.91 : (_hovered && _interactive ? 1.04 : 1.0),
          duration: duration,
          curve: Curves.easeOutCubic,
          child: AnimatedBuilder(
            animation: Listenable.merge([
              widget.pulseController,
              widget.borderController,
            ]),
            builder: (context, child) {
              final pulse = widget.isStreaming && !widget.disableAnimations
                  ? widget.pulseController.value
                  : 0.0;

              final BoxDecoration decoration;
              if (widget.isStreaming) {
                decoration = BoxDecoration(
                  color: Color.lerp(
                    theme.surfaceElevated,
                    ai.surfaceTint,
                    theme.isDark ? 0.7 : 0.5,
                  ),
                  borderRadius: btnRadius,
                  boxShadow: [
                    BoxShadow(
                      color: ai.cyan.withValues(
                        alpha: (theme.isDark ? 0.34 : 0.22) * (1 - pulse * 0.45),
                      ),
                      blurRadius: 10 + 4 * pulse,
                      spreadRadius: 1.0 + 1.0 * pulse,
                    ),
                    BoxShadow(
                      color: ai.violet.withValues(
                        alpha: (theme.isDark ? 0.26 : 0.16) * (0.55 + pulse * 0.45),
                      ),
                      blurRadius: 12,
                      spreadRadius: 0.5,
                    ),
                  ],
                );
              } else if (widget.canSend) {
                decoration = BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      _hovered
                          ? Color.lerp(ai.cyan, Colors.white, 0.12)!
                          : ai.cyan,
                      _hovered
                          ? Color.lerp(ai.violet, Colors.white, 0.12)!
                          : ai.violet,
                    ],
                  ),
                  borderRadius: btnRadius,
                  boxShadow: [
                    BoxShadow(
                      color: ai.cyan.withValues(
                        alpha: _hovered
                            ? (theme.isDark ? 0.48 : 0.36)
                            : (theme.isDark ? 0.34 : 0.24),
                      ),
                      blurRadius: _hovered ? 14 : 10,
                      offset: const Offset(-1, 2),
                    ),
                    BoxShadow(
                      color: ai.violet.withValues(
                        alpha: _hovered
                            ? (theme.isDark ? 0.42 : 0.30)
                            : (theme.isDark ? 0.28 : 0.20),
                      ),
                      blurRadius: _hovered ? 14 : 10,
                      offset: const Offset(1, 2),
                    ),
                  ],
                );
              } else {
                decoration = BoxDecoration(
                  color: theme.surfaceElevated,
                  borderRadius: btnRadius,
                  border: Border.all(color: theme.border),
                );
              }

              Widget core = Container(
                width: 34,
                height: 34,
                decoration: decoration,
                alignment: Alignment.center,
                child: child,
              );

              if (widget.isStreaming) {
                core = CustomPaint(
                  foregroundPainter: AiNeuralBorderPainter(
                    progress: widget.borderController.value,
                    colors: ai.spectrum,
                    radius: btnRadius,
                    strokeWidth: 2.0,
                    intensity: 0.95,
                  ),
                  child: core,
                );
              }

              return core;
            },
            child: AnimatedSwitcher(
              duration: duration,
              transitionBuilder: (child, anim) => ScaleTransition(
                scale: anim,
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: widget.isStreaming
                  ? Container(
                      key: const ValueKey('stop'),
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [ai.cyan, ai.violet],
                        ),
                        borderRadius: BorderRadius.circular(2.5),
                        boxShadow: [
                          BoxShadow(
                            color: ai.cyan.withValues(alpha: 0.55),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    )
                  : Icon(
                      Icons.arrow_upward_rounded,
                      key: const ValueKey('send'),
                      size: 17.5,
                      color: widget.canSend
                          ? Colors.white
                          : theme.mutedForeground.withValues(alpha: 0.55),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
