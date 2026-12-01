import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Collapsible reasoning / chain-of-thought panel showing a live scanning
/// energy beam, living prism orb, and shimmering "Thinking..." header when
/// active, or a completed "Thought for 3.4s" header that expands to reveal a
/// glowing vertical neural gradient timeline of reasoning steps.
class AiThinkingBlock extends StatefulWidget {
  const AiThinkingBlock({
    super.key,
    required this.steps,
    this.isThinking = false,
    this.thinkingLabel = 'Thinking...',
    this.duration,
    this.durationLabel,
    this.initiallyExpanded = false,
    this.expanded,
    this.onExpandedChanged,
    this.summary,
  });

  final List<String> steps;
  final bool isThinking;
  final String thinkingLabel;
  final Duration? duration;
  final String? durationLabel;
  final bool initiallyExpanded;
  final bool? expanded;
  final ValueChanged<bool>? onExpandedChanged;
  final String? summary;

  @override
  State<AiThinkingBlock> createState() => _AiThinkingBlockState();
}

class _AiThinkingBlockState extends State<AiThinkingBlock>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _scanController;
  late bool _localExpanded;
  bool _hovered = false;
  bool _disableAnimations = false;

  bool get _isExpanded => widget.expanded ?? _localExpanded;

  @override
  void initState() {
    super.initState();
    _localExpanded = widget.initiallyExpanded;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _syncAnimations();
  }

  void _syncAnimations() {
    if (_disableAnimations || !widget.isThinking) {
      if (_pulseController.isAnimating || _pulseController.value != 0) {
        _pulseController.stop();
        _pulseController.value = 0;
      }
      if (_scanController.isAnimating || _scanController.value != 0) {
        _scanController.stop();
        _scanController.value = 0;
      }
      return;
    }

    if (!_pulseController.isAnimating) {
      _pulseController.repeat();
    }
    if (!_scanController.isAnimating) {
      _scanController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AiThinkingBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isThinking != widget.isThinking) {
      _syncAnimations();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _scanController.dispose();
    super.dispose();
  }

  void _toggle() {
    final next = !_isExpanded;
    if (widget.expanded == null) {
      setState(() => _localExpanded = next);
    }
    widget.onExpandedChanged?.call(next);
  }

  String _resolvedHeaderText() {
    if (widget.isThinking) return widget.thinkingLabel;
    if (widget.durationLabel != null) return widget.durationLabel!;
    if (widget.duration != null) {
      final seconds = widget.duration!.inMilliseconds / 1000.0;
      return 'Thought for ${seconds.toStringAsFixed(1)}s';
    }
    return 'Thought for 3.4s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations = _disableAnimations;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final radius = theme.borderRadiusMd;

    final cardSurface = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark
          ? (widget.isThinking ? 0.68 : 0.45)
          : (widget.isThinking ? 0.56 : 0.35),
    )!;

    final borderColor = widget.isThinking
        ? ai.cyan.withValues(alpha: theme.isDark ? 0.36 : 0.28)
        : (_hovered || _isExpanded
            ? Color.lerp(
                theme.borderStrong,
                ai.violet,
                theme.isDark ? 0.28 : 0.20,
              )!
            : theme.border);

    final headerHoverBg = Color.lerp(
      theme.surfaceHover,
      ai.cyan,
      theme.isDark ? 0.10 : 0.06,
    )!;

    final headerText = _resolvedHeaderText();

    Widget card = AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: cardSurface,
        borderRadius: radius,
        border: Border.all(color: borderColor),
        boxShadow: widget.isThinking
            ? [
                BoxShadow(
                  color: ai.cyan.withValues(
                    alpha: theme.isDark ? 0.18 : 0.11,
                  ),
                  blurRadius: 18,
                  spreadRadius: -3,
                  offset: const Offset(-2, 4),
                ),
                BoxShadow(
                  color: ai.violet.withValues(
                    alpha: theme.isDark ? 0.14 : 0.08,
                  ),
                  blurRadius: 18,
                  spreadRadius: -3,
                  offset: const Offset(2, 4),
                ),
              ]
            : const [],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.isThinking)
              SizedBox(
                height: 2,
                child: disableAnimations
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [ai.cyan, ai.violet, ai.emerald],
                          ),
                        ),
                      )
                    : AnimatedBuilder(
                        animation: _scanController,
                        builder: (context, _) {
                          return CustomPaint(
                            painter: AiScanLinePainter(
                              progress: _scanController.value,
                              colors: [ai.cyan, ai.violet, ai.emerald],
                            ),
                          );
                        },
                      ),
              ),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              child: GestureDetector(
                onTap: _toggle,
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: duration,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _hovered
                        ? headerHoverBg
                        : headerHoverBg.withValues(alpha: 0.0),
                  ),
                  child: Row(
                    children: [
                      _ThinkingStatusIndicator(
                        isThinking: widget.isThinking,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: widget.isThinking
                                  ? _ShimmeringThinkingLabel(
                                      text: headerText,
                                      controller: _scanController,
                                      disableAnimations: disableAnimations,
                                    )
                                  : Text(
                                      headerText,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: theme.mutedForeground,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: -0.1,
                                      ),
                                    ),
                            ),
                            if (widget.steps.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: widget.isThinking
                                      ? ai.cyan.withValues(
                                          alpha: theme.isDark ? 0.16 : 0.11,
                                        )
                                      : Color.lerp(
                                          theme.surfaceElevated,
                                          ai.surfaceTint,
                                          theme.isDark ? 0.5 : 0.4,
                                        ),
                                  borderRadius:
                                      BorderRadius.circular(theme.radiusSm),
                                  border: Border.all(
                                    color: widget.isThinking
                                        ? ai.cyan.withValues(
                                            alpha: theme.isDark ? 0.45 : 0.34,
                                          )
                                        : theme.border,
                                  ),
                                ),
                                child: Text(
                                  '${widget.steps.length} ${widget.steps.length == 1 ? 'step' : 'steps'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: widget.isThinking
                                        ? (theme.isDark
                                            ? ai.cyan
                                            : theme.foreground)
                                        : theme.mutedForeground,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      AnimatedRotation(
                        turns: _isExpanded ? 0.5 : 0.0,
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: widget.isThinking
                              ? ai.cyan
                              : theme.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ClipRect(
              child: AnimatedSize(
                duration: duration,
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: _isExpanded
                    ? Container(
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: widget.isThinking
                                  ? ai.cyan.withValues(
                                      alpha: theme.isDark ? 0.22 : 0.16,
                                    )
                                  : theme.border,
                            ),
                          ),
                        ),
                        padding: const EdgeInsets.fromLTRB(12, 11, 14, 13),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (widget.summary != null) ...[
                              Text(
                                widget.summary!,
                                style: TextStyle(
                                  color: theme.mutedForeground,
                                  fontSize: 12.5,
                                  height: 1.5,
                                ),
                              ),
                              if (widget.steps.isNotEmpty)
                                const SizedBox(height: 11),
                            ],
                            for (var i = 0; i < widget.steps.length; i++)
                              _ReasoningStepRow(
                                index: i + 1,
                                totalSteps: widget.steps.length,
                                text: widget.steps[i],
                                isLast: i == widget.steps.length - 1,
                                isActive: widget.isThinking &&
                                    i == widget.steps.length - 1,
                                pulseController: _pulseController,
                                disableAnimations: disableAnimations,
                              ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
    );

    if (widget.isThinking && !disableAnimations) {
      card = AnimatedBuilder(
        animation: _scanController,
        builder: (context, child) {
          return CustomPaint(
            foregroundPainter: AiNeuralBorderPainter(
              progress: _scanController.value,
              colors: ai.spectrum,
              radius: radius,
              strokeWidth: 1.25,
              intensity: theme.isDark ? 0.58 : 0.46,
            ),
            child: child,
          );
        },
        child: card,
      );
    }

    return card;
  }
}

class _ShimmeringThinkingLabel extends StatelessWidget {
  const _ShimmeringThinkingLabel({
    required this.text,
    required this.controller,
    required this.disableAnimations,
  });

  final String text;
  final AnimationController controller;
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    final baseStyle = TextStyle(
      color: theme.foreground,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
    );

    if (disableAnimations) {
      return Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: baseStyle.copyWith(
          color: theme.isDark ? ai.cyan : theme.foreground,
        ),
      );
    }

    final baseTone = theme.isDark
        ? theme.foreground.withValues(alpha: 0.55)
        : theme.foreground.withValues(alpha: 0.50);
    final highlightCore = theme.isDark ? Colors.white : ai.violet;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final slide = -1.6 + 3.2 * controller.value;
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(slide - 0.75, 0),
              end: Alignment(slide + 0.75, 0),
              colors: [
                baseTone,
                ai.cyan,
                highlightCore,
                ai.violet,
                baseTone,
              ],
              stops: const [0.0, 0.30, 0.50, 0.70, 1.0],
              tileMode: TileMode.clamp,
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: baseStyle,
      ),
    );
  }
}

