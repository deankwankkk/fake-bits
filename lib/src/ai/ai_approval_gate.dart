import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Risk severity level of an autonomous agent action in [AiApprovalGate].
enum AiRiskLevel {
  low,
  medium,
  high,
  critical,
}

/// Human-in-the-loop decision state for [AiApprovalGate].
enum AiApprovalDecision {
  pending,
  approved,
  allowedAlways,
  rejected,
}

/// Structured blast-radius / side-effect impact item inspected inside
/// [AiApprovalGate].
@immutable
class AiApprovalImpactItem {
  const AiApprovalImpactItem({
    required this.label,
    required this.detail,
    this.isDestructive = false,
  });

  final String label;
  final String detail;
  final bool isDestructive;
}

/// Human-in-the-Loop (HITL) agent risk & command approval gate featuring a
/// risk-tinted rotating perimeter [AiNeuralBorderPainter], scanning top energy
/// beam [AiScanLinePainter], pulsing Risk Radar header, monospace Command
/// Inspection Well with copy action, expandable Blast-Radius checklist, and
/// a Split Tactile Decision Deck that morphs into an Audit Decision Banner.
class AiApprovalGate extends StatefulWidget {
  const AiApprovalGate({
    super.key,
    this.agentName = 'Coding Agent',
    required this.actionTitle,
    required this.command,
    this.targetPath,
    this.riskLevel = AiRiskLevel.medium,
    this.impacts = const [],
    this.decision = AiApprovalDecision.pending,
    this.onDecisionChanged,
  });

  final String agentName;
  final String actionTitle;
  final String command;
  final String? targetPath;
  final AiRiskLevel riskLevel;
  final List<AiApprovalImpactItem> impacts;
  final AiApprovalDecision decision;
  final ValueChanged<AiApprovalDecision>? onDecisionChanged;

  @override
  State<AiApprovalGate> createState() => _AiApprovalGateState();
}

