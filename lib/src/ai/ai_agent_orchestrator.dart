import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Execution lifecycle status for a specialist agent inside
/// [AiAgentOrchestrator].
enum AiAgentNodeStatus {
  idle,
  thinking,
  executing,
  handoff,
  completed,
  error,
}

/// Immutable telemetry and trace snapshot for a single specialist agent node
/// within an [AiAgentOrchestrator] swarm.
@immutable
class AiAgentNode {
  const AiAgentNode({
    required this.id,
    required this.name,
    required this.role,
    this.status = AiAgentNodeStatus.idle,
    this.currentTask = '',
    this.tokensUsed = 0,
    this.latencyMs = 0,
    this.icon = Icons.smart_toy_outlined,
    this.logs = const [],
  });

  final String id;
  final String name;
  final String role;
  final AiAgentNodeStatus status;
  final String currentTask;
  final int tokensUsed;
  final int latencyMs;
  final IconData icon;
  final List<String> logs;

  bool get isActive =>
      status == AiAgentNodeStatus.thinking ||
      status == AiAgentNodeStatus.executing ||
      status == AiAgentNodeStatus.handoff;
}

/// Multi-Agent Swarm Hub-and-Spoke Mission Control.
///
/// Features:
/// - **Top Mission Control Bar** with active goal readout, active-agent
///   counter (`3/4 Active`), total swarm token telemetry, and a `Replay`
///   handoff wave trigger.
/// - **Spatial Topology Canvas** rendered with [LayoutBuilder], a custom
///   [CustomPainter] drawing curved Cubic Bezier energy beams with traveling
///   photon light-packets, a central coordinator [AiPrismOrb] hub, and
///   interactive specialist agent nodes that adapt seamlessly across wide and
///   narrow viewports without overflow.
/// - **Interactive Live Inspector Drawer** at the bottom displaying the
///   selected agent's role, live status badge, token/latency telemetry, current
///   task, and scrollable live execution trace logs.
class AiAgentOrchestrator extends StatefulWidget {
  const AiAgentOrchestrator({
    super.key,
    this.coordinatorName = 'Orchestrator',
    required this.goal,
    required this.agents,
    this.selectedAgentId,
    this.onSelectAgent,
    this.onReplayHandoff,
  });

  final String coordinatorName;
  final String goal;
  final List<AiAgentNode> agents;
  final String? selectedAgentId;
  final ValueChanged<AiAgentNode>? onSelectAgent;
  final VoidCallback? onReplayHandoff;

  @override
  State<AiAgentOrchestrator> createState() => _AiAgentOrchestratorState();
}

