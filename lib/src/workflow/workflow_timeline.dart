import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';
import 'workflow_editor.dart';

/// Immutable record of a single step in a [WorkflowTimeline] execution trace.
@immutable
class WorkflowStepRecord {
  const WorkflowStepRecord({
    required this.id,
    required this.title,
    this.type = WorkflowNodeType.tool,
    this.status = WorkflowNodeStatus.idle,
    this.durationMs,
    this.summary,
    this.output,
  });

  final String id;
  final String title;
  final WorkflowNodeType type;
  final WorkflowNodeStatus status;
  final int? durationMs;
  final String? summary;
  final String? output;

  WorkflowStepRecord copyWith({
    String? id,
    String? title,
    WorkflowNodeType? type,
    WorkflowNodeStatus? status,
    int? durationMs,
    bool clearDuration = false,
    String? summary,
    bool clearSummary = false,
    String? output,
    bool clearOutput = false,
  }) {
    return WorkflowStepRecord(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      status: status ?? this.status,
      durationMs: clearDuration ? null : (durationMs ?? this.durationMs),
      summary: clearSummary ? null : (summary ?? this.summary),
      output: clearOutput ? null : (output ?? this.output),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WorkflowStepRecord &&
        other.id == id &&
        other.title == title &&
        other.type == type &&
        other.status == status &&
        other.durationMs == durationMs &&
        other.summary == summary &&
        other.output == output;
  }

  @override
  int get hashCode =>
      Object.hash(id, title, type, status, durationMs, summary, output);
}

/// Vertical execution trace pipeline with connected status rails, live
/// animated spinner for running steps, proportional duration bars, and
/// expandable monospace step output logs.
class WorkflowTimeline extends StatefulWidget {
  const WorkflowTimeline({
    super.key,
    required this.steps,
    this.selectedStepId,
    this.onStepTap,
    this.title = 'Execution Trace',
    this.showHeader = true,
    this.showDurationBars = true,
    this.initiallyExpandRunning = true,
    this.initiallyExpandErrors = true,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius,
  });

  final List<WorkflowStepRecord> steps;
  final String? selectedStepId;
  final ValueChanged<WorkflowStepRecord>? onStepTap;
  final String title;
  final bool showHeader;
  final bool showDurationBars;
  final bool initiallyExpandRunning;
  final bool initiallyExpandErrors;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;

