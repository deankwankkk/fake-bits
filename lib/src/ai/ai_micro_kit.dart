import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

// ---------------------------------------------------------------------------
// 1. AiQuickRewriteBar — Floating Selection Toolbar with Shimmer & Preview
// ---------------------------------------------------------------------------

/// Descriptor for an inline rewrite action inside [AiQuickRewriteBar].
@immutable
class AiRewriteAction {
  const AiRewriteAction({
    required this.id,
    required this.label,
    required this.icon,
    this.accentColor,
    this.previewTransform,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color? accentColor;
  final String Function(String input)? previewTransform;

  static final List<AiRewriteAction> defaultActions = <AiRewriteAction>[
    AiRewriteAction(
      id: 'explain',
      label: 'Explain',
      icon: Icons.lightbulb_outline_rounded,
      previewTransform: (input) =>
          'Plain breakdown: This defines a reactive architecture focusing on minimal rebuild scopes and predictable state transitions.',
    ),
    AiRewriteAction(
      id: 'improve',
      label: 'Improve',
      icon: Icons.auto_fix_high_rounded,
      previewTransform: (input) =>
          'Architect a resilient, zero-jank Flutter state layer with fine-grained listener isolation and sub-millisecond rebuilds.',
    ),
    AiRewriteAction(
      id: 'shorter',
      label: 'Shorter',
      icon: Icons.compress_rounded,
      previewTransform: (input) =>
          'Resilient Flutter state layer with minimal rebuilds.',
    ),
    AiRewriteAction(
      id: 'translate',
      label: 'Translate',
      icon: Icons.translate_rounded,
      previewTransform: (input) =>
          '构建高韧性、极少重建的 Flutter 状态层。',
    ),
    AiRewriteAction(
      id: 'fix_code',
      label: 'Fix Code',
      icon: Icons.handyman_outlined,
      previewTransform: (input) =>
          'Added null-safe guard, disposed AnimationController in dispose(), and scoped rebuilds via AnimatedBuilder.',
    ),
  ];
}

/// Notion AI / Cursor-style floating selection toolbar with an animated neural
/// perimeter, quick rewrite action pills, shimmer processing state, and an
/// expandable preview result strip.
class AiQuickRewriteBar extends StatefulWidget {
  const AiQuickRewriteBar({
    super.key,
    this.actions,
    this.selectedText =
        'Build a resilient Flutter state layer with minimal rebuilds.',
    this.onActionSelected,
    this.onApply,
    this.onDismiss,
    this.processing,
    this.previewResult,
    this.processingDuration = const Duration(milliseconds: 850),
  });

  final List<AiRewriteAction>? actions;
  final String selectedText;
  final ValueChanged<AiRewriteAction>? onActionSelected;
  final ValueChanged<String>? onApply;
  final VoidCallback? onDismiss;

  /// Optional external override for the processing shimmer state.
  final bool? processing;

  /// Optional external override for the preview result text.
  final String? previewResult;
  final Duration processingDuration;

  @override
  State<AiQuickRewriteBar> createState() => _AiQuickRewriteBarState();
}

class _AiQuickRewriteBarState extends State<AiQuickRewriteBar>
    with TickerProviderStateMixin {
  late final AnimationController _borderCtrl;
  late final AnimationController _scanCtrl;

  AiRewriteAction? _activeAction;
  bool _internalProcessing = false;
  String? _internalPreview;
  bool _hovered = false;
  bool _copied = false;
  Timer? _processTimer;
  Timer? _copiedTimer;

  List<AiRewriteAction> get _resolvedActions =>
      widget.actions ?? AiRewriteAction.defaultActions;

  bool get _isProcessing => widget.processing ?? _internalProcessing;

  String? get _resolvedPreview => widget.previewResult ?? _internalPreview;

  @override
  void initState() {
    super.initState();
    _borderCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );
    _scanCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimations();
  }

  @override
  void didUpdateWidget(covariant AiQuickRewriteBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.processing != widget.processing) {
      _syncAnimations();
    }
  }