class _AiApprovalGateState extends State<AiApprovalGate>
    with TickerProviderStateMixin {
  late final AnimationController _borderController;
  late final AnimationController _scanController;
  late final AnimationController _radarController;
  late AiApprovalDecision _decision;
  late bool _impactsExpanded;
  bool _copied = false;
  Timer? _copyTimer;

  bool get _isPending => _decision == AiApprovalDecision.pending;

  @override
  void initState() {
    super.initState();
    _decision = widget.decision;
    _impactsExpanded = widget.riskLevel == AiRiskLevel.high ||
        widget.riskLevel == AiRiskLevel.critical ||
        widget.impacts.length <= 3;

    _borderController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    );
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1650),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimations();
  }

  @override
  void didUpdateWidget(covariant AiApprovalGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.decision != widget.decision) {
      _decision = widget.decision;
      _syncAnimations();
    }
  }

  void _syncAnimations() {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final shouldAnimate = _isPending && !reduceMotion;
    if (shouldAnimate) {
      if (!_borderController.isAnimating) _borderController.repeat();
      if (!_scanController.isAnimating) _scanController.repeat();
      if (!_radarController.isAnimating) _radarController.repeat();
    } else {
      if (_borderController.isAnimating) _borderController.stop();
      if (_scanController.isAnimating) _scanController.stop();
      if (_radarController.isAnimating) _radarController.stop();
    }
  }

  @override
  void dispose() {
    _copyTimer?.cancel();
    _borderController.dispose();
    _scanController.dispose();
    _radarController.dispose();
    super.dispose();
  }

  void _setDecision(AiApprovalDecision next) {
    setState(() => _decision = next);
    _syncAnimations();
    widget.onDecisionChanged?.call(next);
  }

  Future<void> _copyCommand() async {
    await Clipboard.setData(ClipboardData(text: widget.command));
    if (!mounted) return;
    setState(() => _copied = true);
    _copyTimer?.cancel();
    _copyTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _copied = false);
      }
    });
  }

  _RiskPalette _paletteFor(BitsThemeData theme, AiNeuralColors ai) {
    final dark = theme.isDark;
    return switch (widget.riskLevel) {
      AiRiskLevel.low => _RiskPalette(
          primary: dark ? const Color(0xFF34D399) : const Color(0xFF059669),
          secondary: ai.cyan,
          label: 'LOW RISK',
          icon: Icons.verified_user_outlined,
        ),
      AiRiskLevel.medium => _RiskPalette(
          primary: dark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
          secondary: dark ? const Color(0xFFF59E0B) : const Color(0xFFB45309),
          label: 'MEDIUM RISK',
          icon: Icons.shield_outlined,
        ),
      AiRiskLevel.high => _RiskPalette(
          primary: dark ? const Color(0xFFFB923C) : const Color(0xFFEA580C),
          secondary: dark ? const Color(0xFFFB7185) : const Color(0xFFE11D48),
          label: 'HIGH RISK',
          icon: Icons.gpp_maybe_outlined,
        ),
      AiRiskLevel.critical => _RiskPalette(
          primary: dark ? const Color(0xFFFB7185) : const Color(0xFFE11D48),
          secondary: dark ? const Color(0xFFF97316) : const Color(0xFFBE123C),
          label: 'CRITICAL RISK',
          icon: Icons.gpp_bad_outlined,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    final risk = _paletteFor(theme, ai);
    final emerald =
        theme.isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final rose =
        theme.isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48);

    final activeAccent = switch (_decision) {
      AiApprovalDecision.pending => risk.primary,
      AiApprovalDecision.approved => emerald,
      AiApprovalDecision.allowedAlways => ai.cyan,
      AiApprovalDecision.rejected => rose,
    };

    final surfaceBg = theme.isDark
        ? Color.lerp(theme.surface, ai.surfaceTint, 0.50)!
        : Color.lerp(theme.surface, ai.surfaceTint, 0.24)!;
    final tintedSurface = Color.lerp(
      surfaceBg,
      activeAccent,
      theme.isDark ? 0.045 : 0.025,
    )!;
    final staticBorder = activeAccent.withValues(
      alpha: _isPending
          ? (theme.isDark ? 0.34 : 0.28)
          : (theme.isDark ? 0.45 : 0.36),
    );

    final perimeterColors = [
      risk.primary,
      risk.secondary,
      risk.primary.withValues(alpha: 0.22),
      risk.primary,
    ];

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _borderController,
        builder: (context, child) {
          return CustomPaint(
            foregroundPainter: _isPending
                ? AiNeuralBorderPainter(
                    progress: _borderController.value,
                    colors: perimeterColors,
                    radius: theme.borderRadiusMd,
                    strokeWidth: 1.6,
                    intensity: theme.isDark ? 0.92 : 0.80,
                  )
                : null,
            child: child,
          );
        },
        child: AnimatedContainer(
          duration: animDuration,
          decoration: BoxDecoration(
            color: tintedSurface,
            borderRadius: theme.borderRadiusMd,
            border: Border.all(color: staticBorder),
            boxShadow: [
              BoxShadow(
                color: activeAccent.withValues(
                  alpha: _isPending
                      ? (theme.isDark ? 0.16 : 0.09)
                      : (theme.isDark ? 0.12 : 0.06),
                ),
                blurRadius: _isPending ? 20 : 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(
              (theme.radiusMd - 1).clamp(0.0, 999.0),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Risk-tinted top scanning energy beam when pending, static hairline when decided
                SizedBox(
                  height: 2,
                  child: _isPending
                      ? AnimatedBuilder(
                          animation: _scanController,
                          builder: (context, _) {
                            return CustomPaint(
                              painter: AiScanLinePainter(
                                progress: _scanController.value,
                                colors: [risk.primary, risk.secondary],
                              ),
                            );
                          },
                        )
                      : Container(
                          color: activeAccent.withValues(
                            alpha: theme.isDark ? 0.72 : 0.65,
                          ),
                        ),
                ),

                // Risk Radar Header + Action Title
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _RiskRadarBadge(
                            risk: risk,
                            isPending: _isPending,
                            radarAnimation: _radarController,
                            theme: theme,
                          ),
                          _AgentIdentityChip(
                            agentName: widget.agentName,
                            theme: theme,
                            ai: ai,
                          ),
                          if (!_isPending)
                            _AuditTimestampPill(
                              accent: activeAccent,
                              theme: theme,
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        widget.actionTitle,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                          letterSpacing: -0.2,
                          color: theme.foreground,
                        ),
                      ),
                    ],
                  ),
                ),

                // Command Inspection Well
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                  child: _CommandInspectionWell(
                    command: widget.command,
                    targetPath: widget.targetPath,
                    accent: activeAccent,
                    copied: _copied,
                    emerald: emerald,
                    onCopy: _copyCommand,
                    theme: theme,
                    ai: ai,
                    animDuration: animDuration,
                  ),
                ),

                // Expandable Blast-Radius / Impact Checklist
                if (widget.impacts.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    child: _ImpactChecklistSection(
                      impacts: widget.impacts,
                      expanded: _impactsExpanded,
                      onToggle: () =>
                          setState(() => _impactsExpanded = !_impactsExpanded),
                      risk: risk,
                      rose: rose,
                      theme: theme,
                      animDuration: animDuration,
                    ),
                  ),

                // Split Tactile Decision Deck -> Audit Decision Banner
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: theme.surfaceElevated.withValues(
                      alpha: theme.isDark ? 0.72 : 0.85,
                    ),
                    border: Border(
                      top: BorderSide(
                        color: theme.border.withValues(alpha: 0.75),
                      ),
                    ),
                  ),
                  child: AnimatedSwitcher(
                    duration: animDuration,
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: _isPending
                        ? _PendingDecisionDeck(
                            key: const ValueKey('pending-deck'),
                            risk: risk,
                            emerald: emerald,
                            rose: rose,
                            theme: theme,
                            ai: ai,
                            animDuration: animDuration,
                            onReject: () =>
                                _setDecision(AiApprovalDecision.rejected),
                            onAllowAlways: () =>
                                _setDecision(AiApprovalDecision.allowedAlways),
                            onApprove: () =>
                                _setDecision(AiApprovalDecision.approved),
                          )
                        : _AuditDecisionBanner(
                            key: ValueKey('audit-${_decision.name}'),
                            decision: _decision,
                            emerald: emerald,
                            rose: rose,
                            theme: theme,
                            ai: ai,
                            animDuration: animDuration,
                            onReopen: () =>
                                _setDecision(AiApprovalDecision.pending),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RiskPalette {
  const _RiskPalette({
    required this.primary,
    required this.secondary,
    required this.label,
    required this.icon,
  });

  final Color primary;
  final Color secondary;
  final String label;
  final IconData icon;
}

class _RiskRadarBadge extends StatelessWidget {
  const _RiskRadarBadge({
    required this.risk,
    required this.isPending,
    required this.radarAnimation,
    required this.theme,
  });

  final _RiskPalette risk;
  final bool isPending;
  final Animation<double> radarAnimation;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: risk.primary.withValues(alpha: theme.isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: risk.primary.withValues(alpha: theme.isDark ? 0.45 : 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: AnimatedBuilder(
              animation: radarAnimation,
              builder: (context, _) {
                return CustomPaint(
                  painter: _RadarDotPainter(
                    progress: isPending ? radarAnimation.value : 0.0,
                    color: risk.primary,
                    active: isPending,
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 6),
          Text(
            risk.label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.75,
              color: risk.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _RadarDotPainter extends CustomPainter {
  const _RadarDotPainter({
    required this.progress,
    required this.color,
    required this.active,
  });

  final double progress;
  final Color color;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.shortestSide * 0.5;

    if (active) {
      final ringR = 2.6 + (maxR - 2.6) * progress;
      final ringAlpha = (1.0 - progress).clamp(0.0, 1.0) * 0.65;
      canvas.drawCircle(
        center,
        ringR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = color.withValues(alpha: ringAlpha)
          ..isAntiAlias = true,
      );

      final pulse = 0.5 + 0.5 * math.sin(progress * math.pi * 2.0);
      canvas.drawCircle(
        center,
        3.2 + 0.6 * pulse,
        Paint()
          ..color = color.withValues(alpha: 0.25)
          ..isAntiAlias = true,
      );
    }

    canvas.drawCircle(
      center,
      2.8,
      Paint()
        ..color = color
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarDotPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.active != active;
}

class _AgentIdentityChip extends StatelessWidget {
  const _AgentIdentityChip({
    required this.agentName,
    required this.theme,
    required this.ai,
  });

  final String agentName;
  final BitsThemeData theme;
  final AiNeuralColors ai;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.surfaceElevated,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: theme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.smart_toy_outlined, size: 12, color: ai.cyan),
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 180),
            child: Text(
              agentName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: theme.foreground.withValues(alpha: 0.88),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuditTimestampPill extends StatelessWidget {
  const _AuditTimestampPill({
    required this.accent,
    required this.theme,
  });

  final Color accent;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: theme.isDark ? 0.14 : 0.09),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: accent.withValues(alpha: theme.isDark ? 0.34 : 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.history_toggle_off_rounded, size: 11.5, color: accent),
          const SizedBox(width: 4),
          Text(
            'AUDIT · JUST NOW',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.55,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _CommandInspectionWell extends StatefulWidget {
  const _CommandInspectionWell({
    required this.command,
    required this.targetPath,
    required this.accent,
    required this.copied,
    required this.emerald,
    required this.onCopy,
    required this.theme,
    required this.ai,
    required this.animDuration,
  });

  final String command;
  final String? targetPath;
  final Color accent;
  final bool copied;
  final Color emerald;
  final VoidCallback onCopy;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final Duration animDuration;

  @override
  State<_CommandInspectionWell> createState() => _CommandInspectionWellState();
}

class _CommandInspectionWellState extends State<_CommandInspectionWell> {
  bool _copyHovered = false;

  @override
  Widget build(BuildContext context) {
    final wellBg = widget.theme.isDark
        ? Color.lerp(widget.theme.background, Colors.black, 0.32)!
        : Color.lerp(widget.theme.background, widget.theme.surfaceElevated, 0.55)!;

    final copyColor =
        widget.copied ? widget.emerald : widget.theme.mutedForeground;

    return Container(
      decoration: BoxDecoration(
        color: wellBg,
        borderRadius: widget.theme.borderRadiusSm,
        border: Border.all(
          color: Color.lerp(
            widget.theme.border,
            widget.accent,
            widget.theme.isDark ? 0.22 : 0.16,
          )!,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          (widget.theme.radiusSm - 1).clamp(0.0, 999.0),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Command Well Meta Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: widget.theme.surfaceElevated.withValues(
                  alpha: widget.theme.isDark ? 0.55 : 0.72,
                ),
                border: Border(
                  bottom: BorderSide(
                    color: widget.theme.border.withValues(alpha: 0.65),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.terminal_rounded,
                    size: 13,
                    color: widget.accent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'COMMAND',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: widget.theme.mutedForeground,
                    ),
                  ),
                  if (widget.targetPath != null &&
                      widget.targetPath!.trim().isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: widget.theme.surface.withValues(
                              alpha: widget.theme.isDark ? 0.75 : 0.92,
                            ),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: widget.theme.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.folder_open_rounded,
                                size: 11,
                                color: widget.ai.cyan,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  widget.targetPath!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 10.5,
                                    color: widget.theme.foreground
                                        .withValues(alpha: 0.85),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ] else
                    const Spacer(),
                  if (widget.targetPath != null &&
                      widget.targetPath!.trim().isNotEmpty)
                    const SizedBox(width: 8),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    onEnter: (_) => setState(() => _copyHovered = true),
                    onExit: (_) => setState(() => _copyHovered = false),
                    child: GestureDetector(
                      onTap: widget.onCopy,
                      child: AnimatedContainer(
                        duration: widget.animDuration,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: widget.copied
                              ? widget.emerald.withValues(
                                  alpha: widget.theme.isDark ? 0.18 : 0.12,
                                )
                              : (_copyHovered
                                  ? widget.theme.surfaceHover
                                  : widget.theme.surfaceHover
                                      .withValues(alpha: 0.0)),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: widget.copied
                                ? widget.emerald.withValues(alpha: 0.40)
                                : widget.theme.border
                                    .withValues(alpha: _copyHovered ? 0.9 : 0.0),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              widget.copied
                                  ? Icons.check_rounded
                                  : Icons.content_copy_rounded,
                              size: 11.5,
                              color: copyColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              widget.copied ? 'Copied' : 'Copy',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: copyColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Highlighted Monospace Command Line
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 3, color: widget.accent),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 10,
                      ),
                      child: RichText(
                        text: _highlightCommand(
                          widget.command,
                          widget.theme,
                          widget.ai,
                          widget.accent,
                        ),
                      ),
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

  TextSpan _highlightCommand(
    String command,
    BitsThemeData theme,
    AiNeuralColors ai,
    Color accent,
  ) {
    const monoFallback = [
      'SF Mono',
      'Menlo',
      'JetBrains Mono',
      'Consolas',
    ];
    final baseStyle = TextStyle(
      fontFamily: 'monospace',
      fontFamilyFallback: monoFallback,
      fontSize: 12,
      height: 1.5,
      color: theme.foreground,
    );

    final flagColor = theme.isDark
        ? Color.lerp(accent, Colors.white, 0.25)!
        : Color.lerp(accent, const Color(0xFF7C2D12), 0.22)!;
    final verbColor = theme.isDark
        ? Color.lerp(ai.cyan, Colors.white, 0.25)!
        : Color.lerp(ai.cyan, const Color(0xFF0C4A6E), 0.35)!;
    final stringColor =
        theme.isDark ? const Color(0xFF34D399) : const Color(0xFF047857);

    final spans = <TextSpan>[
      TextSpan(
        text: r'$ ',
        style: baseStyle.copyWith(
          color: accent,
          fontWeight: FontWeight.w700,
        ),
      ),
    ];

    final tokenRegex = RegExp(r'''"[^"]*"|'[^']*'|\s+|\S+''');
    bool firstWordSeen = false;

    for (final match in tokenRegex.allMatches(command)) {
      final token = match.group(0)!;
      if (token.trim().isEmpty) {
        spans.add(TextSpan(text: token, style: baseStyle));
        continue;
      }

      if (!firstWordSeen) {
        firstWordSeen = true;
        spans.add(
          TextSpan(
            text: token,
            style: baseStyle.copyWith(
              color: verbColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      } else if ((token.startsWith('"') && token.endsWith('"')) ||
          (token.startsWith("'") && token.endsWith("'"))) {
        spans.add(
          TextSpan(
            text: token,
            style: baseStyle.copyWith(color: stringColor),
          ),
        );
      } else if (token.startsWith('-')) {
        spans.add(
          TextSpan(
            text: token,
            style: baseStyle.copyWith(
              color: flagColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      } else if (token == '|' || token == '&&' || token == ';') {
        spans.add(
          TextSpan(
            text: token,
            style: baseStyle.copyWith(
              color: ai.violet,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
        firstWordSeen = false;
      } else {
        spans.add(TextSpan(text: token, style: baseStyle));
      }
    }

    return TextSpan(style: baseStyle, children: spans);
  }
}

class _ImpactChecklistSection extends StatelessWidget {
  const _ImpactChecklistSection({
    required this.impacts,
    required this.expanded,
    required this.onToggle,
    required this.risk,
    required this.rose,
    required this.theme,
    required this.animDuration,
  });

  final List<AiApprovalImpactItem> impacts;
  final bool expanded;
  final VoidCallback onToggle;
  final _RiskPalette risk;
  final Color rose;
  final BitsThemeData theme;
  final Duration animDuration;

  @override
  Widget build(BuildContext context) {
    final destructiveCount = impacts.where((i) => i.isDestructive).length;

    return Container(
      decoration: BoxDecoration(
        color: theme.surfaceElevated.withValues(
          alpha: theme.isDark ? 0.48 : 0.62,
        ),
        borderRadius: theme.borderRadiusSm,
        border: Border.all(color: theme.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          (theme.radiusSm - 1).clamp(0.0, 999.0),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: onToggle,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(risk.icon, size: 14, color: risk.primary),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Blast Radius & Impact',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: theme.foreground,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: theme.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: theme.border),
                              ),
                              child: Text(
                                '${impacts.length}',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: theme.mutedForeground,
                                ),
                              ),
                            ),
                            if (destructiveCount > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: rose.withValues(
                                    alpha: theme.isDark ? 0.20 : 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: rose.withValues(alpha: 0.42),
                                  ),
                                ),
                                child: Text(
                                  '$destructiveCount destructive',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: rose,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      AnimatedRotation(
                        duration: animDuration,
                        turns: expanded ? 0.5 : 0.0,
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
            AnimatedCrossFade(
              duration: animDuration,
              sizeCurve: Curves.easeOutCubic,
              crossFadeState: expanded
                  ? CrossFadeState.showFirst
                  : CrossFadeState.showSecond,
              firstChild: Container(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: theme.border.withValues(alpha: 0.7)),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (int i = 0; i < impacts.length; i++) ...[
                      if (i > 0) const SizedBox(height: 6),
                      _ImpactItemRow(
                        item: impacts[i],
                        risk: risk,
                        rose: rose,
                        theme: theme,
                      ),
                    ],
                  ],
                ),
              ),
              secondChild: const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImpactItemRow extends StatelessWidget {
  const _ImpactItemRow({
    required this.item,
    required this.risk,
    required this.rose,
    required this.theme,
  });

  final AiApprovalImpactItem item;
  final _RiskPalette risk;
  final Color rose;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    final accent = item.isDestructive ? rose : risk.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6.5),
      decoration: BoxDecoration(
        color: item.isDestructive
            ? rose.withValues(alpha: theme.isDark ? 0.11 : 0.07)
            : theme.surface.withValues(alpha: theme.isDark ? 0.55 : 0.85),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: item.isDestructive
              ? rose.withValues(alpha: theme.isDark ? 0.35 : 0.28)
              : theme.border.withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              item.isDestructive
                  ? Icons.warning_amber_rounded
                  : Icons.layers_outlined,
              size: 14,
              color: accent,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      item.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: item.isDestructive ? rose : theme.foreground,
                      ),
                    ),
                    if (item.isDestructive)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: rose.withValues(
                            alpha: theme.isDark ? 0.22 : 0.14,
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'DESTRUCTIVE',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: rose,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  item.detail,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    color: theme.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingDecisionDeck extends StatelessWidget {
  const _PendingDecisionDeck({
    super.key,
    required this.risk,
    required this.emerald,
    required this.rose,
    required this.theme,
    required this.ai,
    required this.animDuration,
    required this.onReject,
    required this.onAllowAlways,
    required this.onApprove,
  });

  final _RiskPalette risk;
  final Color emerald;
  final Color rose;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final Duration animDuration;
  final VoidCallback onReject;
  final VoidCallback onAllowAlways;
  final VoidCallback onApprove;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _GateOutlineAction(
              label: 'Reject',
              icon: Icons.block_rounded,
              accent: rose,
              onTap: onReject,
              theme: theme,
              animDuration: animDuration,
            ),
            _GateOutlineAction(
              label: 'Allow Always',
              icon: Icons.verified_outlined,
              accent: ai.cyan,
              onTap: onAllowAlways,
              theme: theme,
              animDuration: animDuration,
            ),
          ],
        ),
        _GatePrimaryApproveButton(
          onTap: onApprove,
          emerald: emerald,
          ai: ai,
          theme: theme,
          animDuration: animDuration,
        ),
      ],
    );
  }
}

class _GateOutlineAction extends StatefulWidget {
  const _GateOutlineAction({
    required this.label,
    required this.icon,
    required this.accent,
    required this.onTap,
    required this.theme,
    required this.animDuration,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;
  final BitsThemeData theme;
  final Duration animDuration;

  @override
  State<_GateOutlineAction> createState() => _GateOutlineActionState();
}

class _GateOutlineActionState extends State<_GateOutlineAction> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: widget.animDuration,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7.5),
          decoration: BoxDecoration(
            color: widget.accent.withValues(
              alpha: _hovered ? (widget.theme.isDark ? 0.18 : 0.12) : 0.0,
            ),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: widget.accent.withValues(alpha: _hovered ? 0.56 : 0.34),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 13.5, color: widget.accent),
              const SizedBox(width: 5),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: widget.accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GatePrimaryApproveButton extends StatefulWidget {
  const _GatePrimaryApproveButton({
    required this.onTap,
    required this.emerald,
    required this.ai,
    required this.theme,
    required this.animDuration,
  });

  final VoidCallback onTap;
  final Color emerald;
  final AiNeuralColors ai;
  final BitsThemeData theme;
  final Duration animDuration;

  @override
  State<_GatePrimaryApproveButton> createState() =>
      _GatePrimaryApproveButtonState();
}

class _GatePrimaryApproveButtonState extends State<_GatePrimaryApproveButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final start = Color.lerp(widget.emerald, widget.ai.cyan, 0.25)!;
    final end = Color.lerp(widget.ai.cyan, widget.ai.violet, 0.28)!;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: widget.animDuration,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [start, end],
            ),
            boxShadow: [
              BoxShadow(
                color: start.withValues(
                  alpha: _hovered
                      ? (widget.theme.isDark ? 0.44 : 0.34)
                      : (widget.theme.isDark ? 0.26 : 0.18),
                ),
                blurRadius: _hovered ? 16 : 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shield_rounded, size: 14, color: Colors.white),
              SizedBox(width: 6),
              Text(
                'Approve Action',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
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

class _AuditDecisionBanner extends StatefulWidget {
  const _AuditDecisionBanner({
    super.key,
    required this.decision,
    required this.emerald,
    required this.rose,
    required this.theme,
    required this.ai,
    required this.animDuration,
    required this.onReopen,
  });

  final AiApprovalDecision decision;
  final Color emerald;
  final Color rose;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final Duration animDuration;
  final VoidCallback onReopen;

  @override
  State<_AuditDecisionBanner> createState() => _AuditDecisionBannerState();
}

class _AuditDecisionBannerState extends State<_AuditDecisionBanner> {
  bool _reopenHovered = false;

  @override
  Widget build(BuildContext context) {
    final (accent, icon, headline) = switch (widget.decision) {
      AiApprovalDecision.approved => (
          widget.emerald,
          Icons.check_circle_rounded,
          'APPROVED BY USER · JUST NOW',
        ),
      AiApprovalDecision.allowedAlways => (
          widget.ai.cyan,
          Icons.verified_rounded,
          'ALLOWED ALWAYS · POLICY SAVED',
        ),
      AiApprovalDecision.rejected => (
          widget.rose,
          Icons.cancel_rounded,
          'REJECTED BY USER · ACTION BLOCKED',
        ),
      AiApprovalDecision.pending => (
          widget.ai.cyan,
          Icons.pending_rounded,
          'PENDING APPROVAL',
        ),
    };

    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: widget.theme.isDark ? 0.20 : 0.14),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 14, color: accent),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            headline,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.65,
              color: accent,
            ),
          ),
        ),
        const SizedBox(width: 8),
        MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _reopenHovered = true),
          onExit: (_) => setState(() => _reopenHovered = false),
          child: GestureDetector(
            onTap: widget.onReopen,
            child: AnimatedContainer(
              duration: widget.animDuration,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
              decoration: BoxDecoration(
                color: widget.theme.mutedForeground.withValues(
                  alpha: _reopenHovered ? 0.14 : 0.0,
                ),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: widget.theme.border.withValues(
                    alpha: _reopenHovered ? 1.0 : 0.8,
                  ),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.undo_rounded,
                    size: 12,
                    color: widget.theme.mutedForeground,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Reopen',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: widget.theme.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