  @override
  State<WorkflowTimeline> createState() => _WorkflowTimelineState();
}

class _WorkflowTimelineState extends State<WorkflowTimeline>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;
  final Set<String> _expandedIds = <String>{};
  final Set<String> _userToggledIds = <String>{};
  String? _copiedStepId;
  Timer? _copyResetTimer;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _applyAutoExpansions();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncSpinner();
  }

  @override
  void didUpdateWidget(covariant WorkflowTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    _applyAutoExpansions();
    _syncSpinner();
  }

  @override
  void dispose() {
    _copyResetTimer?.cancel();
    _spinController.dispose();
    super.dispose();
  }

  bool get _animationsDisabled =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _syncSpinner() {
    final hasRunning =
        widget.steps.any((s) => s.status == WorkflowNodeStatus.running);
    if (_animationsDisabled || !hasRunning) {
      if (_spinController.isAnimating) _spinController.stop();
    } else if (!_spinController.isAnimating) {
      _spinController.repeat();
    }
  }

  void _applyAutoExpansions() {
    for (final step in widget.steps) {
      if (_userToggledIds.contains(step.id)) continue;
      final hasOutput = step.output != null && step.output!.isNotEmpty;
      if (!hasOutput) continue;
      if ((widget.initiallyExpandRunning &&
              step.status == WorkflowNodeStatus.running) ||
          (widget.initiallyExpandErrors &&
              step.status == WorkflowNodeStatus.error)) {
        _expandedIds.add(step.id);
      }
    }
  }

  void _toggleStep(WorkflowStepRecord step) {
    final hasOutput = step.output != null && step.output!.isNotEmpty;
    if (hasOutput) {
      setState(() {
        _userToggledIds.add(step.id);
        if (_expandedIds.contains(step.id)) {
          _expandedIds.remove(step.id);
        } else {
          _expandedIds.add(step.id);
        }
      });
    }
    widget.onStepTap?.call(step);
  }

  Future<void> _copyOutput(WorkflowStepRecord step) async {
    final payload = step.output;
    if (payload == null || payload.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: payload));
    if (!mounted) return;
    _copyResetTimer?.cancel();
    setState(() => _copiedStepId = step.id);
    _copyResetTimer = Timer(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() => _copiedStepId = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final radius = widget.borderRadius ?? theme.borderRadiusLg;

    final int maxDurationMs = widget.steps.fold<int>(
      1,
      (prev, s) => math.max(prev, s.durationMs ?? 0),
    );
    final int totalDurationMs = widget.steps.fold<int>(
      0,
      (sum, s) => sum + (s.durationMs ?? 0),
    );
    final int completedCount = widget.steps
        .where(
          (s) =>
              s.status == WorkflowNodeStatus.success ||
              s.status == WorkflowNodeStatus.error,
        )
        .length;

    final WorkflowNodeStatus overallStatus;
    if (widget.steps.any((s) => s.status == WorkflowNodeStatus.running)) {
      overallStatus = WorkflowNodeStatus.running;
    } else if (widget.steps.any((s) => s.status == WorkflowNodeStatus.error)) {
      overallStatus = WorkflowNodeStatus.error;
    } else if (widget.steps.isNotEmpty &&
        widget.steps.every((s) => s.status == WorkflowNodeStatus.success)) {
      overallStatus = WorkflowNodeStatus.success;
    } else {
      overallStatus = WorkflowNodeStatus.idle;
    }

    final innerRadius = BorderRadius.only(
      topLeft: Radius.circular(math.max(0, radius.topLeft.x - 1)),
      topRight: Radius.circular(math.max(0, radius.topRight.x - 1)),
      bottomLeft: Radius.circular(math.max(0, radius.bottomLeft.x - 1)),
      bottomRight: Radius.circular(math.max(0, radius.bottomRight.x - 1)),
    );

    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: radius,
        border: Border.all(color: theme.border, width: 1),
      ),
      child: ClipRRect(
        borderRadius: innerRadius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (widget.showHeader)
              _TimelineHeader(
                theme: theme,
                title: widget.title,
                completedCount: completedCount,
                totalCount: widget.steps.length,
                totalDurationMs: totalDurationMs,
                overallStatus: overallStatus,
                spinAnimation: _spinController,
                animationsDisabled: _animationsDisabled,
              ),
            Padding(
              padding: widget.padding,
              child: widget.steps.isEmpty
                  ? _buildEmptyState(theme)
                  : AnimatedBuilder(
                      animation: _spinController,
                      builder: (context, _) {
                        final spinValue =
                            _animationsDisabled ? 0.25 : _spinController.value;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: List<Widget>.generate(
                            widget.steps.length,
                            (index) {
                              final step = widget.steps[index];
                              final isLast = index == widget.steps.length - 1;
                              final isExpanded = _expandedIds.contains(step.id);
                              return _TimelineStepRow(
                                step: step,
                                theme: theme,
                                isLast: isLast,
                                isSelected: widget.selectedStepId == step.id,
                                isExpanded: isExpanded,
                                isCopied: _copiedStepId == step.id,
                                maxDurationMs: maxDurationMs,
                                showDurationBar: widget.showDurationBars,
                                spinValue: spinValue,
                                animationsDisabled: _animationsDisabled,
                                onTap: () => _toggleStep(step),
                                onCopyOutput: () => _copyOutput(step),
                              );
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BitsThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.timeline_rounded,
              size: 16,
              color: theme.mutedForeground,
            ),
            const SizedBox(width: 8),
            Text(
              'No execution steps recorded yet',
              style: TextStyle(
                fontSize: 12.5,
                color: theme.mutedForeground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Header Summary Bar
// ============================================================================

class _TimelineHeader extends StatelessWidget {
  const _TimelineHeader({
    required this.theme,
    required this.title,
    required this.completedCount,
    required this.totalCount,
    required this.totalDurationMs,
    required this.overallStatus,
    required this.spinAnimation,
    required this.animationsDisabled,
  });

  final BitsThemeData theme;
  final String title;
  final int completedCount;
  final int totalCount;
  final int totalDurationMs;
  final WorkflowNodeStatus overallStatus;
  final Animation<double> spinAnimation;
  final bool animationsDisabled;

  @override
  Widget build(BuildContext context) {
    final (String badgeText, Color badgeColor) = switch (overallStatus) {
      WorkflowNodeStatus.running => ('Running', theme.accent),
      WorkflowNodeStatus.success => ('Completed', theme.success),
      WorkflowNodeStatus.error => ('Failed', theme.destructive),
      WorkflowNodeStatus.idle => ('Ready', theme.mutedForeground),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.surfaceElevated.withValues(alpha: theme.isDark ? 0.55 : 0.7),
        border: Border(
          bottom: BorderSide(color: theme.border, width: 1),
        ),
      ),
      child: Row(
        children: <Widget>[
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: theme.foreground,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: theme.isDark ? 0.16 : 0.11),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: badgeColor.withValues(alpha: 0.45),
                width: 0.8,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (overallStatus == WorkflowNodeStatus.running)
                  AnimatedBuilder(
                    animation: spinAnimation,
                    builder: (context, _) {
                      return SizedBox(
                        width: 10,
                        height: 10,
                        child: CustomPaint(
                          painter: _TimelineSpinnerPainter(
                            progress:
                                animationsDisabled ? 0.25 : spinAnimation.value,
                            color: badgeColor,
                            trackColor: badgeColor.withValues(alpha: 0.25),
                            strokeWidth: 1.6,
                          ),
                        ),
                      );
                    },
                  )
                else
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: badgeColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                const SizedBox(width: 6),
                Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: badgeColor,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Text(
            '$completedCount/$totalCount steps',
            style: TextStyle(
              fontSize: 11.5,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              color: theme.mutedForeground,
            ),
          ),
          if (totalDurationMs > 0) ...<Widget>[
            Container(
              width: 1,
              height: 12,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              color: theme.border,
            ),
            Text(
              _formatDuration(totalDurationMs),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                fontFamily: 'monospace',
                fontFeatures: const <FontFeature>[
                  FontFeature.tabularFigures(),
                ],
                color: theme.foreground,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================================
// Single Connected Step Row
// ============================================================================

class _TimelineStepRow extends StatefulWidget {
  const _TimelineStepRow({
    required this.step,
    required this.theme,
    required this.isLast,
    required this.isSelected,
    required this.isExpanded,
    required this.isCopied,
    required this.maxDurationMs,
    required this.showDurationBar,
    required this.spinValue,
    required this.animationsDisabled,
    required this.onTap,
    required this.onCopyOutput,
  });

  final WorkflowStepRecord step;
  final BitsThemeData theme;
  final bool isLast;
  final bool isSelected;
  final bool isExpanded;
  final bool isCopied;
  final int maxDurationMs;
  final bool showDurationBar;
  final double spinValue;
  final bool animationsDisabled;
  final VoidCallback onTap;
  final VoidCallback onCopyOutput;

  @override
  State<_TimelineStepRow> createState() => _TimelineStepRowState();
}

class _TimelineStepRowState extends State<_TimelineStepRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final step = widget.step;
    final typeAccent = step.type.accentColor(theme);
    final hasOutput = step.output != null && step.output!.isNotEmpty;

    final Color railColor = switch (step.status) {
      WorkflowNodeStatus.success => theme.success.withValues(alpha: 0.55),
      WorkflowNodeStatus.running => typeAccent.withValues(alpha: 0.65),
      WorkflowNodeStatus.error => theme.destructive.withValues(alpha: 0.55),
      WorkflowNodeStatus.idle => theme.border,
    };

    final Color barColor = switch (step.status) {
      WorkflowNodeStatus.success => typeAccent,
      WorkflowNodeStatus.running => typeAccent,
      WorkflowNodeStatus.error => theme.destructive,
      WorkflowNodeStatus.idle => theme.borderStrong,
    };

    final double? durationFraction = step.durationMs != null
        ? (step.durationMs! / math.max(1, widget.maxDurationMs)).clamp(0.06, 1.0)
        : null;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Left Connected Rail + Status Indicator
          SizedBox(
            width: 28,
            child: Column(
              children: <Widget>[
                const SizedBox(height: 10),
                _StepRailNode(
                  status: step.status,
                  theme: theme,
                  accent: typeAccent,
                  spinValue: widget.spinValue,
                ),
                if (!widget.isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: railColor,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          // Step Detail Card
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: widget.isLast ? 0 : 10),
              child: MouseRegion(
                cursor: hasOutput || widget.step.id.isNotEmpty
                    ? SystemMouseCursors.click
                    : SystemMouseCursors.basic,
                onEnter: (_) => setState(() => _hovered = true),
                onExit: (_) => setState(() => _hovered = false),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 130),
                  decoration: BoxDecoration(
                    color: widget.isSelected
                        ? theme.surfaceElevated
                        : (_hovered
                            ? theme.surfaceHover.withValues(alpha: 0.6)
                            : theme.surfaceElevated
                                .withValues(alpha: theme.isDark ? 0.32 : 0.45)),
                    borderRadius: theme.borderRadiusMd,
                    border: Border.all(
                      color: widget.isSelected
                          ? theme.primary
                          : (step.status == WorkflowNodeStatus.running
                              ? typeAccent.withValues(alpha: 0.7)
                              : (step.status == WorkflowNodeStatus.error
                                  ? theme.destructive.withValues(alpha: 0.6)
                                  : theme.border)),
                      width: widget.isSelected ? 1.3 : 1.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // Clickable Step Header + Summary + Duration Bar
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: widget.onTap,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  // Type Pill
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: typeAccent.withValues(
                                        alpha: theme.isDark ? 0.16 : 0.10,
                                      ),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        Icon(
                                          step.type.icon,
                                          size: 11.5,
                                          color: typeAccent,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          step.type.label,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: typeAccent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),

                                  // Title
                                  Expanded(
                                    child: Text(
                                      step.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: theme.foreground,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),

                                  // Duration / Status Text
                                  Text(
                                    _statusDurationText(step),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w500,
                                      fontFeatures: const <FontFeature>[
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: step.status ==
                                              WorkflowNodeStatus.running
                                          ? typeAccent
                                          : (step.status ==
                                                  WorkflowNodeStatus.error
                                              ? theme.destructive
                                              : theme.mutedForeground),
                                    ),
                                  ),

                                  // Expandable Chevron
                                  if (hasOutput) ...<Widget>[
                                    const SizedBox(width: 4),
                                    AnimatedRotation(
                                      turns: widget.isExpanded ? 0.5 : 0.0,
                                      duration: widget.animationsDisabled
                                          ? Duration.zero
                                          : const Duration(milliseconds: 180),
                                      curve: Curves.easeOutCubic,
                                      child: Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 16,
                                        color: theme.mutedForeground,
                                      ),
                                    ),
                                  ],
                                ],
                              ),

                              if (step.summary != null &&
                                  step.summary!.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 4),
                                Text(
                                  step.summary!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: theme.mutedForeground,
                                    height: 1.35,
                                  ),
                                ),
                              ],

                              // Proportional / Animated Duration Bar
                              if (widget.showDurationBar &&
                                  (durationFraction != null ||
                                      step.status ==
                                          WorkflowNodeStatus.running)) ...<Widget>[
                                const SizedBox(height: 8),
                                _DurationBar(
                                  theme: theme,
                                  color: barColor,
                                  fraction: durationFraction,
                                  indeterminate:
                                      step.status == WorkflowNodeStatus.running &&
                                          durationFraction == null,
                                  phase: widget.spinValue,
                                  animationsDisabled: widget.animationsDisabled,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                      // Expandable Output Log Drawer
                      if (hasOutput)
                        AnimatedCrossFade(
                          firstChild: const SizedBox.shrink(),
                          secondChild: _StepOutputPanel(
                            theme: theme,
                            output: step.output!,
                            isError: step.status == WorkflowNodeStatus.error,
                            isCopied: widget.isCopied,
                            onCopy: widget.onCopyOutput,
                          ),
                          crossFadeState: widget.isExpanded
                              ? CrossFadeState.showSecond
                              : CrossFadeState.showFirst,
                          duration: widget.animationsDisabled
                              ? Duration.zero
                              : const Duration(milliseconds: 200),
                          sizeCurve: Curves.easeOutCubic,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _statusDurationText(WorkflowStepRecord step) {
    if (step.durationMs != null) return _formatDuration(step.durationMs!);
    return switch (step.status) {
      WorkflowNodeStatus.running => 'Running…',
      WorkflowNodeStatus.error => 'Error',
      WorkflowNodeStatus.success => 'Done',
      WorkflowNodeStatus.idle => 'Pending',
    };
  }
}

class _StepRailNode extends StatelessWidget {
  const _StepRailNode({
    required this.status,
    required this.theme,
    required this.accent,
    required this.spinValue,
  });

  final WorkflowNodeStatus status;
  final BitsThemeData theme;
  final Color accent;
  final double spinValue;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: switch (status) {
        WorkflowNodeStatus.idle => Center(
            child: Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: theme.surface,
                shape: BoxShape.circle,
                border: Border.all(color: theme.borderStrong, width: 1.6),
              ),
            ),
          ),
        WorkflowNodeStatus.running => Container(
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: CustomPaint(
              painter: _TimelineSpinnerPainter(
                progress: spinValue,
                color: accent,
                trackColor: accent.withValues(alpha: 0.24),
                strokeWidth: 2.0,
              ),
            ),
          ),
        WorkflowNodeStatus.success => Container(
            decoration: BoxDecoration(
              color: theme.success.withValues(alpha: 0.16),
              shape: BoxShape.circle,
              border: Border.all(color: theme.success, width: 1.3),
            ),
            child: Icon(
              Icons.check_rounded,
              size: 13,
              color: theme.success,
            ),
          ),
        WorkflowNodeStatus.error => Container(
            decoration: BoxDecoration(
              color: theme.destructive.withValues(alpha: 0.16),
              shape: BoxShape.circle,
              border: Border.all(color: theme.destructive, width: 1.3),
            ),
            child: Icon(
              Icons.close_rounded,
              size: 13,
              color: theme.destructive,
            ),
          ),
      },
    );
  }
}

class _DurationBar extends StatelessWidget {
  const _DurationBar({
    required this.theme,
    required this.color,
    required this.fraction,
    required this.indeterminate,
    required this.phase,
    required this.animationsDisabled,
  });

  final BitsThemeData theme;
  final Color color;
  final double? fraction;
  final bool indeterminate;
  final double phase;
  final bool animationsDisabled;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 4,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final trackW = constraints.maxWidth;
            if (indeterminate) {
              final segW = trackW * 0.34;
              final offsetX = animationsDisabled
                  ? trackW * 0.33
                  : (phase * (trackW + segW)) - segW;
              return Stack(
                children: <Widget>[
                  Container(color: theme.border.withValues(alpha: 0.65)),
                  Positioned(
                    left: offsetX,
                    top: 0,
                    bottom: 0,
                    width: segW,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          colors: <Color>[
                            color.withValues(alpha: 0.15),
                            color,
                            color.withValues(alpha: 0.15),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            final fillW = trackW * (fraction ?? 0.0);
            return Stack(
              children: <Widget>[
                Container(color: theme.border.withValues(alpha: 0.65)),
                AnimatedContainer(
                  duration: animationsDisabled
                      ? Duration.zero
                      : const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  width: fillW,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StepOutputPanel extends StatelessWidget {
  const _StepOutputPanel({
    required this.theme,
    required this.output,
    required this.isError,
    required this.isCopied,
    required this.onCopy,
  });

  final BitsThemeData theme;
  final String output;
  final bool isError;
  final bool isCopied;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      decoration: BoxDecoration(
        color: theme.background,
        borderRadius: theme.borderRadiusSm,
        border: Border.all(
          color: isError
              ? theme.destructive.withValues(alpha: 0.45)
              : theme.border,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Output Micro-Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: theme.border, width: 1),
              ),
            ),
            child: Row(
              children: <Widget>[
                Text(
                  isError ? 'ERROR LOG' : 'OUTPUT',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: isError ? theme.destructive : theme.mutedForeground,
                  ),
                ),
                const Spacer(),
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: onCopy,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          isCopied
                              ? Icons.check_rounded
                              : Icons.copy_rounded,
                          size: 12,
                          color: isCopied
                              ? theme.success
                              : theme.mutedForeground,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isCopied ? 'Copied' : 'Copy',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: isCopied
                                ? theme.success
                                : theme.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Monospace Log Body
          Padding(
            padding: const EdgeInsets.all(10),
            child: SelectableText(
              output,
              style: TextStyle(
                fontSize: 11.5,
                fontFamily: 'monospace',
                height: 1.45,
                color: isError ? theme.destructive : theme.foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineSpinnerPainter extends CustomPainter {
  const _TimelineSpinnerPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final radius = (math.min(size.width, size.height) - strokeWidth) * 0.5;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    canvas.drawArc(
      rect,
      progress * math.pi * 2 - math.pi * 0.5,
      math.pi * 1.2,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _TimelineSpinnerPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor;
  }
}

String _formatDuration(int ms) {
  if (ms < 1000) return '${ms}ms';
  final seconds = ms / 1000.0;
  return '${seconds.toStringAsFixed(seconds >= 10 ? 1 : 2)}s';
}