  void _syncAnimations() {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _borderCtrl.stop();
      _scanCtrl.stop();
      return;
    }
    if (!_borderCtrl.isAnimating) {
      _borderCtrl.repeat();
    }
    if (_isProcessing) {
      if (!_scanCtrl.isAnimating) _scanCtrl.repeat();
    } else {
      _scanCtrl.stop();
    }
  }

  @override
  void dispose() {
    _processTimer?.cancel();
    _copiedTimer?.cancel();
    _borderCtrl.dispose();
    _scanCtrl.dispose();
    super.dispose();
  }

  void _handleActionTap(AiRewriteAction action) {
    widget.onActionSelected?.call(action);
    _processTimer?.cancel();

    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final generated = action.previewTransform?.call(widget.selectedText) ??
        '${action.label} applied to selection: "${widget.selectedText}"';

    if (widget.processing != null || widget.previewResult != null) {
      setState(() => _activeAction = action);
      _syncAnimations();
      return;
    }

    if (reduce || widget.processingDuration == Duration.zero) {
      setState(() {
        _activeAction = action;
        _internalProcessing = false;
        _internalPreview = generated;
      });
      _syncAnimations();
      return;
    }

    setState(() {
      _activeAction = action;
      _internalProcessing = true;
      _internalPreview = null;
      _copied = false;
    });
    _syncAnimations();

    _processTimer = Timer(widget.processingDuration, () {
      if (!mounted) return;
      setState(() {
        _internalProcessing = false;
        _internalPreview = generated;
      });
      _syncAnimations();
    });
  }

  void _handleDiscard() {
    _processTimer?.cancel();
    setState(() {
      _activeAction = null;
      _internalProcessing = false;
      _internalPreview = null;
      _copied = false;
    });
    _syncAnimations();
    widget.onDismiss?.call();
  }

  Future<void> _handleCopyPreview(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    _copiedTimer?.cancel();
    setState(() => _copied = true);
    _copiedTimer = Timer(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final radius = theme.borderRadiusLg;
    final surfaceBg = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark ? 0.56 : 0.36,
    )!;
    final borderIntensity = _isProcessing
        ? 0.95
        : _hovered || _resolvedPreview != null
            ? 0.65
            : (theme.isDark ? 0.42 : 0.32);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedBuilder(
        animation: _borderCtrl,
        builder: (context, child) {
          return CustomPaint(
            foregroundPainter: AiNeuralBorderPainter(
              progress: _borderCtrl.value,
              colors: ai.spectrum,
              radius: radius,
              strokeWidth: _isProcessing ? 1.6 : 1.2,
              intensity: borderIntensity,
            ),
            child: child,
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: surfaceBg,
            borderRadius: radius,
            border: Border.all(
              color: theme.border.withValues(alpha: theme.isDark ? 0.65 : 0.8),
            ),
            boxShadow: [
              ...theme.floatingShadow,
              BoxShadow(
                color: ai.cyan.withValues(
                  alpha: _isProcessing
                      ? (theme.isDark ? 0.22 : 0.14)
                      : (theme.isDark ? 0.10 : 0.06),
                ),
                blurRadius: _isProcessing ? 22 : 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Toolbar Action Row
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      AiPrismOrb(
                        size: 20,
                        active: _isProcessing || _activeAction != null,
                        speaking: _isProcessing,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Wrap(
                          spacing: 5,
                          runSpacing: 5,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            for (final action in _resolvedActions)
                              _RewriteActionPill(
                                action: action,
                                selected: _activeAction?.id == action.id,
                                processing:
                                    _isProcessing && _activeAction?.id == action.id,
                                onTap: () => _handleActionTap(action),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Processing Shimmer or Preview Result Strip
                AnimatedSize(
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _isProcessing
                      ? _RewriteProcessingStrip(
                          actionLabel: _activeAction?.label ?? 'Rewriting',
                          scanAnimation: _scanCtrl,
                        )
                      : _resolvedPreview != null
                          ? _RewritePreviewStrip(
                              actionLabel: _activeAction?.label ?? 'Preview',
                              previewText: _resolvedPreview!,
                              copied: _copied,
                              onApply: () {
                                final text = _resolvedPreview!;
                                widget.onApply?.call(text);
                                _handleDiscard();
                              },
                              onCopy: () =>
                                  _handleCopyPreview(_resolvedPreview!),
                              onDiscard: _handleDiscard,
                            )
                          : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RewriteActionPill extends StatefulWidget {
  const _RewriteActionPill({
    required this.action,
    required this.selected,
    required this.processing,
    required this.onTap,
  });

  final AiRewriteAction action;
  final bool selected;
  final bool processing;
  final VoidCallback onTap;

  @override
  State<_RewriteActionPill> createState() => _RewriteActionPillState();
}

class _RewriteActionPillState extends State<_RewriteActionPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final accent = widget.action.accentColor ?? ai.cyan;

    final bg = widget.selected
        ? accent.withValues(alpha: theme.isDark ? 0.22 : 0.14)
        : _hovered
            ? theme.surfaceHover
            : theme.surfaceElevated.withValues(
                alpha: theme.isDark ? 0.65 : 0.85,
              );

    final border = widget.selected
        ? accent.withValues(alpha: theme.isDark ? 0.65 : 0.50)
        : _hovered
            ? theme.borderStrong
            : theme.border;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5.5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.action.icon,
                size: 13,
                color: widget.selected || _hovered
                    ? accent
                    : theme.mutedForeground,
              ),
              const SizedBox(width: 5),
              Text(
                widget.action.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: widget.selected
                      ? theme.foreground
                      : _hovered
                          ? theme.foreground
                          : theme.mutedForeground,
                  fontSize: 11.5,
                  fontWeight:
                      widget.selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RewriteProcessingStrip extends StatelessWidget {
  const _RewriteProcessingStrip({
    required this.actionLabel,
    required this.scanAnimation,
  });

  final String actionLabel;
  final Animation<double> scanAnimation;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    return Container(
      decoration: BoxDecoration(
        color: theme.surfaceElevated.withValues(
          alpha: theme.isDark ? 0.60 : 0.80,
        ),
        border: Border(
          top: BorderSide(color: theme.border.withValues(alpha: 0.85)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 2,
            child: AnimatedBuilder(
              animation: scanAnimation,
              builder: (context, _) {
                return CustomPaint(
                  painter: AiScanLinePainter(
                    progress: scanAnimation.value,
                    colors: [ai.cyan, ai.violet, ai.emerald],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 13,
                      color: ai.cyan,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Synthesizing "$actionLabel" rewrite...',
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
                const SizedBox(height: 8),
                AnimatedBuilder(
                  animation: scanAnimation,
                  builder: (context, _) {
                    final pulse =
                        0.45 + 0.35 * math.sin(scanAnimation.value * math.pi * 2);
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FractionallySizedBox(
                          widthFactor: 0.92,
                          child: Container(
                            height: 7,
                            decoration: BoxDecoration(
                              color: ai.cyan.withValues(
                                alpha: (theme.isDark ? 0.24 : 0.16) * pulse,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        FractionallySizedBox(
                          widthFactor: 0.64,
                          child: Container(
                            height: 7,
                            decoration: BoxDecoration(
                              color: ai.violet.withValues(
                                alpha: (theme.isDark ? 0.22 : 0.15) * pulse,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RewritePreviewStrip extends StatelessWidget {
  const _RewritePreviewStrip({
    required this.actionLabel,
    required this.previewText,
    required this.copied,
    required this.onApply,
    required this.onCopy,
    required this.onDiscard,
  });

  final String actionLabel;
  final String previewText;
  final bool copied;
  final VoidCallback onApply;
  final VoidCallback onCopy;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
      decoration: BoxDecoration(
        color: theme.surfaceElevated.withValues(
          alpha: theme.isDark ? 0.62 : 0.84,
        ),
        border: Border(
          top: BorderSide(color: theme.border.withValues(alpha: 0.85)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2),
                decoration: BoxDecoration(
                  color: ai.emerald.withValues(
                    alpha: theme.isDark ? 0.18 : 0.12,
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  actionLabel.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ai.emerald,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Neural suggestion ready',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.mutedForeground,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            previewText,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.foreground,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _MicroHudButton(
                label: 'Apply',
                icon: Icons.check_rounded,
                accent: ai.emerald,
                primary: true,
                onTap: onApply,
              ),
              _MicroHudButton(
                label: copied ? 'Copied' : 'Copy',
                icon: copied ? Icons.check_rounded : Icons.copy_rounded,
                accent: copied ? ai.emerald : theme.mutedForeground,
                primary: false,
                onTap: onCopy,
              ),
              _MicroHudButton(
                label: 'Discard',
                icon: Icons.close_rounded,
                accent: theme.mutedForeground,
                primary: false,
                onTap: onDiscard,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MicroHudButton extends StatefulWidget {
  const _MicroHudButton({
    required this.label,
    required this.icon,
    required this.accent,
    required this.primary,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final bool primary;
  final VoidCallback onTap;

  @override
  State<_MicroHudButton> createState() => _MicroHudButtonState();
}

class _MicroHudButtonState extends State<_MicroHudButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final bg = widget.primary
        ? widget.accent.withValues(alpha: _hovered ? 0.95 : 0.85)
        : _hovered
            ? theme.surfaceHover
            : theme.surface;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 130),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: theme.borderRadiusSm,
            border: Border.all(
              color: widget.primary
                  ? widget.accent.withValues(alpha: 0.0)
                  : theme.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.icon,
                size: 12.5,
                color: widget.primary ? Colors.white : widget.accent,
              ),
              const SizedBox(width: 4),
              Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: widget.primary ? Colors.white : theme.foreground,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. AiTokenSpeedMeter — Compact Neural Telemetry HUD Pill
// ---------------------------------------------------------------------------

/// Compact neural telemetry HUD pill showing live `tok/s` throughput,
/// `TTFT` (Time to First Token), animated micro spark-bars, and context fill
/// ratio (`18.4K / 128K`).
class AiTokenSpeedMeter extends StatefulWidget {
  const AiTokenSpeedMeter({
    super.key,
    this.tokensPerSecond = 86.4,
    this.ttftMs = 240,
    this.contextUsed = 18400,
    this.contextLimit = 128000,
    this.streaming = true,
    this.compact = false,
  });

  final double tokensPerSecond;
  final int ttftMs;
  final int contextUsed;
  final int contextLimit;
  final bool streaming;
  final bool compact;

  static String formatCompactCount(int value) {
    if (value >= 1000000) {
      final m = value / 1000000.0;
      return '${m.toStringAsFixed(m >= 10 ? 0 : 1)}M';
    }
    if (value >= 1000) {
      final k = value / 1000.0;
      return '${k.toStringAsFixed(k >= 100 ? 0 : 1)}K';
    }
    return '$value';
  }

  @override
  State<AiTokenSpeedMeter> createState() => _AiTokenSpeedMeterState();
}

class _AiTokenSpeedMeterState extends State<AiTokenSpeedMeter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sparkCtrl;

  @override
  void initState() {
    super.initState();
    _sparkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant AiTokenSpeedMeter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.streaming != widget.streaming) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.streaming && !reduce) {
      if (!_sparkCtrl.isAnimating) _sparkCtrl.repeat();
    } else {
      _sparkCtrl.stop();
    }
  }

  @override
  void dispose() {
    _sparkCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    final fillRatio = widget.contextLimit <= 0
        ? 0.0
        : (widget.contextUsed / widget.contextLimit).clamp(0.0, 1.0);
    final fillColor = fillRatio >= 0.90
        ? theme.destructive
        : fillRatio >= 0.72
            ? theme.warning
            : ai.cyan;

    final speedColor = widget.tokensPerSecond >= 60
        ? ai.emerald
        : widget.tokensPerSecond >= 25
            ? ai.cyan
            : theme.warning;

    final bg = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark ? 0.50 : 0.34,
    )!;
    final borderColor = Color.lerp(
      theme.border,
      widget.streaming ? ai.cyan : theme.borderStrong,
      theme.isDark ? 0.30 : 0.22,
    )!;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: widget.compact ? 10 : 12,
        vertical: widget.compact ? 6 : 7.5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
        boxShadow: widget.streaming
            ? [
                BoxShadow(
                  color: ai.cyan.withValues(alpha: theme.isDark ? 0.14 : 0.08),
                  blurRadius: 12,
                ),
              ]
            : const [],
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // Spark-bars + tok/s
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              RepaintBoundary(
                child: SizedBox(
                  width: 24,
                  height: 14,
                  child: AnimatedBuilder(
                    animation: _sparkCtrl,
                    builder: (context, _) {
                      return CustomPaint(
                        painter: _SparkBarsPainter(
                          phase: _sparkCtrl.value,
                          streaming: widget.streaming,
                          primary: speedColor,
                          secondary: ai.violet,
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                '${widget.tokensPerSecond.toStringAsFixed(1)} tok/s',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.foreground,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          _HudDivider(color: theme.borderStrong),
          // TTFT
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'TTFT ',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.mutedForeground,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${widget.ttftMs}ms',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: ai.cyan,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          if (!widget.compact) ...[
            _HudDivider(color: theme.borderStrong),
            // Context fill ratio + micro-bar
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 34,
                  height: 4.5,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(
                          color: theme.border.withValues(alpha: 0.85),
                        ),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: fillRatio,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [fillColor, ai.violet],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${AiTokenSpeedMeter.formatCompactCount(widget.contextUsed)} / ${AiTokenSpeedMeter.formatCompactCount(widget.contextLimit)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.mutedForeground,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HudDivider extends StatelessWidget {
  const _HudDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 12,
      color: color.withValues(alpha: 0.6),
    );
  }
}

class _SparkBarsPainter extends CustomPainter {
  const _SparkBarsPainter({
    required this.phase,
    required this.streaming,
    required this.primary,
    required this.secondary,
  });

  final double phase;
  final bool streaming;
  final Color primary;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    const count = 6;
    const gap = 1.6;
    final barW = (size.width - gap * (count - 1)) / count;
    final t = phase * math.pi * 2;

    for (int i = 0; i < count; i++) {
      final staticLevel = 0.35 + ((i * 37) % 10) * 0.055;
      final dynamicLevel = 0.25 +
          0.70 * (0.5 + 0.5 * math.sin(t * 1.5 + i * 0.95));
      final level = (streaming ? dynamicLevel : staticLevel).clamp(0.2, 1.0);
      final h = size.height * level;
      final left = i * (barW + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, size.height - h, barW, h),
        const Radius.circular(99),
      );
      final color = Color.lerp(primary, secondary, i / (count - 1))!;
      canvas.drawRRect(rect, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkBarsPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.streaming != streaming ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary;
}

// ---------------------------------------------------------------------------
// 3. AiConfidencePill — Groundedness / Hallucination-Check Pill & Breakdown
// ---------------------------------------------------------------------------

/// Single verification check displayed inside [AiConfidencePill]'s breakdown
/// drawer.
@immutable
class AiConfidenceCheck {
  const AiConfidenceCheck({
    required this.label,
    required this.passed,
    this.detail,
  });

  final String label;
  final bool passed;
  final String? detail;
}

/// Groundedness / hallucination-check pill featuring a radial score ring
/// (`CustomPainter`), semantic tier badge (`High` / `Medium` / `Caution`),
/// and click-to-toggle verification breakdown drawer.
class AiConfidencePill extends StatefulWidget {
  const AiConfidencePill({
    super.key,
    this.score = 0.94,
    this.label,
    this.checks,
    this.initiallyExpanded = false,
    this.onToggle,
  });

  /// Groundedness score from `0.0` to `1.0`.
  final double score;

  /// Optional explicit label; defaults to `'High'`, `'Medium'`, or `'Caution'`.
  final String? label;
  final List<AiConfidenceCheck>? checks;
  final bool initiallyExpanded;
  final ValueChanged<bool>? onToggle;

  @override
  State<AiConfidencePill> createState() => _AiConfidencePillState();
}

class _AiConfidencePillState extends State<AiConfidencePill> {
  late bool _expanded;
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  List<AiConfidenceCheck> get _resolvedChecks {
    if (widget.checks != null) return widget.checks!;
    final s = widget.score.clamp(0.0, 1.0);
    if (s >= 0.80) {
      return const [
        AiConfidenceCheck(
          label: 'Source citations verified',
          passed: true,
          detail: '3/3 claims matched workspace docs',
        ),
        AiConfidenceCheck(
          label: 'No contradictory statements',
          passed: true,
          detail: 'Cross-checked against active context',
        ),
        AiConfidenceCheck(
          label: 'API symbols validated',
          passed: true,
          detail: 'All referenced widgets exist in repo',
        ),
      ];
    }
    if (s >= 0.55) {
      return const [
        AiConfidenceCheck(
          label: 'Primary context matched',
          passed: true,
          detail: '2/3 statements grounded in files',
        ),
        AiConfidenceCheck(
          label: 'Unverified assumption detected',
          passed: false,
          detail: '1 external claim lacks direct citation',
        ),
      ];
    }
    return const [
      AiConfidenceCheck(
        label: 'Low citation coverage',
        passed: false,
        detail: 'Response relies on prior parametric memory',
      ),
      AiConfidenceCheck(
        label: 'Manual review recommended',
        passed: false,
        detail: 'Verify edge cases before applying',
      ),
    ];
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    widget.onToggle?.call(_expanded);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final clamped = widget.score.clamp(0.0, 1.0);
    final pct = (clamped * 100).round();

    final tierLabel = widget.label ??
        (clamped >= 0.80
            ? 'High'
            : clamped >= 0.55
                ? 'Medium'
                : 'Caution');

    final tierColor = clamped >= 0.80
        ? ai.emerald
        : clamped >= 0.55
            ? theme.warning
            : theme.destructive;

    final pillBg = _hovered || _expanded
        ? tierColor.withValues(alpha: theme.isDark ? 0.17 : 0.11)
        : Color.lerp(
            theme.surface,
            tierColor,
            theme.isDark ? 0.08 : 0.04,
          )!;

    final pillBorder = _expanded || _hovered
        ? tierColor.withValues(alpha: theme.isDark ? 0.62 : 0.48)
        : tierColor.withValues(alpha: theme.isDark ? 0.36 : 0.28);

    final checks = _resolvedChecks;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            onTap: _toggle,
            child: AnimatedContainer(
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: pillBg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: pillBorder),
                boxShadow: _expanded
                    ? [
                        BoxShadow(
                          color: tierColor.withValues(
                            alpha: theme.isDark ? 0.18 : 0.10,
                          ),
                          blurRadius: 12,
                        ),
                      ]
                    : const [],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CustomPaint(
                      painter: _ConfidenceRingPainter(
                        score: clamped,
                        trackColor: theme.border,
                        activeColor: tierColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    '$pct%',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.foreground,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: tierColor.withValues(
                        alpha: theme.isDark ? 0.20 : 0.14,
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      tierLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: tierColor,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0.0,
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 160),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: theme.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topLeft,
          child: !_expanded
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: theme.surface,
                        borderRadius: theme.borderRadiusMd,
                        border: Border.all(
                          color: tierColor.withValues(
                            alpha: theme.isDark ? 0.42 : 0.30,
                          ),
                        ),
                        boxShadow: theme.floatingShadow,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                size: 13.5,
                                color: tierColor,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Groundedness Breakdown',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: theme.foreground,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                '$pct / 100',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: tierColor,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 4,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ColoredBox(color: theme.border),
                                  FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: clamped,
                                    child: ColoredBox(color: tierColor),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 9),
                          for (int i = 0; i < checks.length; i++) ...[
                            if (i > 0) const SizedBox(height: 7),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 1),
                                  child: Icon(
                                    checks[i].passed
                                        ? Icons.check_circle_rounded
                                        : Icons.warning_amber_rounded,
                                    size: 14,
                                    color: checks[i].passed
                                        ? ai.emerald
                                        : theme.warning,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        checks[i].label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: theme.foreground,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      if (checks[i].detail != null) ...[
                                        const SizedBox(height: 1.5),
                                        Text(
                                          checks[i].detail!,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: theme.mutedForeground,
                                            fontSize: 10.5,
                                            height: 1.3,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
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

class _ConfidenceRingPainter extends CustomPainter {
  const _ConfidenceRingPainter({
    required this.score,
    required this.trackColor,
    required this.activeColor,
  });

  final double score;
  final Color trackColor;
  final Color activeColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 2.4;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - stroke) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..isAntiAlias = true,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * score.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );

    canvas.drawCircle(
      center,
      2.1,
      Paint()
        ..color = activeColor
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(covariant _ConfidenceRingPainter oldDelegate) =>
      oldDelegate.score != score ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.activeColor != activeColor;
}

// ---------------------------------------------------------------------------
// 4. AiSlashCommandPalette — Standalone Floating `/` Command HUD
// ---------------------------------------------------------------------------

/// Semantic category for an [AiSlashCommand] inside [AiSlashCommandPalette].
enum AiSlashCategory {
  generate('Generate'),
  analyze('Analyze'),
  agent('Agent'),
  refactor('Refactor');

  const AiSlashCategory(this.label);

  final String label;
}

/// Descriptor for a slash command entry inside [AiSlashCommandPalette].
@immutable
class AiSlashCommand {
  const AiSlashCommand({
    required this.command,
    required this.title,
    required this.description,
    required this.category,
    required this.icon,
    this.shortcut,
  });

  final String command;
  final String title;
  final String description;
  final AiSlashCategory category;
  final IconData icon;
  final String? shortcut;

  static const List<AiSlashCommand> defaultCommands = <AiSlashCommand>[
    AiSlashCommand(
      command: '/ui',
      title: 'Generate UI Component',
      description: 'Scaffold a theme-reactive Flutter widget from a prompt',
      category: AiSlashCategory.generate,
      icon: Icons.widgets_outlined,
      shortcut: '/ui',
    ),
    AiSlashCommand(
      command: '/fix',
      title: 'Fix Diagnostics & Bugs',
      description: 'Inspect analyzer errors and propose a minimal safe patch',
      category: AiSlashCategory.refactor,
      icon: Icons.build_circle_outlined,
      shortcut: '/fix',
    ),
    AiSlashCommand(
      command: '/doc',
      title: 'Write API Docs',
      description: 'Generate crisp Dartdoc comments and usage examples',
      category: AiSlashCategory.generate,
      icon: Icons.description_outlined,
      shortcut: '/doc',
    ),
    AiSlashCommand(
      command: '/explain',
      title: 'Explain Architecture',
      description: 'Trace control flow, state lifecycles, and performance notes',
      category: AiSlashCategory.analyze,
      icon: Icons.psychology_outlined,
      shortcut: '/exp',
    ),
    AiSlashCommand(
      command: '/plan',
      title: 'Autonomous Implementation Plan',
      description: 'Break feature goals into parallel agent steps & verification',
      category: AiSlashCategory.agent,
      icon: Icons.account_tree_outlined,
      shortcut: '/plan',
    ),
    AiSlashCommand(
      command: '/refactor',
      title: 'Extract & Optimize',
      description: 'Reduce rebuild scope and clean up duplicated widget trees',
      category: AiSlashCategory.refactor,
      icon: Icons.auto_fix_high_rounded,
      shortcut: '/ref',
    ),
  ];
}

/// Standalone floating `/` command HUD with instant search filtering, semantic
/// category badges (`Generate`, `Analyze`, `Agent`, `Refactor`), keyboard-style
/// shortcut hints, and luminous hover neural highlight.
class AiSlashCommandPalette extends StatefulWidget {
  const AiSlashCommandPalette({
    super.key,
    this.commands,
    this.onSelect,
    this.placeholder = 'Type /ui, /fix, /doc or search commands...',
    this.maxHeight = 270,
    this.showCategoryFilter = true,
  });

  final List<AiSlashCommand>? commands;
  final ValueChanged<AiSlashCommand>? onSelect;
  final String placeholder;
  final double maxHeight;
  final bool showCategoryFilter;

  @override
  State<AiSlashCommandPalette> createState() => _AiSlashCommandPaletteState();
}

class _AiSlashCommandPaletteState extends State<AiSlashCommandPalette> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final ValueNotifier<int> _activeIndex = ValueNotifier<int>(0);

  String _query = '';
  AiSlashCategory? _selectedCategory;
  Offset? _lastPointerGlobalPos;
  bool _isUserScrolling = false;

  List<AiSlashCommand> get _sourceCommands =>
      widget.commands ?? AiSlashCommand.defaultCommands;

  List<AiSlashCommand> get _filteredCommands {
    final q = _query.trim().toLowerCase();
    return _sourceCommands.where((cmd) {
      if (_selectedCategory != null && cmd.category != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      final normalized = q.startsWith('/') ? q.substring(1) : q;
      return cmd.command.toLowerCase().contains(q) ||
          cmd.command.toLowerCase().contains(normalized) ||
          cmd.title.toLowerCase().contains(normalized) ||
          cmd.description.toLowerCase().contains(normalized) ||
          cmd.category.label.toLowerCase().contains(normalized);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(_onQueryChanged);
  }

  void _onQueryChanged() {
    if (!mounted) return;
    _activeIndex.value = 0;
    setState(() {
      _query = _searchCtrl.text;
    });
  }

  @override
  void dispose() {
    _searchCtrl
      ..removeListener(_onQueryChanged)
      ..dispose();
    _searchFocus.dispose();
    _activeIndex.dispose();
    super.dispose();
  }

  Color _categoryAccent(
    AiSlashCategory category,
    BitsThemeData theme,
    AiNeuralColors ai,
  ) {
    return switch (category) {
      AiSlashCategory.generate => ai.cyan,
      AiSlashCategory.analyze => ai.violet,
      AiSlashCategory.agent => ai.emerald,
      AiSlashCategory.refactor => theme.warning,
    };
  }

  void _triggerSelect(AiSlashCommand cmd) {
    widget.onSelect?.call(cmd);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final matches = _filteredCommands;

    final bg = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark ? 0.52 : 0.34,
    )!;
    final border = Color.lerp(
      theme.border,
      ai.cyan,
      theme.isDark ? 0.24 : 0.18,
    )!;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: theme.borderRadiusLg,
        border: Border.all(color: border),
        boxShadow: [
          ...theme.floatingShadow,
          BoxShadow(
            color: ai.cyan.withValues(alpha: theme.isDark ? 0.10 : 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: theme.borderRadiusLg,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Search Input Header
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 9),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: ai.cyan.withValues(
                        alpha: theme.isDark ? 0.18 : 0.12,
                      ),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: ai.cyan.withValues(
                          alpha: theme.isDark ? 0.45 : 0.32,
                        ),
                      ),
                    ),
                    child: Text(
                      '/',
                      style: TextStyle(
                        color: ai.cyan,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      focusNode: _searchFocus,
                      onSubmitted: (_) {
                        if (matches.isNotEmpty) {
                          final idx = _activeIndex.value
                              .clamp(0, matches.length - 1);
                          _triggerSelect(matches[idx]);
                        }
                      },
                      style: TextStyle(
                        color: theme.foreground,
                        fontSize: 13,
                      ),
                      cursorColor: ai.cyan,
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 5),
                        hintText: widget.placeholder,
                        hintStyle: TextStyle(
                          color: theme.mutedForeground.withValues(alpha: 0.78),
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ),
                  if (_query.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () => _searchCtrl.clear(),
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: theme.mutedForeground,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // Optional Category Filter Strip
            if (widget.showCategoryFilter)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 9),
                child: Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    _SlashCategoryPill(
                      label: 'All',
                      selected: _selectedCategory == null,
                      accent: theme.primary,
                      onTap: () {
                        _activeIndex.value = 0;
                        setState(() => _selectedCategory = null);
                      },
                    ),
                    for (final category in AiSlashCategory.values)
                      _SlashCategoryPill(
                        label: category.label,
                        selected: _selectedCategory == category,
                        accent: _categoryAccent(category, theme, ai),
                        onTap: () {
                          _activeIndex.value = 0;
                          setState(() => _selectedCategory = category);
                        },
                      ),
                  ],
                ),
              ),
            Container(
              height: 1,
              color: theme.border.withValues(alpha: 0.85),
            ),
            // Command Results List
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: widget.maxHeight),
              child: matches.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 22,
                      ),
                      child: Text(
                        'No slash commands match "$_query"',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.mutedForeground,
                          fontSize: 12,
                        ),
                      ),
                    )
                  : RepaintBoundary(
                      child: NotificationListener<ScrollNotification>(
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
                            matches.length * 58.0 + 14.0,
                            widget.maxHeight,
                          ),
                          child: ListView.builder(
                            padding: const EdgeInsets.all(7),
                            itemCount: matches.length,
                            itemBuilder: (context, i) => _SlashCommandRow(
                              command: matches[i],
                              index: i,
                              activeIndexListenable: _activeIndex,
                              accent: _categoryAccent(
                                matches[i].category,
                                theme,
                                ai,
                              ),
                              onHover: (event) {
                                if (_isUserScrolling) return;
                                final prev = _lastPointerGlobalPos;
                                _lastPointerGlobalPos = event.position;
                                if (prev != null &&
                                    (event.position - prev).distanceSquared <
                                        2.25) {
                                  return;
                                }
                                if (_activeIndex.value != i) {
                                  _activeIndex.value = i;
                                }
                              },
                              onTap: () => _triggerSelect(matches[i]),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
            // Footer HUD hints
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: theme.surfaceElevated.withValues(
                  alpha: theme.isDark ? 0.55 : 0.72,
                ),
                border: Border(
                  top: BorderSide(color: theme.border.withValues(alpha: 0.85)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${matches.length} ${matches.length == 1 ? 'command' : 'commands'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.mutedForeground,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _KeycapHint(text: '↵'),
                  const SizedBox(width: 4),
                  Text(
                    'Run',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.mutedForeground,
                      fontSize: 10.5,
                    ),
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

class _SlashCategoryPill extends StatefulWidget {
  const _SlashCategoryPill({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  State<_SlashCategoryPill> createState() => _SlashCategoryPillState();
}

class _SlashCategoryPillState extends State<_SlashCategoryPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final bg = widget.selected
        ? widget.accent.withValues(alpha: theme.isDark ? 0.18 : 0.12)
        : _hovered
            ? theme.surfaceHover
            : theme.surfaceElevated.withValues(
                alpha: theme.isDark ? 0.65 : 0.85,
              );

    final border = widget.selected
        ? widget.accent.withValues(alpha: theme.isDark ? 0.58 : 0.45)
        : theme.border;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 135),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border),
          ),
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: widget.selected
                  ? theme.foreground
                  : theme.mutedForeground,
              fontSize: 10.5,
              fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _SlashCommandRow extends StatelessWidget {
  const _SlashCommandRow({
    required this.command,
    required this.index,
    required this.activeIndexListenable,
    required this.accent,
    required this.onHover,
    required this.onTap,
  });

  final AiSlashCommand command;
  final int index;
  final ValueNotifier<int> activeIndexListenable;
  final Color accent;
  final PointerHoverEventListener onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onHover: onHover,
      child: GestureDetector(
        onTap: onTap,
        child: ValueListenableBuilder<int>(
          valueListenable: activeIndexListenable,
          builder: (context, activeIdx, _) {
            final highlighted = activeIdx == index;
            final rowBg = highlighted
                ? accent.withValues(alpha: theme.isDark ? 0.14 : 0.09)
                : theme.surface.withValues(alpha: 0.0);

            final rowBorder = highlighted
                ? accent.withValues(alpha: theme.isDark ? 0.45 : 0.34)
                : theme.border.withValues(alpha: 0.0);

            return AnimatedContainer(
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 130),
              margin: const EdgeInsets.only(bottom: 3),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
              decoration: BoxDecoration(
                color: rowBg,
                borderRadius: theme.borderRadiusMd,
                border: Border.all(color: rowBorder),
              ),
              child: Row(
                children: [
                  // Luminous icon tile
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent.withValues(
                        alpha: highlighted
                            ? (theme.isDark ? 0.24 : 0.16)
                            : (theme.isDark ? 0.14 : 0.10),
                      ),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: accent.withValues(
                          alpha: theme.isDark ? 0.36 : 0.24,
                        ),
                      ),
                    ),
                    child: Icon(command.icon, size: 15, color: accent),
                  ),
                  const SizedBox(width: 9),
                  // Title & description
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                command.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: theme.foreground,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5.5,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(
                                  alpha: theme.isDark ? 0.16 : 0.10,
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                command.category.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          command.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.mutedForeground,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Shortcut keycap badge
                  _KeycapHint(
                    text: command.shortcut ?? command.command,
                    accent: highlighted ? accent : null,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _KeycapHint extends StatelessWidget {
  const _KeycapHint({
    required this.text,
    this.accent,
  });

  final String text;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: accent != null
            ? accent!.withValues(alpha: theme.isDark ? 0.18 : 0.12)
            : theme.surfaceElevated,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: accent != null
              ? accent!.withValues(alpha: theme.isDark ? 0.50 : 0.36)
              : theme.border,
        ),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: accent ?? theme.mutedForeground,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          fontFamily: 'monospace',
        ),
      ),
    );
  }
}
