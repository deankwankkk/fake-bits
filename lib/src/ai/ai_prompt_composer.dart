import 'dart:math' as math;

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

/// Descriptor for a quick slash command surfaced in the [AiPromptComposer]
/// spatial command HUD tray.
@immutable
class AiComposerSlashCommand {
  const AiComposerSlashCommand({
    required this.command,
    required this.label,
    this.description,
    this.promptTemplate,
    this.icon = Icons.bolt_rounded,
  });

  /// Slash command trigger string, e.g. `'/deep-research'`.
  final String command;

  /// Human-readable command title.
  final String label;

  /// Short subtitle describing what the command does.
  final String? description;

  /// Optional prompt text inserted into the composer when selected.
  /// Defaults to `'$command '` if omitted.
  final String? promptTemplate;

  final IconData icon;
}

const List<AiComposerSlashCommand> _kDefaultSlashCommands = [
  AiComposerSlashCommand(
    command: '/deep-research',
    label: 'Deep Research',
    description: 'Multi-source synthesis & citations',
    promptTemplate: '/deep-research ',
    icon: Icons.travel_explore_rounded,
  ),
  AiComposerSlashCommand(
    command: '/generate-ui',
    label: 'Generate UI',
    description: 'Spatial Flutter layout & motion',
    promptTemplate: '/generate-ui ',
    icon: Icons.auto_awesome_mosaic_rounded,
  ),
  AiComposerSlashCommand(
    command: '/refactor',
    label: 'Refactor',
    description: 'Clean architecture & performance',
    promptTemplate: '/refactor ',
    icon: Icons.architecture_rounded,
  ),
  AiComposerSlashCommand(
    command: '/explain',
    label: 'Explain',
    description: 'Step-by-step mental model',
    promptTemplate: '/explain ',
    icon: Icons.psychology_alt_outlined,
  ),
  AiComposerSlashCommand(
    command: '/verify',
    label: 'Verify',
    description: 'Audit edge cases & invariants',
    promptTemplate: '/verify ',
    icon: Icons.verified_outlined,
  ),
];