class _AiAgentOrchestratorState extends State<AiAgentOrchestrator>
    with TickerProviderStateMixin {
  late final AnimationController _beamCtrl;
  late final AnimationController _handoffWaveCtrl;

  String? _selectedId;
  String? _hoveredId;
  bool _animationsDisabled = false;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.selectedAgentId ?? _defaultSelectedId(widget.agents);
    _beamCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    _handoffWaveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _animationsDisabled = disabled;
    if (disabled) {
      if (_beamCtrl.isAnimating) _beamCtrl.stop();
      _beamCtrl.value = 0.35;
    } else if (!_beamCtrl.isAnimating) {
      _beamCtrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AiAgentOrchestrator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedAgentId != null &&
        widget.selectedAgentId != oldWidget.selectedAgentId) {
      _selectedId = widget.selectedAgentId;
    } else if (_selectedId != null &&
        !widget.agents.any((a) => a.id == _selectedId)) {
      _selectedId = _defaultSelectedId(widget.agents);
    }
  }

  @override
  void dispose() {
    _beamCtrl.dispose();
    _handoffWaveCtrl.dispose();
    super.dispose();
  }

  String? _defaultSelectedId(List<AiAgentNode> agents) {
    if (agents.isEmpty) return null;
    for (final a in agents) {
      if (a.status == AiAgentNodeStatus.handoff) return a.id;
    }
    for (final a in agents) {
      if (a.isActive) return a.id;
    }
    return agents.first.id;
  }

  void _selectAgent(AiAgentNode node) {
    setState(() {
      _selectedId = _selectedId == node.id ? null : node.id;
    });
    widget.onSelectAgent?.call(node);
  }

  void _triggerReplayHandoff() {
    if (!_animationsDisabled) {
      _handoffWaveCtrl.forward(from: 0.0);
    }
    if (widget.agents.isNotEmpty) {
      final currentIndex =
          widget.agents.indexWhere((a) => a.id == _selectedId);
      final nextIndex = (currentIndex + 1) % widget.agents.length;
      final nextNode = widget.agents[nextIndex];
      setState(() => _selectedId = nextNode.id);
      widget.onSelectAgent?.call(nextNode);
    }
    widget.onReplayHandoff?.call();
  }

  AiAgentNode? get _selectedNode {
    if (_selectedId == null) return null;
    for (final a in widget.agents) {
      if (a.id == _selectedId) return a;
    }
    return null;
  }

  String _formatTokens(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    }
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    }
    return '$count';
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final isDark = theme.isDark;

    final activeCount = widget.agents.where((a) => a.isActive).length;
    final hasHandoff =
        widget.agents.any((a) => a.status == AiAgentNodeStatus.handoff);
    final totalTokens = widget.agents.fold<int>(
      0,
      (sum, node) => sum + node.tokensUsed,
    );
    final selected = _selectedNode;

    final surfaceBg = isDark
        ? Color.lerp(theme.background, ai.surfaceTint, 0.65)!
        : Color.lerp(theme.surface, ai.surfaceTint, 0.36)!;
    final borderColor = Color.lerp(
      theme.border,
      ai.cyan,
      isDark ? 0.24 : 0.18,
    )!;
    final radius = BorderRadius.circular(math.max(theme.radiusLg, 14.0));

    return Container(
      decoration: BoxDecoration(
        color: surfaceBg,
        borderRadius: radius,
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : ai.cyan).withValues(
              alpha: isDark ? 0.30 : 0.08,
            ),
            blurRadius: isDark ? 22 : 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          (math.max(theme.radiusLg, 14.0) - 1).clamp(0.0, 999.0),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top 1.5px neural prism energy hairline
            Container(
              height: 1.5,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [ai.cyan, ai.violet, ai.emerald],
                ),
              ),
            ),

            // 1. Top Mission Control Bar
            _MissionControlBar(
              goal: widget.goal,
              activeCount: activeCount,
              totalAgents: widget.agents.length,
              formattedTokens: _formatTokens(totalTokens),
              hasHandoff: hasHandoff,
              theme: theme,
              ai: ai,
              onReplay: _triggerReplayHandoff,
            ),

            // 2. Spatial Hub-and-Spoke Topology Canvas
            LayoutBuilder(
              builder: (context, constraints) {
                final availW = constraints.maxWidth.isFinite
                    ? constraints.maxWidth
                    : 640.0;
                return AnimatedBuilder(
                  animation: Listenable.merge([_beamCtrl, _handoffWaveCtrl]),
                  builder: (context, _) {
                    return _SwarmTopologyCanvas(
                      width: availW,
                      coordinatorName: widget.coordinatorName,
                      agents: widget.agents,
                      selectedId: _selectedId,
                      hoveredId: _hoveredId,
                      hasActive: activeCount > 0,
                      hasHandoff:
                          hasHandoff || _handoffWaveCtrl.isAnimating,
                      beamProgress: _beamCtrl.value,
                      handoffWave: _handoffWaveCtrl.isAnimating
                          ? _handoffWaveCtrl.value
                          : 0.0,
                      theme: theme,
                      ai: ai,
                      onSelect: _selectAgent,
                      onHover: (id) {
                        if (_hoveredId != id) {
                          setState(() => _hoveredId = id);
                        }
                      },
                    );
                  },
                );
              },
            ),

            // 3. Interactive Live Inspector Drawer
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: selected == null
                  ? const SizedBox.shrink()
                  : _AgentInspectorDrawer(
                      node: selected,
                      formattedTokens: _formatTokens(selected.tokensUsed),
                      theme: theme,
                      ai: ai,
                      onClose: () => setState(() => _selectedId = null),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MissionControlBar extends StatelessWidget {
  const _MissionControlBar({
    required this.goal,
    required this.activeCount,
    required this.totalAgents,
    required this.formattedTokens,
    required this.hasHandoff,
    required this.theme,
    required this.ai,
    required this.onReplay,
  });

  final String goal;
  final int activeCount;
  final int totalAgents;
  final String formattedTokens;
  final bool hasHandoff;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDark;
    final headerBg = isDark
        ? Color.lerp(theme.surfaceElevated, ai.surfaceTint, 0.45)!
        : Color.lerp(theme.surfaceElevated, ai.surfaceTint, 0.30)!;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: headerBg,
        border: Border(
          bottom: BorderSide(color: theme.border.withValues(alpha: 0.85)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Goal badge icon
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: ai.cyan.withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: ai.cyan.withValues(alpha: isDark ? 0.42 : 0.32),
                  ),
                ),
                child: Icon(
                  Icons.hub_rounded,
                  size: 14,
                  color: isDark
                      ? Color.lerp(ai.cyan, Colors.white, 0.25)!
                      : Color.lerp(ai.cyan, theme.foreground, 0.25)!,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'SWARM MISSION CONTROL',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.5,
                        letterSpacing: 1.0,
                        fontWeight: FontWeight.w700,
                        color: theme.mutedForeground,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      goal,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.foreground,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _TelemetryChip(
                icon: Icons.sensors_rounded,
                label: '$activeCount/$totalAgents Active',
                accent: activeCount > 0 ? ai.emerald : theme.mutedForeground,
                highlight: activeCount > 0,
                theme: theme,
              ),
              _TelemetryChip(
                icon: Icons.data_usage_rounded,
                label: '$formattedTokens tok',
                accent: ai.violet,
                highlight: false,
                theme: theme,
              ),
              if (hasHandoff)
                _TelemetryChip(
                  icon: Icons.swap_horiz_rounded,
                  label: 'Handoff Live',
                  accent: ai.cyan,
                  highlight: true,
                  theme: theme,
                ),
              _ReplayButton(
                theme: theme,
                ai: ai,
                onTap: onReplay,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TelemetryChip extends StatelessWidget {
  const _TelemetryChip({
    required this.icon,
    required this.label,
    required this.accent,
    required this.highlight,
    required this.theme,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final bool highlight;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDark;
    final fg = highlight
        ? (isDark
            ? Color.lerp(accent, Colors.white, 0.30)!
            : Color.lerp(accent, theme.foreground, 0.25)!)
        : theme.mutedForeground;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: highlight
            ? accent.withValues(alpha: isDark ? 0.16 : 0.11)
            : theme.surface.withValues(alpha: isDark ? 0.55 : 0.85),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: highlight
              ? accent.withValues(alpha: isDark ? 0.48 : 0.35)
              : theme.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: highlight ? accent : fg),
          const SizedBox(width: 4.5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontFamily: 'monospace',
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReplayButton extends StatefulWidget {
  const _ReplayButton({
    required this.theme,
    required this.ai,
    required this.onTap,
  });

  final BitsThemeData theme;
  final AiNeuralColors ai;
  final VoidCallback onTap;

  @override
  State<_ReplayButton> createState() => _ReplayButtonState();
}

class _ReplayButtonState extends State<_ReplayButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.theme.isDark;
    final accent = widget.ai.cyan;
    final bg = _hovered
        ? accent.withValues(alpha: isDark ? 0.24 : 0.15)
        : accent.withValues(alpha: isDark ? 0.12 : 0.08);
    final border = accent.withValues(
      alpha: _hovered ? (isDark ? 0.72 : 0.55) : (isDark ? 0.38 : 0.28),
    );
    final fg = isDark
        ? Color.lerp(accent, Colors.white, 0.32)!
        : Color.lerp(accent, widget.theme.foreground, 0.30)!;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.play_arrow_rounded, size: 13.5, color: fg),
              const SizedBox(width: 3),
              Text(
                'Simulate Step',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Computes responsive hub & node coordinates and draws the curved Bezier
/// energy beams beneath the interactive node widgets.
class _SwarmTopologyCanvas extends StatelessWidget {
  const _SwarmTopologyCanvas({
    required this.width,
    required this.coordinatorName,
    required this.agents,
    required this.selectedId,
    required this.hoveredId,
    required this.hasActive,
    required this.hasHandoff,
    required this.beamProgress,
    required this.handoffWave,
    required this.theme,
    required this.ai,
    required this.onSelect,
    required this.onHover,
  });

  final double width;
  final String coordinatorName;
  final List<AiAgentNode> agents;
  final String? selectedId;
  final String? hoveredId;
  final bool hasActive;
  final bool hasHandoff;
  final double beamProgress;
  final double handoffWave;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final ValueChanged<AiAgentNode> onSelect;
  final ValueChanged<String?> onHover;

  @override
  Widget build(BuildContext context) {
    if (agents.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            'No specialist agents configured.',
            style: TextStyle(fontSize: 12.5, color: theme.mutedForeground),
          ),
        ),
      );
    }

    final isWide = width >= 540;
    const padX = 16.0;
    const padTop = 18.0;
    const padBottom = 18.0;
    const nodeH = 76.0;
    const hubW = 128.0;
    const hubH = 92.0;

    late final double canvasH;
    late final Offset hubCenter;
    final List<Rect> nodeRects = [];

    if (isWide) {
      // Wide radial / flanking constellation around a central Coordinator Hub
      final leftCount = (agents.length / 2).ceil();
      final rightCount = agents.length - leftCount;
      final maxColRows = math.max(1, math.max(leftCount, rightCount));
      const rowGap = 18.0;

      final availableSideW = ((width - hubW - padX * 2 - 56.0) / 2.0)
          .clamp(140.0, 224.0);
      final colHeight = maxColRows * nodeH + (maxColRows - 1) * rowGap;
      canvasH = math.max(210.0, colHeight + padTop + padBottom);
      hubCenter = Offset(width * 0.5, canvasH * 0.5);

      for (int i = 0; i < agents.length; i++) {
        final isLeft = i < leftCount;
        final colIndex = isLeft ? i : i - leftCount;
        final colCount = isLeft ? leftCount : rightCount;
        final thisColH = colCount * nodeH + (colCount - 1) * rowGap;
        final startY = (canvasH - thisColH) * 0.5;
        final top = startY + colIndex * (nodeH + rowGap);

        // Subtle arc offset outward for middle rows to create organic radial curvature
        final midOffset = colCount > 2 && colIndex == 1 ? -6.0 : 0.0;
        final left = isLeft
            ? (padX + midOffset).clamp(padX, width * 0.5 - hubW * 0.5 - availableSideW)
            : (width - padX - availableSideW - midOffset).clamp(
                width * 0.5 + hubW * 0.5,
                width - padX - availableSideW,
              );
        nodeRects.add(Rect.fromLTWH(left, top, availableSideW, nodeH));
      }
    } else {
      // Compact vertical hub-over-grid topology — zero overflow down to 260px
      final cols = width >= 340 ? 2 : 1;
      final rows = (agents.length / cols).ceil();
      const colGap = 10.0;
      const rowGap = 12.0;
      const hubToGridGap = 34.0;

      final cardW = ((width - padX * 2 - colGap * (cols - 1)) / cols)
          .clamp(120.0, 420.0);
      hubCenter = Offset(width * 0.5, padTop + hubH * 0.5);
      final gridTop = padTop + hubH + hubToGridGap;
      canvasH = gridTop + rows * nodeH + (rows - 1) * rowGap + padBottom;

      for (int i = 0; i < agents.length; i++) {
        final r = i ~/ cols;
        final c = i % cols;
        final isLastOdd = cols == 2 &&
            i == agents.length - 1 &&
            agents.length.isOdd;
        final left = isLastOdd
            ? (width - cardW) * 0.5
            : padX + c * (cardW + colGap);
        final top = gridTop + r * (nodeH + rowGap);
        nodeRects.add(Rect.fromLTWH(left, top, cardW, nodeH));
      }
    }

    return SizedBox(
      width: width,
      height: canvasH,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // Architectural backdrop + animated Bezier energy beams + photon packets
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _SwarmBeamsPainter(
                  hubCenter: hubCenter,
                  nodeRects: nodeRects,
                  agents: agents,
                  selectedId: selectedId,
                  hoveredId: hoveredId,
                  isWide: isWide,
                  progress: beamProgress,
                  handoffWave: handoffWave,
                  theme: theme,
                  ai: ai,
                ),
              ),
            ),
          ),

          // Central Coordinator AiPrismOrb Hub
          Positioned(
            left: hubCenter.dx - hubW * 0.5,
            top: hubCenter.dy - hubH * 0.5,
            width: hubW,
            height: hubH,
            child: _CoordinatorHubWidget(
              name: coordinatorName,
              hasActive: hasActive,
              hasHandoff: hasHandoff,
              theme: theme,
              ai: ai,
            ),
          ),

          // Positioned Specialist Agent Nodes
          for (int i = 0; i < agents.length; i++)
            Positioned.fromRect(
              rect: nodeRects[i],
              child: _AgentNodeCard(
                node: agents[i],
                selected: agents[i].id == selectedId,
                hovered: agents[i].id == hoveredId,
                theme: theme,
                ai: ai,
                onTap: () => onSelect(agents[i]),
                onHoverChanged: (h) => onHover(h ? agents[i].id : null),
              ),
            ),
        ],
      ),
    );
  }
}

