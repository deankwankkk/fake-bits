import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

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
/// Shift+Enter newline handling, model selector trigger chip, toggleable
/// capability pills (`Web Search`, `Reasoning`, `Attach`), removable attachment
/// chips, and an animated Send / Stop streaming action button.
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
    with SingleTickerProviderStateMixin {
  TextEditingController? _internalController;
  FocusNode? _internalFocusNode;
  FocusOnKeyEventCallback? _previousOnKeyEvent;
  late final AnimationController _pulseController;

  bool _isFocused = false;
  bool _hasText = false;
  bool _localWebSearch = false;
  bool _localReasoning = false;

  TextEditingController get _controller =>
      widget.controller ?? _internalController!;

  FocusNode get _focusNode => widget.focusNode ?? _internalFocusNode!;

  bool get _webSearchActive => widget.webSearchEnabled ?? _localWebSearch;
  bool get _reasoningActive => widget.reasoningEnabled ?? _localReasoning;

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
    if (widget.isStreaming) {
      _pulseController.repeat(reverse: true);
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
      if (widget.isStreaming) {
        _pulseController.repeat(reverse: true);
      } else {
        _pulseController.stop();
        _pulseController.value = 0;
      }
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
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 160);
    final radius = widget.borderRadius ?? theme.borderRadiusLg;

    final borderColor = _isFocused
        ? theme.borderStrong
        : theme.border;

    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: radius,
        border: Border.all(color: borderColor, width: 1),
        boxShadow: _isFocused
            ? [
                BoxShadow(
                  color: theme.primary.withValues(alpha: theme.isDark ? 0.14 : 0.08),
                  blurRadius: 16,
                  spreadRadius: 0,
                  offset: const Offset(0, 4),
                ),
              ]
            : const [],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.attachments.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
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
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              enabled: widget.enabled,
              minLines: widget.minLines,
              maxLines: widget.maxLines,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              cursorColor: theme.primary,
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
                          enabled: widget.enabled && widget.onModelTap != null,
                          onTap: widget.onModelTap,
                        ),
                      if (widget.showWebSearch)
                        _CapabilityPill(
                          icon: Icons.language_rounded,
                          label: 'Web Search',
                          active: _webSearchActive,
                          enabled: widget.enabled,
                          onTap: _toggleWebSearch,
                        ),
                      if (widget.showReasoning)
                        _CapabilityPill(
                          icon: Icons.auto_awesome_outlined,
                          label: 'Reasoning',
                          active: _reasoningActive,
                          enabled: widget.enabled,
                          onTap: _toggleReasoning,
                        ),
                      if (widget.showAttach)
                        _CapabilityPill(
                          icon: Icons.attach_file_rounded,
                          label: 'Attach',
                          active: false,
                          enabled: widget.enabled && widget.onAttachTap != null,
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
                  disableAnimations: disableAnimations,
                  onSend: _submit,
                  onStop: widget.onStop,
                ),
              ],
            ),
          ),
        ],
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
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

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
            color: _hovered && widget.enabled
                ? theme.surfaceHover
                : theme.surfaceElevated,
            borderRadius: theme.borderRadiusSm,
            border: Border.all(
              color: _hovered && widget.enabled
                  ? theme.borderStrong
                  : theme.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: theme.accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                widget.label,
                style: TextStyle(
                  color: theme.foreground,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.1,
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
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final bool enabled;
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

    final Color bg;
    final Color border;
    final Color fg;

    if (widget.active) {
      bg = theme.primary.withValues(alpha: theme.isDark ? 0.16 : 0.10);
      border = theme.primary.withValues(alpha: theme.isDark ? 0.48 : 0.36);
      fg = theme.foreground;
    } else if (_hovered && widget.enabled) {
      bg = theme.surfaceHover;
      border = theme.borderStrong;
      fg = theme.foreground;
    } else {
      bg = theme.surfaceHover.withValues(alpha: 0.0);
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
              : const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: theme.borderRadiusSm,
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.icon,
                size: 13.5,
                color: widget.active ? theme.primary : fg,
              ),
              const SizedBox(width: 5),
              Text(
                widget.label,
                style: TextStyle(
                  color: fg,
                  fontSize: 12,
                  fontWeight: widget.active ? FontWeight.w600 : FontWeight.w500,
                  letterSpacing: -0.1,
                ),
              ),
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
          color: _hovered ? theme.surfaceHover : theme.surfaceElevated,
          borderRadius: theme.borderRadiusSm,
          border: Border.all(
            color: _hovered ? theme.borderStrong : theme.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              widget.attachment.icon,
              size: 13.5,
              color: theme.mutedForeground,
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
                          : Colors.transparent,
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
    required this.disableAnimations,
    required this.onSend,
    this.onStop,
  });

  final bool isStreaming;
  final bool canSend;
  final AnimationController pulseController;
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
    final duration = widget.disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 160);

    final Color bg;
    final Color fg;

    if (widget.isStreaming) {
      bg = theme.foreground;
      fg = theme.background;
    } else if (widget.canSend) {
      bg = _hovered ? theme.primary.withValues(alpha: 0.90) : theme.primary;
      fg = theme.primaryForeground;
    } else {
      bg = theme.surfaceElevated;
      fg = theme.mutedForeground.withValues(alpha: 0.55);
    }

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
          scale: _pressed ? 0.92 : 1.0,
          duration: duration,
          curve: Curves.easeOutCubic,
          child: AnimatedBuilder(
            animation: widget.pulseController,
            builder: (context, child) {
              final pulseAlpha = widget.isStreaming && !widget.disableAnimations
                  ? 0.22 * (1 - widget.pulseController.value)
                  : 0.0;
              return Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(theme.radiusSm + 2),
                  border: Border.all(
                    color: widget.canSend || widget.isStreaming
                        ? theme.border.withValues(alpha: 0.0)
                        : theme.border,
                  ),
                  boxShadow: pulseAlpha > 0
                      ? [
                          BoxShadow(
                            color: theme.foreground.withValues(alpha: pulseAlpha),
                            blurRadius: 10,
                            spreadRadius: 1.5,
                          ),
                        ]
                      : const [],
                ),
                alignment: Alignment.center,
                child: child,
              );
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
                        color: fg,
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    )
                  : Icon(
                      Icons.arrow_upward_rounded,
                      key: const ValueKey('send'),
                      size: 17,
                      color: fg,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