/// Spatial Dual-Deck AI Command Cockpit featuring a live Top Telemetry Ribbon
/// (living [AiPrismOrb], active neural mode readout, and dynamic token
/// estimator), an integrated live Slash-Command (`/`) HUD Tray, auto-growing
/// multiline input with Enter-to-send / Shift+Enter newline handling, animated
/// neural prism border, removable attachment chips, model selector slot,
/// luminous capability pills, and a glowing Send / Stop action trigger.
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
    this.slashCommands,
    this.onSlashCommandSelected,
    this.showSlashTrigger = true,
    this.showTelemetryRibbon = true,
    this.statusLabel,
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

  /// Optional custom slash commands displayed in the spatial `/` HUD tray.
  /// Defaults to built-in `/deep-research`, `/generate-ui`, `/refactor`,
  /// `/explain`, and `/verify` commands.
  final List<AiComposerSlashCommand>? slashCommands;

  /// Fired whenever the user picks a command from the `/` HUD tray.
  final ValueChanged<AiComposerSlashCommand>? onSlashCommandSelected;

  /// Whether to show the dedicated `/` command trigger button in the cockpit
  /// rail.
  final bool showSlashTrigger;

  /// Whether to display the compact Top Telemetry Ribbon above the input deck.
  final bool showTelemetryRibbon;

  /// Optional custom status text inside the Top Telemetry Ribbon.
  final String? statusLabel;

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
  bool _manualSlashOpen = false;
  bool _slashDismissedForCurrentInput = false;
  int _estimatedTokens = 0;
  String _slashQuery = '';
  AiComposerSlashCommand? _activeCommand;

  TextEditingController get _controller =>
      widget.controller ?? _internalController!;

  FocusNode get _focusNode => widget.focusNode ?? _internalFocusNode!;

  bool get _webSearchActive => widget.webSearchEnabled ?? _localWebSearch;
  bool get _reasoningActive => widget.reasoningEnabled ?? _localReasoning;
  bool get _isEnergized => _isFocused || widget.isStreaming || _isSlashTrayOpen;

  List<AiComposerSlashCommand> get _availableCommands =>
      widget.slashCommands ?? _kDefaultSlashCommands;

  bool get _isSlashPrefixActive {
    final text = _controller.text;
    if (!text.startsWith('/')) return false;
    final firstWhitespace = text.indexOf(RegExp(r'\s'));
    return firstWhitespace == -1;
  }

  bool get _isSlashTrayOpen =>
      widget.enabled &&
      _availableCommands.isNotEmpty &&
      (_manualSlashOpen ||
          (_isSlashPrefixActive && !_slashDismissedForCurrentInput));

  bool get _canSend =>
      widget.enabled &&
      !widget.isStreaming &&
      (_hasText || widget.attachments.isNotEmpty || _activeCommand != null);

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _internalController = TextEditingController();
    }
    if (widget.focusNode == null) {
      _internalFocusNode = FocusNode();
    }
    _syncTextDerivedState(notify: false);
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
      _syncTextDerivedState(notify: false);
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
    if (oldWidget.attachments.length != widget.attachments.length) {
      _estimatedTokens = _computeEstimatedTokens();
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

  int _computeEstimatedTokens() {
    final trimmed = _controller.text.trim();
    final textTokens = trimmed.isEmpty
        ? 0
        : math.max(1, (trimmed.length / 3.8).ceil());
    final attachmentTokens = widget.attachments.length * 128;
    final commandTokens = _activeCommand != null ? 8 : 0;
    return textTokens + attachmentTokens + commandTokens;
  }

  String _formatTokenCount(int tokens) {
    if (tokens >= 1000) {
      return '~${(tokens / 1000.0).toStringAsFixed(1)}k tok';
    }
    return '~$tokens tok';
  }

  void _syncTextDerivedState({bool notify = true}) {
    final raw = _controller.text;
    final nextHasText = raw.trim().isNotEmpty;
    final nextTokens = _computeEstimatedTokens();
    final nextQuery = _isSlashPrefixActive ? raw.substring(1).toLowerCase() : '';
    final nextDismissed = raw.startsWith('/') ? _slashDismissedForCurrentInput : false;

    final changed = nextHasText != _hasText ||
        nextTokens != _estimatedTokens ||
        nextQuery != _slashQuery ||
        nextDismissed != _slashDismissedForCurrentInput;

    _hasText = nextHasText;
    _estimatedTokens = nextTokens;
    _slashQuery = nextQuery;
    _slashDismissedForCurrentInput = nextDismissed;

    if (changed && notify && mounted) {
      setState(() {});
    }
  }

  void _onTextChanged() {
    _syncTextDerivedState(notify: true);
  }

  void _onFocusChanged() {
    if (_isFocused != _focusNode.hasFocus) {
      setState(() => _isFocused = _focusNode.hasFocus);
      _syncControllers();
    }
  }

  List<AiComposerSlashCommand> _filteredCommands() {
    final commands = _availableCommands;
    if (_slashQuery.isEmpty) return commands;
    final q = _slashQuery;
    return commands.where((cmd) {
      return cmd.command.toLowerCase().contains(q) ||
          cmd.label.toLowerCase().contains(q) ||
          (cmd.description?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  void _toggleSlashTray() {
    if (!widget.enabled) return;
    setState(() {
      if (_isSlashTrayOpen) {
        _manualSlashOpen = false;
        if (_isSlashPrefixActive) {
          _slashDismissedForCurrentInput = true;
        }
      } else {
        _manualSlashOpen = true;
        _slashDismissedForCurrentInput = false;
      }
    });
  }

  void _closeSlashTray() {
    setState(() {
      _manualSlashOpen = false;
      if (_isSlashPrefixActive) {
        _slashDismissedForCurrentInput = true;
      }
    });
  }

  void _selectSlashCommand(AiComposerSlashCommand command) {
    final template = command.promptTemplate ?? '${command.command} ';
    final current = _controller.text;
    String nextText;
    if (current.startsWith('/')) {
      final ws = current.indexOf(RegExp(r'\s'));
      final remainder = ws == -1 ? '' : current.substring(ws).trimLeft();
      nextText = remainder.isEmpty ? template : '$template$remainder';
    } else if (current.trim().isEmpty) {
      nextText = template;
    } else {
      nextText = '$template$current';
    }

    setState(() {
      _activeCommand = command;
      _manualSlashOpen = false;
      _slashDismissedForCurrentInput = true;
    });

    _controller.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: nextText.length),
    );
    _syncTextDerivedState(notify: true);
    widget.onSlashCommandSelected?.call(command);
    _focusNode.requestFocus();
  }

  void _clearActiveCommand() {
    if (_activeCommand == null) return;
    final cmdPrefix = _activeCommand!.command;
    final current = _controller.text;
    setState(() => _activeCommand = null);
    if (current.startsWith(cmdPrefix)) {
      final stripped = current.substring(cmdPrefix.length).trimLeft();
      _controller.value = TextEditingValue(
        text: stripped,
        selection: TextSelection.collapsed(offset: stripped.length),
      );
    }
    _syncTextDerivedState(notify: true);
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.escape && _isSlashTrayOpen) {
      _closeSlashTray();
      return KeyEventResult.handled;
    }

    final isEnter = event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter;
    if (!isEnter) return KeyEventResult.ignored;

    final isShift = HardwareKeyboard.instance.isShiftPressed;
    if (isShift) {
      return KeyEventResult.ignored;
    }
    if (_isSlashTrayOpen) {
      final filtered = _filteredCommands();
      if (filtered.isNotEmpty && _isSlashPrefixActive) {
        _selectSlashCommand(filtered.first);
        return KeyEventResult.handled;
      }
    }
    if (_canSend) {
      _submit();
    }
    return KeyEventResult.handled;
  }

  void _submit() {
    if (!_canSend) return;
    final raw = _controller.text.trim();
    final text = raw.isEmpty && _activeCommand != null
        ? _activeCommand!.command
        : raw;
    widget.onSend?.call(text);
    setState(() {
      _manualSlashOpen = false;
      _slashDismissedForCurrentInput = false;
      if (widget.controller == null) {
        _activeCommand = null;
      }
    });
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

  String _resolvedStatusText() {
    if (widget.statusLabel != null) return widget.statusLabel!;
    if (widget.isStreaming) return 'STREAMING LIVE';
    if (_reasoningActive && _webSearchActive) return 'DEEP WEB + REASONING';
    if (_reasoningActive) return 'REASONING ACTIVE';
    if (_webSearchActive) return 'LIVE WEB GROUNDING';
    if (_isSlashTrayOpen) return 'COMMAND PALETTE';
    return 'NEURAL READY';
  }

  Color _readableAccent(Color color, bool isDark) {
    if (isDark) return color;
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness(math.min(hsl.lightness, 0.38)).toColor();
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
      theme.isDark ? (energized ? 0.68 : 0.44) : (energized ? 0.56 : 0.30),
    )!;

    final deckSurface = Color.lerp(
      theme.surfaceElevated,
      ai.surfaceTint,
      theme.isDark ? 0.62 : 0.46,
    )!;

    final targetIntensity = energized ? 0.95 : 0.30;
    final borderStroke = energized ? 1.65 : 1.1;
    final filteredCommands = _filteredCommands();
    final statusAccent = widget.isStreaming
        ? ai.violet
        : (_reasoningActive ? ai.violet : ai.cyan);
    final readableStatusAccent = _readableAccent(statusAccent, theme.isDark);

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
                      blurRadius: 24,
                      spreadRadius: -2,
                      offset: const Offset(-4, 6),
                    ),
                    BoxShadow(
                      color: ai.violet.withValues(
                        alpha: theme.isDark ? 0.20 : 0.12,
                      ),
                      blurRadius: 26,
                      spreadRadius: -2,
                      offset: const Offset(4, 6),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: ai.glow.withValues(
                        alpha: theme.isDark ? 0.09 : 0.05,
                      ),
                      blurRadius: 16,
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
            // 1. Sleek neural energy status accent beam along top edge
            SizedBox(
              height: widget.isStreaming ? 2.2 : 1.5,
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
                                  ? (theme.isDark ? 0.78 : 0.62)
                                  : (theme.isDark ? 0.30 : 0.22),
                            ),
                            ai.violet.withValues(
                              alpha: energized
                                  ? (theme.isDark ? 0.78 : 0.62)
                                  : (theme.isDark ? 0.30 : 0.22),
                            ),
                            ai.emerald.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 0.32, 0.68, 1.0],
                        ),
                      ),
                    ),
            ),

            // 2. Top Telemetry Ribbon (Deck 1: Spatial HUD Header)
            if (widget.showTelemetryRibbon)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      deckSurface.withValues(alpha: theme.isDark ? 0.78 : 0.85),
                      cardSurface.withValues(alpha: theme.isDark ? 0.55 : 0.65),
                    ],
                  ),
                  border: Border(
                    bottom: BorderSide(
                      color: energized
                          ? ai.cyan.withValues(alpha: theme.isDark ? 0.22 : 0.16)
                          : theme.border.withValues(
                              alpha: theme.isDark ? 0.55 : 0.65,
                            ),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    AiPrismOrb(
                      size: 18,
                      active: energized,
                      speaking: widget.isStreaming,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 5.5,
                            height: 5.5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: energized
                                  ? statusAccent
                                  : ai.emerald.withValues(alpha: 0.85),
                              boxShadow: [
                                BoxShadow(
                                  color: (energized ? statusAccent : ai.emerald)
                                      .withValues(alpha: 0.75),
                                  blurRadius: 6,
                                  spreadRadius: 0.5,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              _resolvedStatusText(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: energized
                                    ? readableStatusAccent
                                    : theme.mutedForeground,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.75,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Live dynamic estimated token counter pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: _estimatedTokens > 0
                            ? ai.cyan.withValues(
                                alpha: theme.isDark ? 0.14 : 0.10,
                              )
                            : theme.surfaceElevated.withValues(
                                alpha: theme.isDark ? 0.7 : 0.9,
                              ),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _estimatedTokens > 0
                              ? ai.cyan.withValues(
                                  alpha: theme.isDark ? 0.36 : 0.28,
                                )
                              : theme.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.data_usage_rounded,
                            size: 10.5,
                            color: _estimatedTokens > 0
                                ? readableStatusAccent
                                : theme.mutedForeground,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatTokenCount(_estimatedTokens),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _estimatedTokens > 0
                                  ? theme.foreground
                                  : theme.mutedForeground,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // 3. Integrated Live Slash-Command (`/`) HUD Tray
            ClipRect(
              child: AnimatedSize(
                duration: duration,
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: _isSlashTrayOpen
                    ? _SlashCommandHudTray(
                        commands: filteredCommands,
                        query: _slashQuery,
                        onSelect: _selectSlashCommand,
                        onClose: _closeSlashTray,
                      )
                    : const SizedBox.shrink(),
              ),
            ),

            // 4. Active command badge & removable attachments strip
            if (_activeCommand != null || widget.attachments.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (_activeCommand != null)
                      _ActiveCommandBadge(
                        command: _activeCommand!,
                        enabled: widget.enabled,
                        onRemove: _clearActiveCommand,
                      ),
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

            // 5. Primary Input Deck
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 11, 14, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!widget.showTelemetryRibbon)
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

            // 6. Split Bottom Cockpit Rail (Deck 2)
            Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
              decoration: BoxDecoration(
                color: deckSurface.withValues(
                  alpha: theme.isDark ? 0.58 : 0.65,
                ),
                border: Border(
                  top: BorderSide(
                    color: energized
                        ? ai.violet.withValues(alpha: theme.isDark ? 0.20 : 0.14)
                        : theme.border.withValues(
                            alpha: theme.isDark ? 0.50 : 0.60,
                          ),
                  ),
                ),
              ),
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
                        if (widget.showSlashTrigger &&
                            _availableCommands.isNotEmpty)
                          _SlashTriggerButton(
                            active: _isSlashTrayOpen,
                            enabled: widget.enabled,
                            onTap: _toggleSlashTray,
                          ),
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

class _SlashCommandHudTray extends StatelessWidget {
  const _SlashCommandHudTray({
    required this.commands,
    required this.query,
    required this.onSelect,
    required this.onClose,
  });

  final List<AiComposerSlashCommand> commands;
  final String query;
  final ValueChanged<AiComposerSlashCommand> onSelect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    final trayBg = Color.lerp(
      theme.surfaceElevated,
      ai.surfaceTint,
      theme.isDark ? 0.72 : 0.62,
    )!;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(trayBg, ai.cyan, theme.isDark ? 0.08 : 0.05)!,
            trayBg,
            Color.lerp(trayBg, ai.violet, theme.isDark ? 0.08 : 0.04)!,
          ],
        ),
        border: Border(
          bottom: BorderSide(
            color: ai.cyan.withValues(alpha: theme.isDark ? 0.28 : 0.22),
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.terminal_rounded,
                size: 13,
                color: ai.cyan,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  query.isEmpty
                      ? 'SPATIAL SLASH COMMANDS'
                      : 'FILTERING "/$query"',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.mutedForeground,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.75,
                  ),
                ),
              ),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: onClose,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: theme.surface.withValues(
                        alpha: theme.isDark ? 0.55 : 0.80,
                      ),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: theme.border),
                    ),
                    child: Text(
                      'ESC',
                      style: TextStyle(
                        color: theme.mutedForeground,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (commands.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                'No matching slash commands',
                style: TextStyle(
                  color: theme.mutedForeground,
                  fontSize: 12,
                ),
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < commands.length; i++)
                  _SlashCommandTile(
                    command: commands[i],
                    accent: i.isEven ? ai.cyan : ai.violet,
                    onTap: () => onSelect(commands[i]),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _SlashCommandTile extends StatefulWidget {
  const _SlashCommandTile({
    required this.command,
    required this.accent,
    required this.onTap,
  });

  final AiComposerSlashCommand command;
  final Color accent;
  final VoidCallback onTap;

  @override
  State<_SlashCommandTile> createState() => _SlashCommandTileState();
}

class _SlashCommandTileState extends State<_SlashCommandTile> {
  bool _hovered = false;

  Color _readableAccent(Color color, bool isDark) {
    if (isDark) return color;
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness(math.min(hsl.lightness, 0.36)).toColor();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final readableAccent = _readableAccent(widget.accent, theme.isDark);

    final baseBg = theme.surface.withValues(alpha: theme.isDark ? 0.68 : 0.88);
    final hoverBg = Color.lerp(
      baseBg,
      widget.accent,
      theme.isDark ? 0.16 : 0.10,
    )!;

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
              : const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: _hovered ? hoverBg : baseBg,
            borderRadius: theme.borderRadiusSm,
            border: Border.all(
              color: _hovered
                  ? widget.accent.withValues(alpha: theme.isDark ? 0.65 : 0.50)
                  : theme.border,
            ),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: widget.accent.withValues(
                        alpha: theme.isDark ? 0.22 : 0.12,
                      ),
                      blurRadius: 10,
                      spreadRadius: -2,
                    ),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: widget.accent.withValues(
                    alpha: theme.isDark ? 0.18 : 0.12,
                  ),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: widget.accent.withValues(
                      alpha: theme.isDark ? 0.40 : 0.28,
                    ),
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  widget.command.icon,
                  size: 12.5,
                  color: readableAccent,
                ),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.command.command,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: readableAccent,
                            fontSize: 11,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            widget.command.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: theme.foreground,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (widget.command.description != null)
                      Text(
                        widget.command.description!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.mutedForeground,
                          fontSize: 10,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlashTriggerButton extends StatefulWidget {
  const _SlashTriggerButton({
    required this.active,
    required this.enabled,
    required this.onTap,
  });

  final bool active;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_SlashTriggerButton> createState() => _SlashTriggerButtonState();
}

class _SlashTriggerButtonState extends State<_SlashTriggerButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final activeHover = _hovered && widget.enabled;

    final Color bg;
    if (widget.active) {
      bg = ai.cyan.withValues(alpha: theme.isDark ? 0.24 : 0.16);
    } else if (activeHover) {
      bg = ai.cyan.withValues(alpha: theme.isDark ? 0.14 : 0.10);
    } else {
      bg = ai.cyan.withValues(alpha: 0.0);
    }

    return Tooltip(
      message: 'Slash commands (/)',
      child: MouseRegion(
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
            width: 28,
            height: 27,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: theme.borderRadiusSm,
              border: Border.all(
                color: widget.active
                    ? ai.cyan.withValues(alpha: theme.isDark ? 0.72 : 0.56)
                    : (activeHover
                        ? ai.cyan.withValues(alpha: theme.isDark ? 0.42 : 0.34)
                        : theme.border),
              ),
              boxShadow: widget.active
                  ? [
                      BoxShadow(
                        color: ai.cyan.withValues(
                          alpha: theme.isDark ? 0.28 : 0.16,
                        ),
                        blurRadius: 10,
                        spreadRadius: -1,
                      ),
                    ]
                  : const [],
            ),
            alignment: Alignment.center,
            child: Text(
              '/',
              style: TextStyle(
                color: widget.active
                    ? (theme.isDark ? ai.cyan : theme.foreground)
                    : (activeHover ? theme.foreground : theme.mutedForeground),
                fontSize: 13,
                fontFamily: 'monospace',
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveCommandBadge extends StatelessWidget {
  const _ActiveCommandBadge({
    required this.command,
    required this.enabled,
    required this.onRemove,
  });

  final AiComposerSlashCommand command;
  final bool enabled;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4.5, 6, 4.5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ai.cyan.withValues(alpha: theme.isDark ? 0.22 : 0.14),
            ai.violet.withValues(alpha: theme.isDark ? 0.18 : 0.11),
          ],
        ),
        borderRadius: theme.borderRadiusSm,
        border: Border.all(
          color: ai.cyan.withValues(alpha: theme.isDark ? 0.55 : 0.42),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            command.icon,
            size: 13,
            color: theme.isDark ? ai.cyan : theme.foreground,
          ),
          const SizedBox(width: 5),
          Text(
            command.command,
            style: TextStyle(
              color: theme.foreground,
              fontSize: 11.5,
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 4),
          MouseRegion(
            cursor: enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            child: GestureDetector(
              onTap: enabled ? onRemove : null,
              behavior: HitTestBehavior.opaque,
              child: Icon(
                Icons.close_rounded,
                size: 13,
                color: theme.mutedForeground,
              ),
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