class _ThinkingStatusIndicator extends StatelessWidget {
  const _ThinkingStatusIndicator({
    required this.isThinking,
  });

  final bool isThinking;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    if (isThinking) {
      return const AiPrismOrb(
        size: 22,
        active: true,
        speaking: true,
      );
    }

    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ai.cyan.withValues(alpha: theme.isDark ? 0.18 : 0.12),
            ai.violet.withValues(alpha: theme.isDark ? 0.14 : 0.09),
          ],
        ),
        border: Border.all(
          color: ai.cyan.withValues(alpha: theme.isDark ? 0.34 : 0.26),
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.psychology_outlined,
        size: 13.5,
        color: theme.isDark ? ai.cyan : theme.foreground,
      ),
    );
  }
}

class _ReasoningStepRow extends StatelessWidget {
  const _ReasoningStepRow({
    required this.index,
    required this.totalSteps,
    required this.text,
    required this.isLast,
    required this.isActive,
    required this.pulseController,
    required this.disableAnimations,
  });

  final int index;
  final int totalSteps;
  final String text;
  final bool isLast;
  final bool isActive;
  final AnimationController pulseController;
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    final progress = totalSteps <= 1 ? 0.0 : (index - 1) / (totalSteps - 1);
    final nextProgress =
        totalSteps <= 1 ? 1.0 : (index / (totalSteps - 1)).clamp(0.0, 1.0);
    final nodeColor = Color.lerp(ai.cyan, ai.violet, progress)!;
    final nextNodeColor = Color.lerp(ai.cyan, ai.violet, nextProgress)!;

