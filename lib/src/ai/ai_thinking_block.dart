import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Collapsible reasoning / chain-of-thought panel showing an active pulsing
/// "Thinking..." state or a completed "Thought for 3.4s" header that expands to
/// reveal numbered reasoning steps.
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late bool _localExpanded;
  bool _hovered = false;

  bool get _isExpanded => widget.expanded ?? _localExpanded;

  @override
  void initState() {
    super.initState();
    _localExpanded = widget.initiallyExpanded;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.isThinking) {
      _pulseController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AiThinkingBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isThinking != widget.isThinking) {
      if (widget.isThinking) {
        _pulseController.repeat();
      } else {
        _pulseController.stop();
        _pulseController.value = 0;
      }
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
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
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return AnimatedContainer(
      duration: duration,
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: theme.borderRadiusMd,
        border: Border.all(
          color: _hovered || _isExpanded ? theme.borderStrong : theme.border,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                      ? theme.surfaceHover
                      : theme.surfaceHover.withValues(alpha: 0.0),
                  borderRadius: _isExpanded
                      ? BorderRadius.vertical(
                          top: Radius.circular(theme.radiusMd - 1),
                        )
                      : BorderRadius.circular(theme.radiusMd - 1),
                ),
                child: Row(
                  children: [
                    _ThinkingStatusIndicator(
                      isThinking: widget.isThinking,
                      controller: _pulseController,
                      disableAnimations: disableAnimations,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              _resolvedHeaderText(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: widget.isThinking
                                    ? theme.foreground
                                    : theme.mutedForeground,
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
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: theme.surfaceElevated,
                                borderRadius:
                                    BorderRadius.circular(theme.radiusSm),
                                border: Border.all(color: theme.border),
                              ),
                              child: Text(
                                '${widget.steps.length} ${widget.steps.length == 1 ? 'step' : 'steps'}',
                                style: TextStyle(
                                  color: theme.mutedForeground,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _isExpanded ? 0.5 : 0.0,
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: theme.mutedForeground,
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
                          top: BorderSide(color: theme.border),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(12, 10, 14, 12),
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
                              const SizedBox(height: 10),
                          ],
                          for (var i = 0; i < widget.steps.length; i++)
                            _ReasoningStepRow(
                              index: i + 1,
                              text: widget.steps[i],
                              isLast: i == widget.steps.length - 1,
                              isActive: widget.isThinking &&
                                  i == widget.steps.length - 1,
                            ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThinkingStatusIndicator extends StatelessWidget {
  const _ThinkingStatusIndicator({
    required this.isThinking,
    required this.controller,
    required this.disableAnimations,
  });

  final bool isThinking;
  final AnimationController controller;
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);

    if (!isThinking) {
      return Icon(
        Icons.psychology_outlined,
        size: 16,
        color: theme.mutedForeground,
      );
    }

    if (disableAnimations) {
      return Container(
        width: 16,
        height: 16,
        alignment: Alignment.center,
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: theme.primary,
            shape: BoxShape.circle,
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final wave = 0.5 + 0.5 * math.sin(controller.value * 2 * math.pi);
        return SizedBox(
          width: 16,
          height: 16,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 8 + (6 * wave),
                height: 8 + (6 * wave),
                decoration: BoxDecoration(
                  color: theme.primary.withValues(alpha: 0.28 * (1 - wave * 0.6)),
                  shape: BoxShape.circle,
                ),
              ),
              Container(
                width: 6.5,
                height: 6.5,
                decoration: BoxDecoration(
                  color: theme.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ReasoningStepRow extends StatelessWidget {
  const _ReasoningStepRow({
    required this.index,
    required this.text,
    required this.isLast,
    required this.isActive,
  });

  final int index;
  final String text;
  final bool isLast;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: isActive
                        ? theme.primary.withValues(alpha: theme.isDark ? 0.20 : 0.12)
                        : theme.surfaceElevated,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: isActive
                          ? theme.primary.withValues(alpha: 0.5)
                          : theme.border,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$index',
                    style: TextStyle(
                      color: isActive ? theme.foreground : theme.mutedForeground,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: theme.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 10, top: 1),
              child: Text(
                text,
                style: TextStyle(
                  color: isActive ? theme.foreground : theme.mutedForeground,
                  fontSize: 12.5,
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
