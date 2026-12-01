import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Visualization mode for the expanded body of [AiThinkingBlock].
enum AiThinkingViewMode {
  timeline,
  neuralMap,
}

/// Dual-View Neural Reasoning HUD panel featuring a live scanning energy beam,
/// living [AiPrismOrb], a 3-stage **Header Phase Ribbon** (`ANALYZING` →
/// `SYNTHESIZING` → `VERIFYING`), an interactive **Timeline vs Neural Map**
/// view switcher, structured glass **Thought Node Cards** in Timeline mode, and
/// a spatial Bezier branching thought-graph with animated energy pulses in
/// Neural Map mode.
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
    this.initialViewMode = AiThinkingViewMode.timeline,
    this.viewMode,
    this.onViewModeChanged,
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

  /// Initial view mode when [viewMode] is uncontrolled.
  final AiThinkingViewMode initialViewMode;

  /// Controlled view mode (`Timeline` vs `Neural Map`).
  final AiThinkingViewMode? viewMode;

  /// Fired whenever the user switches between Timeline and Neural Map.
  final ValueChanged<AiThinkingViewMode>? onViewModeChanged;

  @override
  State<AiThinkingBlock> createState() => _AiThinkingBlockState();
}

class _AiThinkingBlockState extends State<AiThinkingBlock>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _scanController;
  late bool _localExpanded;
  late AiThinkingViewMode _localViewMode;
  int? _selectedMapStepIndex;
  bool _hovered = false;
  bool _disableAnimations = false;

  bool get _isExpanded => widget.expanded ?? _localExpanded;
  AiThinkingViewMode get _activeViewMode => widget.viewMode ?? _localViewMode;

  @override
  void initState() {
    super.initState();
    _localExpanded = widget.initiallyExpanded;
    _localViewMode = widget.initialViewMode;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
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
    if (_selectedMapStepIndex != null &&
        _selectedMapStepIndex! >= widget.steps.length) {
      _selectedMapStepIndex = null;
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

  void _setViewMode(AiThinkingViewMode mode) {
    if (_activeViewMode == mode) return;
    if (widget.viewMode == null) {
      setState(() => _localViewMode = mode);
    }
    widget.onViewModeChanged?.call(mode);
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
        : const Duration(milliseconds: 220);
    final radius = theme.borderRadiusMd;

    final cardSurface = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark
          ? (widget.isThinking ? 0.70 : 0.46)
          : (widget.isThinking ? 0.56 : 0.35),
    )!;

    final borderColor = widget.isThinking
        ? ai.cyan.withValues(alpha: theme.isDark ? 0.38 : 0.30)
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
    final showViewSwitcher = _isExpanded && widget.steps.isNotEmpty;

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
            // Top energy scan line while thinking, or crisp emerald hairline when verified
            SizedBox(
              height: widget.isThinking ? 2.0 : 1.5,
              child: widget.isThinking
                  ? (disableAnimations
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
                        ))
                  : DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            ai.emerald.withValues(alpha: 0.0),
                            ai.emerald.withValues(
                              alpha: theme.isDark ? 0.55 : 0.42,
                            ),
                            ai.cyan.withValues(
                              alpha: theme.isDark ? 0.45 : 0.34,
                            ),
                            ai.cyan.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 0.3, 0.7, 1.0],
                        ),
                      ),
                    ),
            ),

            // Header + Live Phase Ribbon + View Switcher
            MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              child: GestureDetector(
                onTap: _toggle,
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: duration,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 9),
                  decoration: BoxDecoration(
                    color: _hovered
                        ? headerHoverBg
                        : headerHoverBg.withValues(alpha: 0.0),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          _ThinkingStatusIndicator(
                            isThinking: widget.isThinking,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Wrap(
                              spacing: 7,
                              runSpacing: 5,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                widget.isThinking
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
                                          color: theme.foreground,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: -0.1,
                                        ),
                                      ),
                                if (widget.steps.isNotEmpty)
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
                                                alpha:
                                                    theme.isDark ? 0.45 : 0.34,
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
                            ),
                          ),
                          if (showViewSwitcher) ...[
                            const SizedBox(width: 8),
                            Flexible(
                              flex: 0,
                              child: _ViewModeSegmentedPill(
                                activeMode: _activeViewMode,
                                onChanged: _setViewMode,
                              ),
                            ),
                          ],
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
                      const SizedBox(height: 8),
                      // Header Phase Ribbon: ANALYZING -> SYNTHESIZING -> VERIFYING
                      _HeaderPhaseRibbon(
                        isThinking: widget.isThinking,
                        scanController: _scanController,
                        disableAnimations: disableAnimations,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Expandable Dual-View Body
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
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 13),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (widget.summary != null) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Color.lerp(
                                    theme.surfaceElevated,
                                    ai.surfaceTint,
                                    theme.isDark ? 0.55 : 0.42,
                                  ),
                                  borderRadius: theme.borderRadiusSm,
                                  border: Border.all(
                                    color: ai.cyan.withValues(
                                      alpha: theme.isDark ? 0.24 : 0.18,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  widget.summary!,
                                  style: TextStyle(
                                    color: theme.mutedForeground,
                                    fontSize: 12.2,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                              if (widget.steps.isNotEmpty)
                                const SizedBox(height: 12),
                            ],
                            if (widget.steps.isNotEmpty)
                              AnimatedSwitcher(
                                duration: duration,
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                child: _activeViewMode ==
                                        AiThinkingViewMode.timeline
                                    ? _TimelineThoughtView(
                                        key: const ValueKey('timeline'),
                                        steps: widget.steps,
                                        isThinking: widget.isThinking,
                                        pulseController: _pulseController,
                                        disableAnimations: disableAnimations,
                                      )
                                    : _NeuralMapThoughtView(
                                        key: const ValueKey('neural-map'),
                                        steps: widget.steps,
                                        isThinking: widget.isThinking,
                                        scanController: _scanController,
                                        disableAnimations: disableAnimations,
                                        selectedIndex: _selectedMapStepIndex,
                                        onSelectStep: (idx) {
                                          setState(() {
                                            _selectedMapStepIndex =
                                                _selectedMapStepIndex == idx
                                                    ? null
                                                    : idx;
                                          });
                                        },
                                      ),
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

class _HeaderPhaseRibbon extends StatelessWidget {
  const _HeaderPhaseRibbon({
    required this.isThinking,
    required this.scanController,
    required this.disableAnimations,
  });

  final bool isThinking;
  final AnimationController scanController;
  final bool disableAnimations;

  static const _phases = ['ANALYZING', 'SYNTHESIZING', 'VERIFYING'];

  Color _readable(Color c, bool isDark) {
    if (isDark) return c;
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness(math.min(hsl.lightness, 0.36)).toColor();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    return AnimatedBuilder(
      animation: scanController,
      builder: (context, _) {
        final t = disableAnimations ? 0.35 : scanController.value;
        final activePhase = isThinking ? (t * 3.0).floor().clamp(0, 2) : 3;
        final phasePulse = isThinking && !disableAnimations
            ? 0.5 + 0.5 * math.sin((t * 3.0 - activePhase) * math.pi * 2.0)
            : 1.0;

        return Wrap(
          spacing: 5,
          runSpacing: 5,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (var i = 0; i < _phases.length; i++) ...[
              _buildPhaseChip(
                theme: theme,
                ai: ai,
                label: _phases[i],
                index: i,
                activePhase: activePhase,
                pulse: phasePulse,
              ),
              if (i < _phases.length - 1)
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 11,
                  color: !isThinking
                      ? ai.emerald.withValues(alpha: theme.isDark ? 0.72 : 0.60)
                      : (i < activePhase
                          ? ai.cyan.withValues(alpha: 0.75)
                          : theme.mutedForeground.withValues(alpha: 0.42)),
                ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildPhaseChip({
    required BitsThemeData theme,
    required AiNeuralColors ai,
    required String label,
    required int index,
    required int activePhase,
    required double pulse,
  }) {
    final isVerified = !isThinking;
    final isCurrent = isThinking && index == activePhase;
    final isPassed = isThinking && index < activePhase;

    final Color accent;
    if (isVerified) {
      accent = ai.emerald;
    } else if (isCurrent) {
      accent = index == 1 ? ai.violet : ai.cyan;
    } else if (isPassed) {
      accent = ai.cyan;
    } else {
      accent = theme.mutedForeground;
    }

    final readableAccent = _readable(accent, theme.isDark);
    final highlighted = isVerified || isCurrent || isPassed;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2.5),
      decoration: BoxDecoration(
        color: isVerified
            ? ai.emerald.withValues(alpha: theme.isDark ? 0.14 : 0.10)
            : (isCurrent
                ? accent.withValues(
                    alpha: (theme.isDark ? 0.18 : 0.12) + 0.08 * pulse,
                  )
                : (isPassed
                    ? ai.cyan.withValues(alpha: theme.isDark ? 0.10 : 0.07)
                    : theme.surfaceElevated.withValues(
                        alpha: theme.isDark ? 0.55 : 0.75,
                      ))),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isVerified
              ? ai.emerald.withValues(alpha: theme.isDark ? 0.44 : 0.34)
              : (isCurrent
                  ? accent.withValues(
                      alpha: (theme.isDark ? 0.55 : 0.42) + 0.25 * pulse,
                    )
                  : (isPassed
                      ? ai.cyan.withValues(alpha: theme.isDark ? 0.30 : 0.22)
                      : theme.border)),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isVerified)
            Icon(
              Icons.check_circle_rounded,
              size: 10,
              color: readableAccent,
            )
          else
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: highlighted
                    ? accent
                    : theme.mutedForeground.withValues(alpha: 0.45),
                boxShadow: isCurrent
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.55 + 0.35 * pulse),
                          blurRadius: 5,
                          spreadRadius: 0.5,
                        ),
                      ]
                    : const [],
              ),
            ),
          const SizedBox(width: 4.5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: highlighted ? readableAccent : theme.mutedForeground,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.65,
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewModeSegmentedPill extends StatelessWidget {
  const _ViewModeSegmentedPill({
    required this.activeMode,
    required this.onChanged,
  });

  final AiThinkingViewMode activeMode;
  final ValueChanged<AiThinkingViewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    return GestureDetector(
      // Prevent taps on the segmented pill from collapsing the outer header
      onTap: () {},
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          color: Color.lerp(
            theme.surfaceElevated,
            ai.surfaceTint,
            theme.isDark ? 0.65 : 0.50,
          ),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: ai.cyan.withValues(alpha: theme.isDark ? 0.28 : 0.22),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SegmentPillOption(
                icon: Icons.view_stream_rounded,
                label: 'Timeline',
                selected: activeMode == AiThinkingViewMode.timeline,
                onTap: () => onChanged(AiThinkingViewMode.timeline),
              ),
              const SizedBox(width: 2),
              _SegmentPillOption(
                icon: Icons.hub_outlined,
                label: 'Neural Map',
                selected: activeMode == AiThinkingViewMode.neuralMap,
                onTap: () => onChanged(AiThinkingViewMode.neuralMap),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentPillOption extends StatelessWidget {
  const _SegmentPillOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final activeBg = Color.lerp(
      theme.surface,
      ai.cyan,
      theme.isDark ? 0.22 : 0.14,
    )!;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: selected ? activeBg : activeBg.withValues(alpha: 0.0),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? ai.cyan.withValues(alpha: theme.isDark ? 0.55 : 0.42)
                  : ai.cyan.withValues(alpha: 0.0),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 11.5,
                color: selected
                    ? (theme.isDark ? ai.cyan : theme.foreground)
                    : theme.mutedForeground,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? theme.foreground : theme.mutedForeground,
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimelineThoughtView extends StatelessWidget {
  const _TimelineThoughtView({
    super.key,
    required this.steps,
    required this.isThinking,
    required this.pulseController,
    required this.disableAnimations,
  });

  final List<String> steps;
  final bool isThinking;
  final AnimationController pulseController;
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < steps.length; i++)
          _ThoughtNodeCardRow(
            index: i + 1,
            totalSteps: steps.length,
            text: steps[i],
            isLast: i == steps.length - 1,
            isActive: isThinking && i == steps.length - 1,
            isCompleted: !isThinking || i < steps.length - 1,
            pulseController: pulseController,
            disableAnimations: disableAnimations,
          ),
      ],
    );
  }
}

class _ThoughtNodeCardRow extends StatelessWidget {
  const _ThoughtNodeCardRow({
    required this.index,
    required this.totalSteps,
    required this.text,
    required this.isLast,
    required this.isActive,
    required this.isCompleted,
    required this.pulseController,
    required this.disableAnimations,
  });

  final int index;
  final int totalSteps;
  final String text;
  final bool isLast;
  final bool isActive;
  final bool isCompleted;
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
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            nodeColor.withValues(
              alpha: isActive
                  ? (theme.isDark ? 0.38 : 0.26)
                  : (theme.isDark ? 0.22 : 0.14),
            ),
            Color.lerp(nodeColor, ai.violet, 0.45)!.withValues(
              alpha: isActive
                  ? (theme.isDark ? 0.30 : 0.20)
                  : (theme.isDark ? 0.14 : 0.09),
            ),
          ],
        ),
        border: Border.all(
          color: nodeColor.withValues(
            alpha: isActive
                ? (theme.isDark ? 0.92 : 0.80)
                : (theme.isDark ? 0.54 : 0.44),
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
        index.toString().padLeft(2, '0'),
        style: TextStyle(
          color: isActive
              ? (theme.isDark ? Colors.white : theme.foreground)
              : (theme.isDark ? nodeColor : theme.foreground),
          fontSize: 9,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );

    if (isActive && !disableAnimations) {
      node = SizedBox(
        width: 28,
        height: 28,
        child: AnimatedBuilder(
          animation: pulseController,
          builder: (context, child) {
            final wave =
                0.5 + 0.5 * math.sin(pulseController.value * 2 * math.pi);
            final ringSize = 22.0 + 6.0 * wave;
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
                        alpha:
                            (theme.isDark ? 0.65 : 0.50) * (1.0 - wave * 0.7),
                      ),
                      width: 1.5,
                    ),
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
        width: 28,
        height: 28,
        child: Center(child: node),
      );
    }

    final nodeCardBg = Color.lerp(
      theme.surfaceElevated,
      ai.surfaceTint,
      theme.isDark ? (isActive ? 0.72 : 0.48) : (isActive ? 0.60 : 0.36),
    )!;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: node,
                ),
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
                              alpha: theme.isDark ? 0.72 : 0.52,
                            ),
                            nextNodeColor.withValues(
                              alpha: theme.isDark ? 0.72 : 0.52,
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
          const SizedBox(width: 9),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
              child: Container(
                padding: const EdgeInsets.fromLTRB(11, 8, 11, 8.5),
                decoration: BoxDecoration(
                  color: nodeCardBg.withValues(alpha: theme.isDark ? 0.72 : 0.88),
                  borderRadius: theme.borderRadiusSm,
                  border: Border.all(
                    color: isActive
                        ? nodeColor.withValues(
                            alpha: theme.isDark ? 0.52 : 0.40,
                          )
                        : theme.border.withValues(
                            alpha: theme.isDark ? 0.65 : 0.75,
                          ),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 2.5,
                      height: 16,
                      margin: const EdgeInsets.only(top: 2, right: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: isActive
                            ? nodeColor
                            : (isCompleted
                                ? ai.emerald.withValues(alpha: 0.75)
                                : nodeColor.withValues(alpha: 0.55)),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        text,
                        style: TextStyle(
                          color: isActive
                              ? theme.foreground
                              : theme.foreground.withValues(alpha: 0.84),
                          fontSize: 12.5,
                          fontWeight:
                              isActive ? FontWeight.w500 : FontWeight.w400,
                          height: 1.48,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NeuralMapThoughtView extends StatelessWidget {
  const _NeuralMapThoughtView({
    super.key,
    required this.steps,
    required this.isThinking,
    required this.scanController,
    required this.disableAnimations,
    required this.selectedIndex,
    required this.onSelectStep,
  });

  final List<String> steps;
  final bool isThinking;
  final AnimationController scanController;
  final bool disableAnimations;
  final int? selectedIndex;
  final ValueChanged<int> onSelectStep;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 380.0;
        final chipMaxWidth = math.max(
          110.0,
          math.min(186.0, width * 0.45),
        );

        const rootY = 26.0;
        const stepStartY = 86.0;
        const stepRowGap = 54.0;
        final rootPos = Offset(width / 2, rootY);

        final stepCenters = <Offset>[];
        for (var i = 0; i < steps.length; i++) {
          final isEven = i.isEven;
          final double cx;
          if (steps.length == 1) {
            cx = width / 2;
          } else {
            final laneOffset = math.min(width * 0.24, (width - chipMaxWidth) / 2);
            cx = isEven ? (width / 2 - laneOffset) : (width / 2 + laneOffset);
          }
          final cy = stepStartY + i * stepRowGap;
          stepCenters.add(Offset(cx, cy));
        }

        final synthesisY = stepStartY + steps.length * stepRowGap + 12.0;
        final synthesisPos = Offset(width / 2, synthesisY);
        final canvasHeight = synthesisY + 34.0;

        final canvasBg = Color.lerp(
          theme.surfaceElevated,
          ai.surfaceTint,
          theme.isDark ? 0.78 : 0.62,
        )!;

        final inspectedIdx = selectedIndex ??
            (isThinking ? steps.length - 1 : null);

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              decoration: BoxDecoration(
                color: canvasBg.withValues(alpha: theme.isDark ? 0.65 : 0.85),
                borderRadius: theme.borderRadiusSm,
                border: Border.all(
                  color: ai.cyan.withValues(alpha: theme.isDark ? 0.24 : 0.18),
                ),
              ),
              child: ClipRRect(
                borderRadius: theme.borderRadiusSm,
                child: SizedBox(
                  width: width,
                  height: canvasHeight,
                  child: Stack(
                    children: [
                      // Curved Bezier neural pathways + traveling energy pulses
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: scanController,
                          builder: (context, _) {
                            return CustomPaint(
                              painter: _NeuralThoughtGraphPainter(
                                root: rootPos,
                                stepCenters: stepCenters,
                                synthesis: synthesisPos,
                                ai: ai,
                                isDark: theme.isDark,
                                isThinking: isThinking,
                                progress: disableAnimations
                                    ? 0.45
                                    : scanController.value,
                                selectedIndex: selectedIndex,
                              ),
                            );
                          },
                        ),
                      ),

                      // Root prompt node chip
                      Positioned(
                        left: (rootPos.dx - 64).clamp(6.0, math.max(6.0, width - 134)),
                        top: rootPos.dy - 14,
                        child: Container(
                          width: 128,
                          height: 28,
                          padding: const EdgeInsets.symmetric(horizontal: 9),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                ai.cyan.withValues(
                                  alpha: theme.isDark ? 0.26 : 0.16,
                                ),
                                ai.violet.withValues(
                                  alpha: theme.isDark ? 0.24 : 0.14,
                                ),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: ai.cyan.withValues(
                                alpha: theme.isDark ? 0.62 : 0.48,
                              ),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: ai.cyan.withValues(
                                  alpha: theme.isDark ? 0.24 : 0.12,
                                ),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 11.5,
                                color: theme.isDark ? ai.cyan : theme.foreground,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'PROMPT ROOT',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: theme.foreground,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.65,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Staggered spatial thought-step chips
                      for (var i = 0; i < steps.length; i++)
                        Positioned(
                          left: (stepCenters[i].dx - chipMaxWidth / 2)
                              .clamp(8.0, math.max(8.0, width - chipMaxWidth - 8)),
                          top: stepCenters[i].dy - 17,
                          width: chipMaxWidth,
                          height: 34,
                          child: _SpatialThoughtChip(
                            index: i + 1,
                            total: steps.length,
                            text: steps[i],
                            isActive: isThinking && i == steps.length - 1,
                            isSelected: selectedIndex == i,
                            onTap: () => onSelectStep(i),
                          ),
                        ),

                      // Convergence synthesis node at bottom-center
                      Positioned(
                        left: (synthesisPos.dx - 66)
                            .clamp(6.0, math.max(6.0, width - 138)),
                        top: synthesisPos.dy - 13,
                        child: Container(
                          width: 132,
                          height: 26,
                          padding: const EdgeInsets.symmetric(horizontal: 9),
                          decoration: BoxDecoration(
                            color: !isThinking
                                ? ai.emerald.withValues(
                                    alpha: theme.isDark ? 0.20 : 0.13,
                                  )
                                : ai.violet.withValues(
                                    alpha: theme.isDark ? 0.18 : 0.12,
                                  ),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: (!isThinking ? ai.emerald : ai.violet)
                                  .withValues(
                                alpha: theme.isDark ? 0.58 : 0.44,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isThinking
                                    ? Icons.blur_on_rounded
                                    : Icons.verified_rounded,
                                size: 11.5,
                                color: isThinking ? ai.violet : ai.emerald,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  isThinking ? 'CONVERGING' : 'VERIFIED OUTPUT',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: theme.foreground,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.55,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Selected / active node inspector bar below the spatial graph
            if (inspectedIdx != null && inspectedIdx < steps.length) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: theme.surface.withValues(alpha: theme.isDark ? 0.72 : 0.90),
                  borderRadius: theme.borderRadiusSm,
                  border: Border.all(
                    color: ai.violet.withValues(alpha: theme.isDark ? 0.34 : 0.24),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NODE ${(inspectedIdx + 1).toString().padLeft(2, '0')}',
                      style: TextStyle(
                        color: theme.isDark ? ai.cyan : theme.foreground,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        steps[inspectedIdx],
                        style: TextStyle(
                          color: theme.foreground,
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _SpatialThoughtChip extends StatefulWidget {
  const _SpatialThoughtChip({
    required this.index,
    required this.total,
    required this.text,
    required this.isActive,
    required this.isSelected,
    required this.onTap,
  });

  final int index;
  final int total;
  final String text;
  final bool isActive;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_SpatialThoughtChip> createState() => _SpatialThoughtChipState();
}

class _SpatialThoughtChipState extends State<_SpatialThoughtChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final t = widget.total <= 1 ? 0.0 : (widget.index - 1) / (widget.total - 1);
    final accent = Color.lerp(ai.cyan, ai.violet, t)!;
    final highlighted = widget.isActive || widget.isSelected || _hovered;

    final baseBg = theme.surface.withValues(alpha: theme.isDark ? 0.88 : 0.96);
    final activeBg = Color.lerp(
      baseBg,
      accent,
      theme.isDark ? 0.18 : 0.12,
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
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: highlighted ? activeBg : baseBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: highlighted
                  ? accent.withValues(alpha: theme.isDark ? 0.75 : 0.58)
                  : accent.withValues(alpha: theme.isDark ? 0.30 : 0.24),
              width: widget.isActive || widget.isSelected ? 1.3 : 1.0,
            ),
            boxShadow: highlighted
                ? [
                    BoxShadow(
                      color: accent.withValues(
                        alpha: theme.isDark ? 0.28 : 0.14,
                      ),
                      blurRadius: 10,
                      spreadRadius: -1,
                    ),
                  ]
                : const [],
          ),
          child: Row(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: theme.isDark ? 0.24 : 0.16),
                  border: Border.all(
                    color: accent.withValues(alpha: theme.isDark ? 0.65 : 0.50),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${widget.index}',
                  style: TextStyle(
                    color: theme.isDark ? accent : theme.foreground,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  widget.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.foreground,
                    fontSize: 11,
                    fontWeight: highlighted ? FontWeight.w600 : FontWeight.w500,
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

class _NeuralThoughtGraphPainter extends CustomPainter {
  const _NeuralThoughtGraphPainter({
    required this.root,
    required this.stepCenters,
    required this.synthesis,
    required this.ai,
    required this.isDark,
    required this.isThinking,
    required this.progress,
    required this.selectedIndex,
  });

  final Offset root;
  final List<Offset> stepCenters;
  final Offset synthesis;
  final AiNeuralColors ai;
  final bool isDark;
  final bool isThinking;
  final double progress;
  final int? selectedIndex;

  Offset _evalCubic(Offset p0, Offset p1, Offset p2, Offset p3, double t) {
    final u = 1.0 - t;
    final tt = t * t;
    final uu = u * u;
    final uuu = uu * u;
    final ttt = tt * t;
    return Offset(
      uuu * p0.dx + 3 * uu * t * p1.dx + 3 * u * tt * p2.dx + ttt * p3.dx,
      uuu * p0.dy + 3 * uu * t * p1.dy + 3 * u * tt * p2.dy + ttt * p3.dy,
    );
  }

  void _drawCurveAndPulse({
    required Canvas canvas,
    required Offset start,
    required Offset end,
    required Color startColor,
    required Color endColor,
    required double phaseOffset,
    required bool emphasized,
  }) {
    final dy = (end.dy - start.dy) * 0.52;
    final cp1 = Offset(start.dx, start.dy + dy);
    final cp2 = Offset(end.dx, end.dy - dy);

    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, end.dx, end.dy);

    final rect = Rect.fromPoints(start, end).inflate(12);
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = emphasized ? 2.0 : 1.35
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          startColor.withValues(
            alpha: emphasized
                ? (isDark ? 0.85 : 0.70)
                : (isDark ? 0.44 : 0.34),
          ),
          endColor.withValues(
            alpha: emphasized
                ? (isDark ? 0.85 : 0.70)
                : (isDark ? 0.44 : 0.34),
          ),
        ],
      ).createShader(rect);

    canvas.drawPath(path, strokePaint);

    if (isThinking) {
      final t = (progress + phaseOffset) % 1.0;
      final pt = _evalCubic(start, cp1, cp2, end, t);
      final pulseColor = Color.lerp(startColor, endColor, t)!;

      // Ambient comet halo
      canvas.drawCircle(
        pt,
        6.5,
        Paint()
          ..color = pulseColor.withValues(alpha: isDark ? 0.38 : 0.26)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
      );
      // Bright energy core
      canvas.drawCircle(
        pt,
        2.6,
        Paint()..color = isDark ? Colors.white : pulseColor,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // Subtle spatial dot-matrix background
    final dotPaint = Paint()
      ..color = ai.cyan.withValues(alpha: isDark ? 0.11 : 0.08);
    const step = 20.0;
    for (double x = 12; x < size.width; x += step) {
      for (double y = 12; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 0.9, dotPaint);
      }
    }

    if (stepCenters.isEmpty) return;

    // 1. Branch from root to first 1–2 top steps
    final topBranches = math.min(2, stepCenters.length);
    for (var i = 0; i < topBranches; i++) {
      _drawCurveAndPulse(
        canvas: canvas,
        start: Offset(root.dx, root.dy + 13),
        end: Offset(stepCenters[i].dx, stepCenters[i].dy - 16),
        startColor: ai.cyan,
        endColor: Color.lerp(ai.cyan, ai.violet, i / math.max(1, stepCenters.length - 1))!,
        phaseOffset: i * 0.22,
        emphasized: selectedIndex == i || (isThinking && i == stepCenters.length - 1),
      );
    }

    // 2. Sequential cross-synapse connections between staggered step chips
    for (var i = 0; i < stepCenters.length - 1; i++) {
      final p0 = stepCenters[i];
      final p1 = stepCenters[i + 1];
      final c0 = Color.lerp(ai.cyan, ai.violet, i / math.max(1, stepCenters.length - 1))!;
      final c1 = Color.lerp(ai.cyan, ai.violet, (i + 1) / math.max(1, stepCenters.length - 1))!;
      _drawCurveAndPulse(
        canvas: canvas,
        start: Offset(p0.dx, p0.dy + 15),
        end: Offset(p1.dx, p1.dy - 15),
        startColor: c0,
        endColor: c1,
        phaseOffset: (i * 0.19 + 0.12) % 1.0,
        emphasized: selectedIndex == i || selectedIndex == i + 1,
      );
    }

    // 3. Convergence pathways from trailing nodes into verified synthesis node
    final tailStart = math.max(0, stepCenters.length - 2);
    for (var i = tailStart; i < stepCenters.length; i++) {
      final p = stepCenters[i];
      _drawCurveAndPulse(
        canvas: canvas,
        start: Offset(p.dx, p.dy + 16),
        end: Offset(synthesis.dx, synthesis.dy - 12),
        startColor: ai.violet,
        endColor: isThinking ? ai.violet : ai.emerald,
        phaseOffset: (0.45 + i * 0.18) % 1.0,
        emphasized: !isThinking || i == stepCenters.length - 1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _NeuralThoughtGraphPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isThinking != isThinking ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.isDark != isDark ||
      oldDelegate.stepCenters.length != stepCenters.length;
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
            ai.emerald.withValues(alpha: theme.isDark ? 0.22 : 0.14),
            ai.cyan.withValues(alpha: theme.isDark ? 0.16 : 0.10),
          ],
        ),
        border: Border.all(
          color: ai.emerald.withValues(alpha: theme.isDark ? 0.45 : 0.34),
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.psychology_outlined,
        size: 13.5,
        color: theme.isDark ? ai.emerald : theme.foreground,
      ),
    );
  }
}