    Widget node = Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            nodeColor.withValues(
              alpha: isActive
                  ? (theme.isDark ? 0.36 : 0.24)
                  : (theme.isDark ? 0.20 : 0.14),
            ),
            Color.lerp(nodeColor, ai.violet, 0.45)!.withValues(
              alpha: isActive
                  ? (theme.isDark ? 0.28 : 0.18)
                  : (theme.isDark ? 0.14 : 0.09),
            ),
          ],
        ),
        border: Border.all(
          color: nodeColor.withValues(
            alpha: isActive
                ? (theme.isDark ? 0.90 : 0.78)
                : (theme.isDark ? 0.52 : 0.42),
          ),
          width: isActive ? 1.4 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: nodeColor.withValues(
              alpha: isActive
                  ? (theme.isDark ? 0.45 : 0.28)
                  : (theme.isDark ? 0.18 : 0.10),
            ),
            blurRadius: isActive ? 10 : 6,
            spreadRadius: isActive ? 0.5 : -1,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        '$index',
        style: TextStyle(
          color: isActive
              ? (theme.isDark ? Colors.white : theme.foreground)
              : (theme.isDark ? nodeColor : theme.foreground),
          fontSize: 10,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );

    if (isActive && !disableAnimations) {
      node = SizedBox(
        width: 26,
        height: 26,
        child: AnimatedBuilder(
          animation: pulseController,
          builder: (context, child) {
            final wave = 0.5 + 0.5 * math.sin(pulseController.value * 2 * math.pi);
            final ringSize = 20.0 + 6.0 * wave;
            return Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: ringSize,
                  height: ringSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: nodeColor.withValues(
                        alpha: (theme.isDark ? 0.65 : 0.50) * (1.0 - wave * 0.7),
                      ),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: nodeColor.withValues(
                          alpha: (theme.isDark ? 0.30 : 0.18) * (1.0 - wave * 0.6),
                        ),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
                child!,
              ],
            );
          },
          child: node,
        ),
      );
    } else {
      node = SizedBox(
        width: 26,
        height: 24,
        child: Center(child: node),
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 26,
            child: Column(
              children: [
                node,
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            nodeColor.withValues(
                              alpha: theme.isDark ? 0.68 : 0.50,
                            ),
                            nextNodeColor.withValues(
                              alpha: theme.isDark ? 0.68 : 0.50,
                            ),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: nodeColor.withValues(
                              alpha: theme.isDark ? 0.28 : 0.16,
                            ),
                            blurRadius: 5,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 11, top: 3),
              child: Text(
                text,
                style: TextStyle(
                  color: isActive ? theme.foreground : theme.mutedForeground,
                  fontSize: 12.5,
                  fontWeight: isActive ? FontWeight.w500 : FontWeight.w400,
                  height: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