class _CoordinatorHubWidget extends StatelessWidget {
  const _CoordinatorHubWidget({
    required this.name,
    required this.hasActive,
    required this.hasHandoff,
    required this.theme,
    required this.ai,
  });

  final String name;
  final bool hasActive;
  final bool hasHandoff;
  final BitsThemeData theme;
  final AiNeuralColors ai;

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDark;
    final bg = isDark
        ? Color.lerp(theme.surfaceElevated, ai.surfaceTint, 0.5)!
            .withValues(alpha: 0.92)
        : theme.surface.withValues(alpha: 0.95);
    final border = Color.lerp(
      theme.borderStrong,
      hasHandoff ? ai.cyan : ai.violet,
      hasActive ? 0.52 : 0.24,
    )!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border, width: 1.25),
        boxShadow: [
          BoxShadow(
            color: (hasHandoff ? ai.cyan : ai.violet).withValues(
              alpha: hasActive ? (isDark ? 0.28 : 0.16) : 0.06,
            ),
            blurRadius: hasActive ? 20 : 10,
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            AiPrismOrb(
              size: 38,
              active: hasActive,
              speaking: hasHandoff,
            ),
            const SizedBox(height: 4),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: theme.foreground,
                letterSpacing: -0.1,
              ),
            ),
            Text(
              hasHandoff ? 'HANDOFF' : (hasActive ? 'ROUTING' : 'STANDBY'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9,
                letterSpacing: 0.9,
                fontWeight: FontWeight.w700,
                color: hasHandoff
                    ? ai.cyan
                    : (hasActive ? ai.emerald : theme.mutedForeground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AgentNodeCard extends StatelessWidget {
  const _AgentNodeCard({
    required this.node,
    required this.selected,
    required this.hovered,
    required this.theme,
    required this.ai,
    required this.onTap,
    required this.onHoverChanged,
  });

  final AiAgentNode node;
  final bool selected;
  final bool hovered;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final VoidCallback onTap;
  final ValueChanged<bool> onHoverChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDark;
    final statusColor = _statusColor(node.status, theme, ai);
    final statusLabel = _statusLabel(node.status);

    final cardBg = selected
        ? Color.lerp(
            theme.surfaceElevated,
            statusColor,
            isDark ? 0.14 : 0.08,
          )!
        : hovered
            ? theme.surfaceHover
            : (isDark
                ? theme.surfaceElevated.withValues(alpha: 0.92)
                : theme.surface.withValues(alpha: 0.96));

    final border = selected
        ? statusColor.withValues(alpha: isDark ? 0.80 : 0.65)
        : (hovered
            ? statusColor.withValues(alpha: isDark ? 0.48 : 0.38)
            : Color.lerp(theme.border, statusColor, node.isActive ? 0.30 : 0.08)!);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHoverChanged(true),
      onExit: (_) => onHoverChanged(false),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: theme.borderRadiusMd,
            border: Border.all(
              color: border,
              width: selected ? 1.4 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: statusColor.withValues(
                  alpha: selected
                      ? (isDark ? 0.24 : 0.14)
                      : (hovered ? 0.10 : 0.0),
                ),
                blurRadius: selected ? 14 : 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Icon + Agent Name + Status Dot/Pill
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: isDark ? 0.18 : 0.12),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Icon(
                      node.icon,
                      size: 13.5,
                      color: isDark
                          ? Color.lerp(statusColor, Colors.white, 0.25)!
                          : Color.lerp(statusColor, theme.foreground, 0.22)!,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          node.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.foreground,
                          ),
                        ),
                        Text(
                          node.role,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            color: theme.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 7.5,
                    height: 7.5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: statusColor,
                      boxShadow: [
                        BoxShadow(
                          color: statusColor.withValues(
                            alpha: node.isActive ? 0.65 : 0.0,
                          ),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Row 2: Status tag + compact latency/token metric
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5.5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: isDark ? 0.18 : 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      statusLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? Color.lerp(statusColor, Colors.white, 0.28)!
                            : Color.lerp(statusColor, theme.foreground, 0.25)!,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${node.latencyMs}ms',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 10,
                        fontFamily: 'monospace',
                        color: theme.mutedForeground,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Interactive bottom Live Inspector Drawer showing the selected agent's
/// status, token/latency metrics, active task, and scrollable execution logs.
class _AgentInspectorDrawer extends StatelessWidget {
  const _AgentInspectorDrawer({
    required this.node,
    required this.formattedTokens,
    required this.theme,
    required this.ai,
    required this.onClose,
  });

  final AiAgentNode node;
  final String formattedTokens;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDark;
    final statusColor = _statusColor(node.status, theme, ai);
    final drawerBg = isDark
        ? Color.lerp(theme.surfaceElevated, ai.surfaceTint, 0.42)!
        : Color.lerp(theme.surfaceElevated, ai.surfaceTint, 0.25)!;
    final terminalBg = isDark
        ? Color.lerp(theme.background, ai.surfaceTint, 0.35)!
        : theme.surface;

    return Container(
      decoration: BoxDecoration(
        color: drawerBg,
        border: Border(
          top: BorderSide(
            color: Color.lerp(theme.border, statusColor, 0.35)!,
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Inspector header row
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: isDark ? 0.20 : 0.13),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.42),
                  ),
                ),
                child: Icon(
                  node.icon,
                  size: 14,
                  color: isDark
                      ? Color.lerp(statusColor, Colors.white, 0.25)!
                      : Color.lerp(statusColor, theme.foreground, 0.25)!,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            node.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: theme.foreground,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(
                              alpha: isDark ? 0.20 : 0.13,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _statusLabel(node.status),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Color.lerp(statusColor, Colors.white, 0.30)!
                                  : Color.lerp(
                                      statusColor,
                                      theme.foreground,
                                      0.25,
                                    )!,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      node.role,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: onClose,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: theme.surfaceHover.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: theme.mutedForeground,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Task + metrics bar
          Wrap(
            spacing: 7,
            runSpacing: 7,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _TelemetryChip(
                icon: Icons.token_rounded,
                label: '$formattedTokens tokens',
                accent: ai.violet,
                highlight: false,
                theme: theme,
              ),
              _TelemetryChip(
                icon: Icons.speed_rounded,
                label: '${node.latencyMs}ms latency',
                accent: ai.cyan,
                highlight: false,
                theme: theme,
              ),
              if (node.currentTask.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: isDark ? 0.12 : 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Text(
                    'Task: ${node.currentTask}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: theme.foreground,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Scrollable Live Trace Logs
          Container(
            constraints: const BoxConstraints(maxHeight: 116),
            decoration: BoxDecoration(
              color: terminalBg,
              borderRadius: theme.borderRadiusSm,
              border: Border.all(color: theme.border),
            ),
            child: node.logs.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      'No trace logs emitted yet.',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontFamily: 'monospace',
                        color: theme.mutedForeground,
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    itemCount: node.logs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (context, index) {
                      final line = node.logs[index];
                      final isErr = line.toLowerCase().contains('error') ||
                          line.toLowerCase().contains('fail');
                      final isOk = line.toLowerCase().contains('ok') ||
                          line.toLowerCase().contains('done') ||
                          line.toLowerCase().contains('pass');
                      final prefixColor = isErr
                          ? theme.destructive
                          : (isOk ? ai.emerald : statusColor);

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${(index + 1).toString().padLeft(2, '0')} ',
                            style: TextStyle(
                              fontSize: 11,
                              fontFamily: 'monospace',
                              color: theme.mutedForeground
                                  .withValues(alpha: 0.65),
                            ),
                          ),
                          Text(
                            '▸ ',
                            style: TextStyle(
                              fontSize: 11,
                              fontFamily: 'monospace',
                              color: prefixColor,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              line,
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.35,
                                fontFamily: 'monospace',
                                color: theme.foreground,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// CustomPainter rendering the spatial radar dot grid, curved Cubic Bezier
/// neural beams connecting the central coordinator hub to each specialist node,
/// and animated photon packets streaming along each active or selected beam.
class _SwarmBeamsPainter extends CustomPainter {
  const _SwarmBeamsPainter({
    required this.hubCenter,
    required this.nodeRects,
    required this.agents,
    required this.selectedId,
    required this.hoveredId,
    required this.isWide,
    required this.progress,
    required this.handoffWave,
    required this.theme,
    required this.ai,
  });

  final Offset hubCenter;
  final List<Rect> nodeRects;
  final List<AiAgentNode> agents;
  final String? selectedId;
  final String? hoveredId;
  final bool isWide;
  final double progress;
  final double handoffWave;
  final BitsThemeData theme;
  final AiNeuralColors ai;

  @override
  void paint(Canvas canvas, Size size) {
    final isDark = theme.isDark;

    // 1. Subtle architectural dot grid & concentric telemetry rings
    final dotPaint = Paint()
      ..color = theme.borderStrong.withValues(alpha: isDark ? 0.22 : 0.30);
    const step = 20.0;
    for (double x = step * 0.5; x < size.width; x += step) {
      for (double y = step * 0.5; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 0.9, dotPaint);
      }
    }

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = ai.cyan.withValues(alpha: isDark ? 0.10 : 0.08);
    canvas.drawCircle(hubCenter, 72, ringPaint);
    canvas.drawCircle(hubCenter, 118, ringPaint);

    // 2. Curved Cubic Bezier Energy Beams from Hub to each Agent Node
    for (int i = 0; i < agents.length && i < nodeRects.length; i++) {
      final node = agents[i];
      final rect = nodeRects[i];
      final isSelected = node.id == selectedId;
      final isHovered = node.id == hoveredId;
      final statusColor = _statusColor(node.status, theme, ai);
      final energized = node.isActive || isSelected || isHovered;

      late final Offset start;
      late final Offset end;
      late final Offset c1;
      late final Offset c2;

      if (isWide) {
        final nodeIsLeft = rect.center.dx < hubCenter.dx;
        start = Offset(
          hubCenter.dx + (nodeIsLeft ? -56 : 56),
          hubCenter.dy,
        );
        end = Offset(
          nodeIsLeft ? rect.right : rect.left,
          rect.center.dy,
        );
        final dx = (end.dx - start.dx).abs() * 0.55;
        c1 = Offset(start.dx + (nodeIsLeft ? -dx : dx), start.dy);
        c2 = Offset(end.dx + (nodeIsLeft ? dx : -dx), end.dy);
      } else {
        start = Offset(hubCenter.dx, hubCenter.dy + 44);
        end = Offset(rect.center.dx, rect.top);
        final dy = (end.dy - start.dy) * 0.55;
        c1 = Offset(start.dx, start.dy + dy);
        c2 = Offset(end.dx, end.dy - dy);
      }

      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);

      // Base structural track
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 2.2 : 1.3
          ..color = theme.borderStrong.withValues(
            alpha: energized ? (isDark ? 0.45 : 0.35) : (isDark ? 0.30 : 0.40),
          ),
      );

      // Luminous energy beam pass for active, selected, or hovered nodes
      if (energized || handoffWave > 0.01) {
        final beamRect = Rect.fromPoints(start, end).inflate(24);
        final glowAlpha = isSelected
            ? (isDark ? 0.34 : 0.24)
            : (node.isActive ? (isDark ? 0.24 : 0.16) : 0.14);

        // Soft outer energy bloom
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = isSelected ? 6.5 : 4.5
            ..strokeCap = StrokeCap.round
            ..color = statusColor.withValues(alpha: glowAlpha),
        );

        // Crisp core beam gradient
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = isSelected ? 2.1 : 1.6
            ..strokeCap = StrokeCap.round
            ..shader = LinearGradient(
              colors: [ai.cyan, statusColor],
            ).createShader(beamRect),
        );

        // Animated light-packet dots traveling along exact cubic Bezier curve
        final packetCount =
            node.status == AiAgentNodeStatus.handoff || isSelected ? 2 : 1;
        for (int p = 0; p < packetCount; p++) {
          final offsetPhase = (progress + i * 0.19 + p * 0.5) % 1.0;
          final pt = _evalCubic(start, c1, c2, end, offsetPhase);
          canvas.drawCircle(
            pt,
            isSelected ? 6.0 : 4.8,
            Paint()..color = statusColor.withValues(alpha: 0.32),
          );
          canvas.drawCircle(
            pt,
            isSelected ? 2.8 : 2.3,
            Paint()..color = Colors.white.withValues(alpha: 0.95),
          );
        }

        // Return telemetry pulse for handoff status
        if (node.status == AiAgentNodeStatus.handoff) {
          final revPhase = 1.0 - ((progress * 1.4 + i * 0.2) % 1.0);
          final rpt = _evalCubic(start, c1, c2, end, revPhase);
          canvas.drawCircle(
            rpt,
            5.0,
            Paint()..color = ai.violet.withValues(alpha: 0.36),
          );
          canvas.drawCircle(
            rpt,
            2.2,
            Paint()..color = ai.cyan,
          );
        }
      }

      // Replay handoff burst wave across all beams
      if (handoffWave > 0.01 && handoffWave < 0.99) {
        final wavePt = _evalCubic(start, c1, c2, end, handoffWave);
        final fade = math.sin(handoffWave * math.pi);
        canvas.drawCircle(
          wavePt,
          9.0 * fade,
          Paint()..color = ai.cyan.withValues(alpha: fade * 0.45),
        );
        canvas.drawCircle(
          wavePt,
          3.4 * fade,
          Paint()..color = Colors.white.withValues(alpha: fade),
        );
      }

      // Endpoint anchor socket dot
      canvas.drawCircle(
        end,
        3.0,
        Paint()
          ..color = energized ? statusColor : theme.borderStrong,
      );
    }
  }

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

  @override
  bool shouldRepaint(covariant _SwarmBeamsPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.handoffWave != handoffWave ||
      oldDelegate.selectedId != selectedId ||
      oldDelegate.hoveredId != hoveredId ||
      oldDelegate.hubCenter != hubCenter ||
      oldDelegate.isWide != isWide ||
      oldDelegate.theme != theme;
}

Color _statusColor(
  AiAgentNodeStatus status,
  BitsThemeData theme,
  AiNeuralColors ai,
) =>
    switch (status) {
      AiAgentNodeStatus.idle => theme.mutedForeground,
      AiAgentNodeStatus.thinking => ai.violet,
      AiAgentNodeStatus.executing => ai.cyan,
      AiAgentNodeStatus.handoff => Color.lerp(ai.cyan, ai.emerald, 0.45)!,
      AiAgentNodeStatus.completed => ai.emerald,
      AiAgentNodeStatus.error => theme.destructive,
    };

String _statusLabel(AiAgentNodeStatus status) => switch (status) {
      AiAgentNodeStatus.idle => 'Idle',
      AiAgentNodeStatus.thinking => 'Thinking',
      AiAgentNodeStatus.executing => 'Executing',
      AiAgentNodeStatus.handoff => 'Handoff',
      AiAgentNodeStatus.completed => 'Completed',
      AiAgentNodeStatus.error => 'Error',
    };
