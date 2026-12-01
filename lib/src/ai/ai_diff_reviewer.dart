import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Semantic kind of a single line inside an [AiDiffHunk].
enum AiDiffLineKind {
  context,
  added,
  removed,
}

/// Review decision state for a single [AiDiffHunk] in [AiDiffReviewer].
enum AiDiffHunkDecision {
  pending,
  accepted,
  rejected,
}

/// Visual presentation layout for [AiDiffReviewer].
enum AiDiffViewMode {
  unified,
  split,
}

/// Single line inside an [AiDiffHunk] with optional old/new line numbers.
@immutable
class AiDiffLine {
  const AiDiffLine({
    required this.kind,
    this.oldLineNumber,
    this.newLineNumber,
    required this.content,
  });

  final AiDiffLineKind kind;
  final int? oldLineNumber;
  final int? newLineNumber;
  final String content;
}

/// Floating reviewable code diff hunk with range header, optional AI rationale,
/// and ordered [AiDiffLine] entries.
@immutable
class AiDiffHunk {
  const AiDiffHunk({
    required this.id,
    required this.header,
    this.summary,
    required this.lines,
  });

  final String id;
  final String header;
  final String? summary;
  final List<AiDiffLine> lines;
}

/// Cursor / Copilot-style inline AI code diff reviewer featuring a Neural Diff
/// Header, per-hunk floating review cards with instant Accept/Reject/Reset
/// controls, Unified & Split view modes, and a glowing bottom Decision Dock.
class AiDiffReviewer extends StatefulWidget {
  const AiDiffReviewer({
    super.key,
    required this.filename,
    this.language = 'dart',
    required this.hunks,
    this.initialMode = AiDiffViewMode.unified,
    this.onDecisionChanged,
    this.onAcceptAll,
    this.onRejectAll,
  });

  final String filename;
  final String language;
  final List<AiDiffHunk> hunks;
  final AiDiffViewMode initialMode;
  final void Function(String hunkId, AiDiffHunkDecision decision)?
      onDecisionChanged;
  final VoidCallback? onAcceptAll;
  final VoidCallback? onRejectAll;

  @override
  State<AiDiffReviewer> createState() => _AiDiffReviewerState();
}

class _AiDiffReviewerState extends State<AiDiffReviewer> {
  late AiDiffViewMode _mode;
  final Map<String, AiDiffHunkDecision> _decisions = {};
  final Set<String> _collapsedHunks = {};

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _syncHunks();
  }

  @override
  void didUpdateWidget(covariant AiDiffReviewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMode != widget.initialMode) {
      _mode = widget.initialMode;
    }
    _syncHunks();
  }

  void _syncHunks() {
    final validIds = <String>{};
    for (final hunk in widget.hunks) {
      validIds.add(hunk.id);
      _decisions.putIfAbsent(hunk.id, () => AiDiffHunkDecision.pending);
    }
    _decisions.removeWhere((key, _) => !validIds.contains(key));
    _collapsedHunks.removeWhere((id) => !validIds.contains(id));
  }

  AiDiffHunkDecision _decisionFor(String hunkId) =>
      _decisions[hunkId] ?? AiDiffHunkDecision.pending;

  void _setHunkDecision(String hunkId, AiDiffHunkDecision decision) {
    setState(() {
      _decisions[hunkId] = decision;
      if (decision == AiDiffHunkDecision.pending) {
        _collapsedHunks.remove(hunkId);
      } else {
        _collapsedHunks.add(hunkId);
      }
    });
    widget.onDecisionChanged?.call(hunkId, decision);
  }

  void _toggleHunkCollapsed(String hunkId) {
    setState(() {
      if (_collapsedHunks.contains(hunkId)) {
        _collapsedHunks.remove(hunkId);
      } else {
        _collapsedHunks.add(hunkId);
      }
    });
  }

  void _handleAcceptAll() {
    setState(() {
      for (final hunk in widget.hunks) {
        _decisions[hunk.id] = AiDiffHunkDecision.accepted;
        _collapsedHunks.add(hunk.id);
      }
    });
    for (final hunk in widget.hunks) {
      widget.onDecisionChanged?.call(hunk.id, AiDiffHunkDecision.accepted);
    }
    widget.onAcceptAll?.call();
  }

  void _handleRejectAll() {
    setState(() {
      for (final hunk in widget.hunks) {
        _decisions[hunk.id] = AiDiffHunkDecision.rejected;
        _collapsedHunks.add(hunk.id);
      }
    });
    for (final hunk in widget.hunks) {
      widget.onDecisionChanged?.call(hunk.id, AiDiffHunkDecision.rejected);
    }
    widget.onRejectAll?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    int totalAdded = 0;
    int totalRemoved = 0;
    int acceptedCount = 0;
    int rejectedCount = 0;

    for (final hunk in widget.hunks) {
      for (final line in hunk.lines) {
        if (line.kind == AiDiffLineKind.added) totalAdded++;
        if (line.kind == AiDiffLineKind.removed) totalRemoved++;
      }
      final decision = _decisionFor(hunk.id);
      if (decision == AiDiffHunkDecision.accepted) acceptedCount++;
      if (decision == AiDiffHunkDecision.rejected) rejectedCount++;
    }

    final totalHunks = widget.hunks.length;
    final reviewedCount = acceptedCount + rejectedCount;
    final pendingCount = (totalHunks - reviewedCount).clamp(0, totalHunks);

    final emerald =
        theme.isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final rose =
        theme.isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48);

    final shellBg = theme.isDark
        ? Color.lerp(theme.background, ai.surfaceTint, 0.58)!
        : Color.lerp(theme.surface, ai.surfaceTint, 0.28)!;
    final headerBg = theme.isDark
        ? Color.lerp(theme.surfaceElevated, ai.surfaceTint, 0.45)!
        : Color.lerp(theme.surfaceElevated, ai.surfaceTint, 0.35)!;
    final borderColor = Color.lerp(
      theme.border,
      ai.cyan,
      theme.isDark ? 0.20 : 0.14,
    )!;

    return Container(
      decoration: BoxDecoration(
        color: shellBg,
        borderRadius: theme.borderRadiusMd,
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: (theme.isDark ? Colors.black : ai.cyan).withValues(
              alpha: theme.isDark ? 0.28 : 0.07,
            ),
            blurRadius: theme.isDark ? 18 : 14,
            offset: const Offset(0, 5),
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
            // 1.5px Neural Prism hairline across top edge
            Container(
              height: 1.5,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [ai.cyan, ai.violet, ai.emerald],
                ),
              ),
            ),

            // Top Neural Diff Header
            _NeuralDiffHeader(
              filename: widget.filename,
              language: widget.language,
              totalAdded: totalAdded,
              totalRemoved: totalRemoved,
              reviewedCount: reviewedCount,
              totalHunks: totalHunks,
              mode: _mode,
              onModeChanged: (next) => setState(() => _mode = next),
              headerBg: headerBg,
              borderColor: borderColor,
              emerald: emerald,
              rose: rose,
              theme: theme,
              ai: ai,
              animDuration: animDuration,
            ),

            // Floating Hunk Cards body
            Padding(
              padding: const EdgeInsets.all(12),
              child: widget.hunks.isEmpty
                  ? _EmptyDiffNotice(theme: theme, ai: ai)
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < widget.hunks.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          _DiffHunkCard(
                            hunk: widget.hunks[i],
                            decision: _decisionFor(widget.hunks[i].id),
                            collapsed:
                                _collapsedHunks.contains(widget.hunks[i].id),
                            mode: _mode,
                            onAccept: () => _setHunkDecision(
                              widget.hunks[i].id,
                              AiDiffHunkDecision.accepted,
                            ),
                            onReject: () => _setHunkDecision(
                              widget.hunks[i].id,
                              AiDiffHunkDecision.rejected,
                            ),
                            onReset: () => _setHunkDecision(
                              widget.hunks[i].id,
                              AiDiffHunkDecision.pending,
                            ),
                            onToggleCollapsed: () =>
                                _toggleHunkCollapsed(widget.hunks[i].id),
                            emerald: emerald,
                            rose: rose,
                            theme: theme,
                            ai: ai,
                            animDuration: animDuration,
                          ),
                        ],
                      ],
                    ),
            ),

            // Bottom Floating Decision Dock
            _DecisionDock(
              pendingCount: pendingCount,
              acceptedCount: acceptedCount,
              rejectedCount: rejectedCount,
              totalHunks: totalHunks,
              onAcceptAll: _handleAcceptAll,
              onRejectAll: _handleRejectAll,
              dockBg: headerBg,
              borderColor: borderColor,
              emerald: emerald,
              rose: rose,
              theme: theme,
              ai: ai,
              animDuration: animDuration,
            ),
          ],
        ),
      ),
    );
  }
}

class _NeuralDiffHeader extends StatelessWidget {
  const _NeuralDiffHeader({
    required this.filename,
    required this.language,
    required this.totalAdded,
    required this.totalRemoved,
    required this.reviewedCount,
    required this.totalHunks,
    required this.mode,
    required this.onModeChanged,
    required this.headerBg,
    required this.borderColor,
    required this.emerald,
    required this.rose,
    required this.theme,
    required this.ai,
    required this.animDuration,
  });

  final String filename;
  final String language;
  final int totalAdded;
  final int totalRemoved;
  final int reviewedCount;
  final int totalHunks;
  final AiDiffViewMode mode;
  final ValueChanged<AiDiffViewMode> onModeChanged;
  final Color headerBg;
  final Color borderColor;
  final Color emerald;
  final Color rose;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final Duration animDuration;

  @override
  Widget build(BuildContext context) {
    final allReviewed = totalHunks > 0 && reviewedCount == totalHunks;
    final progressAccent = allReviewed ? emerald : ai.cyan;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: headerBg,
        border: Border(
          bottom: BorderSide(color: borderColor.withValues(alpha: 0.75)),
        ),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      ai.cyan.withValues(alpha: theme.isDark ? 0.24 : 0.16),
                      ai.violet.withValues(alpha: theme.isDark ? 0.22 : 0.14),
                    ],
                  ),
                  border: Border.all(
                    color: ai.cyan.withValues(alpha: theme.isDark ? 0.36 : 0.26),
                  ),
                ),
                child: Icon(
                  Icons.difference_rounded,
                  size: 14,
                  color: theme.isDark
                      ? Color.lerp(ai.cyan, Colors.white, 0.25)!
                      : Color.lerp(ai.cyan, const Color(0xFF0C4A6E), 0.30)!,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  filename,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontFamilyFallback: const [
                      'SF Mono',
                      'Menlo',
                      'JetBrains Mono',
                      'Consolas',
                    ],
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: theme.foreground,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.surface.withValues(
                    alpha: theme.isDark ? 0.72 : 0.9,
                  ),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: theme.border),
                ),
                child: Text(
                  language.toUpperCase(),
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: theme.mutedForeground,
                  ),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _DiffDeltaPill(
                label: '+$totalAdded',
                color: emerald,
                isDark: theme.isDark,
              ),
              _DiffDeltaPill(
                label: '-$totalRemoved',
                color: rose,
                isDark: theme.isDark,
              ),
              AnimatedContainer(
                duration: animDuration,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: progressAccent.withValues(
                    alpha: theme.isDark ? 0.16 : 0.10,
                  ),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: progressAccent.withValues(
                      alpha: theme.isDark ? 0.36 : 0.28,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      allReviewed
                          ? Icons.check_circle_rounded
                          : Icons.pending_actions_rounded,
                      size: 12,
                      color: progressAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$reviewedCount/$totalHunks reviewed',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: progressAccent,
                      ),
                    ),
                  ],
                ),
              ),
              _ViewModeSwitch(
                mode: mode,
                onChanged: onModeChanged,
                theme: theme,
                ai: ai,
                animDuration: animDuration,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DiffDeltaPill extends StatelessWidget {
  const _DiffDeltaPill({
    required this.label,
    required this.color,
    required this.isDark,
  });

  final String label;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.11),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.32 : 0.24),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _ViewModeSwitch extends StatelessWidget {
  const _ViewModeSwitch({
    required this.mode,
    required this.onChanged,
    required this.theme,
    required this.ai,
    required this.animDuration,
  });

  final AiDiffViewMode mode;
  final ValueChanged<AiDiffViewMode> onChanged;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final Duration animDuration;

  @override
  Widget build(BuildContext context) {
    final trackBg = theme.isDark
        ? theme.background.withValues(alpha: 0.78)
        : theme.surface.withValues(alpha: 0.85);

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModeSegment(
            label: 'Unified',
            icon: Icons.view_stream_rounded,
            selected: mode == AiDiffViewMode.unified,
            onTap: () => onChanged(AiDiffViewMode.unified),
            theme: theme,
            ai: ai,
            animDuration: animDuration,
          ),
          _ModeSegment(
            label: 'Split',
            icon: Icons.vertical_split_rounded,
            selected: mode == AiDiffViewMode.split,
            onTap: () => onChanged(AiDiffViewMode.split),
            theme: theme,
            ai: ai,
            animDuration: animDuration,
          ),
        ],
      ),
    );
  }
}

class _ModeSegment extends StatefulWidget {
  const _ModeSegment({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.theme,
    required this.ai,
    required this.animDuration,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final Duration animDuration;

  @override
  State<_ModeSegment> createState() => _ModeSegmentState();
}

class _ModeSegmentState extends State<_ModeSegment> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final activeBg = widget.theme.isDark
        ? Color.lerp(widget.theme.surfaceElevated, widget.ai.cyan, 0.22)!
        : Color.lerp(widget.theme.surfaceElevated, widget.ai.cyan, 0.14)!;
    final inactiveBg = _hovered
        ? widget.theme.surfaceHover.withValues(alpha: 0.65)
        : activeBg.withValues(alpha: 0.0);

    final fg = widget.selected
        ? (widget.theme.isDark
            ? Color.lerp(widget.ai.cyan, Colors.white, 0.35)!
            : Color.lerp(widget.ai.cyan, widget.theme.foreground, 0.45)!)
        : widget.theme.mutedForeground;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: widget.animDuration,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: widget.selected ? activeBg : inactiveBg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: widget.selected
                  ? widget.ai.cyan.withValues(
                      alpha: widget.theme.isDark ? 0.35 : 0.25,
                    )
                  : widget.ai.cyan.withValues(alpha: 0.0),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 12, color: fg),
              const SizedBox(width: 4),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight:
                      widget.selected ? FontWeight.w700 : FontWeight.w500,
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

class _DiffHunkCard extends StatelessWidget {
  const _DiffHunkCard({
    required this.hunk,
    required this.decision,
    required this.collapsed,
    required this.mode,
    required this.onAccept,
    required this.onReject,
    required this.onReset,
    required this.onToggleCollapsed,
    required this.emerald,
    required this.rose,
    required this.theme,
    required this.ai,
    required this.animDuration,
  });

  final AiDiffHunk hunk;
  final AiDiffHunkDecision decision;
  final bool collapsed;
  final AiDiffViewMode mode;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onReset;
  final VoidCallback onToggleCollapsed;
  final Color emerald;
  final Color rose;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final Duration animDuration;

  @override
  Widget build(BuildContext context) {
    final isAccepted = decision == AiDiffHunkDecision.accepted;
    final isRejected = decision == AiDiffHunkDecision.rejected;
    final isResolved = isAccepted || isRejected;

    final int addedCount =
        hunk.lines.where((l) => l.kind == AiDiffLineKind.added).length;
    final int removedCount =
        hunk.lines.where((l) => l.kind == AiDiffLineKind.removed).length;

    final cardBg = switch (decision) {
      AiDiffHunkDecision.pending => theme.surface,
      AiDiffHunkDecision.accepted => Color.lerp(
          theme.surface,
          emerald,
          theme.isDark ? 0.07 : 0.04,
        )!,
      AiDiffHunkDecision.rejected => Color.lerp(
          theme.surface,
          rose,
          theme.isDark ? 0.07 : 0.04,
        )!,
    };

    final cardBorder = switch (decision) {
      AiDiffHunkDecision.pending => Color.lerp(
          theme.border,
          ai.violet,
          theme.isDark ? 0.16 : 0.12,
        )!,
      AiDiffHunkDecision.accepted => emerald.withValues(
          alpha: theme.isDark ? 0.48 : 0.40,
        ),
      AiDiffHunkDecision.rejected => rose.withValues(
          alpha: theme.isDark ? 0.48 : 0.40,
        ),
    };

    final headerBg = switch (decision) {
      AiDiffHunkDecision.pending => Color.lerp(
          theme.surfaceElevated,
          ai.surfaceTint,
          theme.isDark ? 0.35 : 0.25,
        )!,
      AiDiffHunkDecision.accepted => Color.lerp(
          theme.surfaceElevated,
          emerald,
          theme.isDark ? 0.14 : 0.09,
        )!,
      AiDiffHunkDecision.rejected => Color.lerp(
          theme.surfaceElevated,
          rose,
          theme.isDark ? 0.14 : 0.09,
        )!,
    };

    final glowShadowColor = switch (decision) {
      AiDiffHunkDecision.pending =>
        theme.foreground.withValues(alpha: theme.isDark ? 0.14 : 0.04),
      AiDiffHunkDecision.accepted =>
        emerald.withValues(alpha: theme.isDark ? 0.16 : 0.09),
      AiDiffHunkDecision.rejected =>
        rose.withValues(alpha: theme.isDark ? 0.16 : 0.09),
    };

    return AnimatedContainer(
      duration: animDuration,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: theme.borderRadiusSm,
        border: Border.all(color: cardBorder),
        boxShadow: [
          BoxShadow(
            color: glowShadowColor,
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          (theme.radiusSm - 1).clamp(0.0, 999.0),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hunk Action Header
            AnimatedContainer(
              duration: animDuration,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: headerBg,
                border: Border(
                  bottom: BorderSide(
                    color: cardBorder.withValues(alpha: 0.65),
                  ),
                ),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // Range + AI rationale + status stamp
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: theme.surface.withValues(
                              alpha: theme.isDark ? 0.8 : 0.92,
                            ),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: theme.border),
                          ),
                          child: Text(
                            hunk.header,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: ai.cyan,
                            ),
                          ),
                        ),
                        if (hunk.summary != null &&
                            hunk.summary!.trim().isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: ai.violet.withValues(
                                alpha: theme.isDark ? 0.16 : 0.10,
                              ),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: ai.violet.withValues(
                                  alpha: theme.isDark ? 0.34 : 0.24,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 11,
                                  color: ai.violet,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    hunk.summary!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: theme.isDark
                                          ? Color.lerp(
                                              ai.violet,
                                              Colors.white,
                                              0.42,
                                            )!
                                          : Color.lerp(
                                              ai.violet,
                                              theme.foreground,
                                              0.42,
                                            )!,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (isResolved)
                          _DecisionStamp(
                            label: isAccepted ? 'APPLIED' : 'DISCARDED',
                            icon: isAccepted
                                ? Icons.check_rounded
                                : Icons.close_rounded,
                            color: isAccepted ? emerald : rose,
                            isDark: theme.isDark,
                          ),
                      ],
                    ),
                  ),

                  // Instant Per-Hunk Action micro-buttons
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (!isResolved) ...[
                        _HunkMicroButton(
                          label: 'Reject',
                          icon: Icons.close_rounded,
                          accent: rose,
                          filled: false,
                          onTap: onReject,
                          theme: theme,
                          animDuration: animDuration,
                        ),
                        _HunkMicroButton(
                          label: 'Accept',
                          icon: Icons.check_rounded,
                          accent: emerald,
                          filled: true,
                          onTap: onAccept,
                          theme: theme,
                          animDuration: animDuration,
                        ),
                      ] else ...[
                        _HunkMicroButton(
                          label: 'Reset',
                          icon: Icons.undo_rounded,
                          accent: theme.mutedForeground,
                          filled: false,
                          onTap: onReset,
                          theme: theme,
                          animDuration: animDuration,
                        ),
                        _HunkMicroButton(
                          label: collapsed ? 'Show' : 'Hide',
                          icon: collapsed
                              ? Icons.unfold_more_rounded
                              : Icons.unfold_less_rounded,
                          accent: isAccepted ? emerald : rose,
                          filled: false,
                          onTap: onToggleCollapsed,
                          theme: theme,
                          animDuration: animDuration,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Diff Lines Body (collapsible & dimmed cleanly when resolved)
            AnimatedCrossFade(
              duration: animDuration,
              sizeCurve: Curves.easeOutCubic,
              crossFadeState: collapsed
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: AnimatedOpacity(
                duration: animDuration,
                opacity: isResolved ? 0.64 : 1.0,
                child: mode == AiDiffViewMode.unified
                    ? _UnifiedLinesView(
                        lines: hunk.lines,
                        emerald: emerald,
                        rose: rose,
                        theme: theme,
                        cardBg: cardBg,
                      )
                    : _SplitLinesView(
                        lines: hunk.lines,
                        emerald: emerald,
                        rose: rose,
                        theme: theme,
                        cardBg: cardBg,
                      ),
              ),
              secondChild: _CollapsedHunkBar(
                addedCount: addedCount,
                removedCount: removedCount,
                decision: decision,
                emerald: emerald,
                rose: rose,
                theme: theme,
                onExpand: onToggleCollapsed,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DecisionStamp extends StatelessWidget {
  const _DecisionStamp({
    required this.label,
    required this.icon,
    required this.color,
    required this.isDark,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.14),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.52 : 0.42),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _HunkMicroButton extends StatefulWidget {
  const _HunkMicroButton({
    required this.label,
    required this.icon,
    required this.accent,
    required this.filled,
    required this.onTap,
    required this.theme,
    required this.animDuration,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final bool filled;
  final VoidCallback onTap;
  final BitsThemeData theme;
  final Duration animDuration;

  @override
  State<_HunkMicroButton> createState() => _HunkMicroButtonState();
}

class _HunkMicroButtonState extends State<_HunkMicroButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final baseBg = widget.filled
        ? widget.accent.withValues(
            alpha: widget.theme.isDark ? (_hovered ? 0.30 : 0.22) : (_hovered ? 0.20 : 0.14),
          )
        : widget.accent.withValues(
            alpha: _hovered ? (widget.theme.isDark ? 0.16 : 0.10) : 0.0,
          );

    final borderCol = widget.accent.withValues(
      alpha: widget.filled
          ? (widget.theme.isDark ? 0.55 : 0.44)
          : (_hovered ? 0.45 : 0.28),
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: widget.animDuration,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
          decoration: BoxDecoration(
            color: baseBg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: borderCol),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 12, color: widget.accent),
              const SizedBox(width: 4),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 11,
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

class _CollapsedHunkBar extends StatefulWidget {
  const _CollapsedHunkBar({
    required this.addedCount,
    required this.removedCount,
    required this.decision,
    required this.emerald,
    required this.rose,
    required this.theme,
    required this.onExpand,
  });

  final int addedCount;
  final int removedCount;
  final AiDiffHunkDecision decision;
  final Color emerald;
  final Color rose;
  final BitsThemeData theme;
  final VoidCallback onExpand;

  @override
  State<_CollapsedHunkBar> createState() => _CollapsedHunkBarState();
}

class _CollapsedHunkBarState extends State<_CollapsedHunkBar> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final accent =
        widget.decision == AiDiffHunkDecision.accepted ? widget.emerald : widget.rose;
    final statusWord = widget.decision == AiDiffHunkDecision.accepted
        ? 'Changes applied'
        : 'Changes discarded';

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onExpand,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: _hovered
              ? accent.withValues(alpha: widget.theme.isDark ? 0.10 : 0.06)
              : accent.withValues(alpha: 0.0),
          child: Row(
            children: [
              Icon(
                widget.decision == AiDiffHunkDecision.accepted
                    ? Icons.check_circle_outline_rounded
                    : Icons.cancel_outlined,
                size: 14,
                color: accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$statusWord · +${widget.addedCount} / -${widget.removedCount} lines',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: widget.theme.mutedForeground,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Expand',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UnifiedLinesView extends StatelessWidget {
  const _UnifiedLinesView({
    required this.lines,
    required this.emerald,
    required this.rose,
    required this.theme,
    required this.cardBg,
  });

  final List<AiDiffLine> lines;
  final Color emerald;
  final Color rose;
  final BitsThemeData theme;
  final Color cardBg;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final minWidth =
            constraints.maxWidth.isFinite ? constraints.maxWidth : 400.0;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: minWidth),
            child: IntrinsicWidth(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final line in lines)
                    _UnifiedDiffRow(
                      line: line,
                      emerald: emerald,
                      rose: rose,
                      theme: theme,
                      cardBg: cardBg,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _UnifiedDiffRow extends StatelessWidget {
  const _UnifiedDiffRow({
    required this.line,
    required this.emerald,
    required this.rose,
    required this.theme,
    required this.cardBg,
  });

  final AiDiffLine line;
  final Color emerald;
  final Color rose;
  final BitsThemeData theme;
  final Color cardBg;

  @override
  Widget build(BuildContext context) {
    final rowBg = switch (line.kind) {
      AiDiffLineKind.added =>
        emerald.withValues(alpha: theme.isDark ? 0.14 : 0.10),
      AiDiffLineKind.removed =>
        rose.withValues(alpha: theme.isDark ? 0.15 : 0.10),
      AiDiffLineKind.context => cardBg.withValues(alpha: 0.0),
    };

    final barColor = switch (line.kind) {
      AiDiffLineKind.added => emerald,
      AiDiffLineKind.removed => rose,
      AiDiffLineKind.context => cardBg.withValues(alpha: 0.0),
    };

    final sigil = switch (line.kind) {
      AiDiffLineKind.added => '+',
      AiDiffLineKind.removed => '-',
      AiDiffLineKind.context => ' ',
    };

    final sigilColor = switch (line.kind) {
      AiDiffLineKind.added => emerald,
      AiDiffLineKind.removed => rose,
      AiDiffLineKind.context => theme.mutedForeground.withValues(alpha: 0.45),
    };

    final codeColor = switch (line.kind) {
      AiDiffLineKind.added => theme.isDark
          ? Color.lerp(theme.foreground, emerald, 0.25)!
          : Color.lerp(theme.foreground, emerald, 0.28)!,
      AiDiffLineKind.removed => theme.isDark
          ? Color.lerp(theme.foreground, rose, 0.25)!
          : Color.lerp(theme.foreground, rose, 0.26)!,
      AiDiffLineKind.context => theme.foreground.withValues(alpha: 0.88),
    };

    final gutterColor = theme.mutedForeground.withValues(
      alpha: theme.isDark ? 0.52 : 0.62,
    );

    const monoFallback = [
      'SF Mono',
      'Menlo',
      'JetBrains Mono',
      'Consolas',
    ];

    return Container(
      color: rowBg,
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 3, height: 18, color: barColor),
          SizedBox(
            width: 34,
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text(
                line.oldLineNumber?.toString() ?? '',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontFamilyFallback: monoFallback,
                  fontSize: 11,
                  height: 1.5,
                  color: gutterColor,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 34,
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text(
                line.newLineNumber?.toString() ?? '',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontFamilyFallback: monoFallback,
                  fontSize: 11,
                  height: 1.5,
                  color: gutterColor,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 18,
            child: Text(
              sigil,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'monospace',
                fontFamilyFallback: monoFallback,
                fontSize: 12,
                height: 1.5,
                fontWeight: FontWeight.w700,
                color: sigilColor,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(
              line.content.isEmpty ? ' ' : line.content,
              style: TextStyle(
                fontFamily: 'monospace',
                fontFamilyFallback: monoFallback,
                fontSize: 12,
                height: 1.5,
                color: codeColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplitRowPair {
  const _SplitRowPair({this.before, this.after});
  final AiDiffLine? before;
  final AiDiffLine? after;
}

List<_SplitRowPair> _buildSplitPairs(List<AiDiffLine> lines) {
  final pairs = <_SplitRowPair>[];
  int i = 0;
  while (i < lines.length) {
    final current = lines[i];
    if (current.kind == AiDiffLineKind.context) {
      pairs.add(_SplitRowPair(before: current, after: current));
      i++;
      continue;
    }

    final removed = <AiDiffLine>[];
    final added = <AiDiffLine>[];
    while (i < lines.length && lines[i].kind != AiDiffLineKind.context) {
      if (lines[i].kind == AiDiffLineKind.removed) {
        removed.add(lines[i]);
      } else {
        added.add(lines[i]);
      }
      i++;
    }

    final maxLen = removed.length > added.length ? removed.length : added.length;
    for (int k = 0; k < maxLen; k++) {
      pairs.add(
        _SplitRowPair(
          before: k < removed.length ? removed[k] : null,
          after: k < added.length ? added[k] : null,
        ),
      );
    }
  }
  return pairs;
}

class _SplitLinesView extends StatelessWidget {
  const _SplitLinesView({
    required this.lines,
    required this.emerald,
    required this.rose,
    required this.theme,
    required this.cardBg,
  });

  final List<AiDiffLine> lines;
  final Color emerald;
  final Color rose;
  final BitsThemeData theme;
  final Color cardBg;

  @override
  Widget build(BuildContext context) {
    final pairs = _buildSplitPairs(lines);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 480;

        if (isNarrow) {
          // Overflow-safe stacked Before / After split panes on narrow viewports
          final beforeLines = lines
              .where((l) => l.kind != AiDiffLineKind.added)
              .toList(growable: false);
          final afterLines = lines
              .where((l) => l.kind != AiDiffLineKind.removed)
              .toList(growable: false);

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SplitSubHeader(
                label: 'BEFORE',
                accent: rose,
                theme: theme,
              ),
              _SingleSidePane(
                lines: beforeLines,
                isAfterSide: false,
                emerald: emerald,
                rose: rose,
                theme: theme,
                cardBg: cardBg,
              ),
              Container(height: 1, color: theme.border),
              _SplitSubHeader(
                label: 'AFTER',
                accent: emerald,
                theme: theme,
              ),
              _SingleSidePane(
                lines: afterLines,
                isAfterSide: true,
                emerald: emerald,
                rose: rose,
                theme: theme,
                cardBg: cardBg,
              ),
            ],
          );
        }

        // Wide side-by-side synchronized split view
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _SplitSubHeader(
                    label: 'BEFORE',
                    accent: rose,
                    theme: theme,
                  ),
                ),
                Container(width: 1, height: 24, color: theme.border),
                Expanded(
                  child: _SplitSubHeader(
                    label: 'AFTER',
                    accent: emerald,
                    theme: theme,
                  ),
                ),
              ],
            ),
            for (final pair in pairs)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _SplitCell(
                        line: pair.before,
                        isAfterSide: false,
                        emerald: emerald,
                        rose: rose,
                        theme: theme,
                        cardBg: cardBg,
                      ),
                    ),
                    Container(width: 1, color: theme.border),
                    Expanded(
                      child: _SplitCell(
                        line: pair.after,
                        isAfterSide: true,
                        emerald: emerald,
                        rose: rose,
                        theme: theme,
                        cardBg: cardBg,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SplitSubHeader extends StatelessWidget {
  const _SplitSubHeader({
    required this.label,
    required this.accent,
    required this.theme,
  });

  final String label;
  final Color accent;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: theme.surfaceElevated.withValues(alpha: 0.72),
        border: Border(
          bottom: BorderSide(color: theme.border.withValues(alpha: 0.65)),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: accent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: theme.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}

class _SingleSidePane extends StatelessWidget {
  const _SingleSidePane({
    required this.lines,
    required this.isAfterSide,
    required this.emerald,
    required this.rose,
    required this.theme,
    required this.cardBg,
  });

  final List<AiDiffLine> lines;
  final bool isAfterSide;
  final Color emerald;
  final Color rose;
  final BitsThemeData theme;
  final Color cardBg;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in lines)
          _SplitCell(
            line: line,
            isAfterSide: isAfterSide,
            emerald: emerald,
            rose: rose,
            theme: theme,
            cardBg: cardBg,
          ),
      ],
    );
  }
}

class _SplitCell extends StatelessWidget {
  const _SplitCell({
    required this.line,
    required this.isAfterSide,
    required this.emerald,
    required this.rose,
    required this.theme,
    required this.cardBg,
  });

  final AiDiffLine? line;
  final bool isAfterSide;
  final Color emerald;
  final Color rose;
  final BitsThemeData theme;
  final Color cardBg;

  @override
  Widget build(BuildContext context) {
    if (line == null) {
      return Container(
        color: theme.surfaceElevated.withValues(
          alpha: theme.isDark ? 0.32 : 0.45,
        ),
        padding: const EdgeInsets.symmetric(vertical: 2.5, horizontal: 8),
        child: const Text(' ', style: TextStyle(fontSize: 12, height: 1.5)),
      );
    }

    final current = line!;
    final isAdded = current.kind == AiDiffLineKind.added;
    final isRemoved = current.kind == AiDiffLineKind.removed;

    final rowBg = isAdded
        ? emerald.withValues(alpha: theme.isDark ? 0.14 : 0.10)
        : isRemoved
            ? rose.withValues(alpha: theme.isDark ? 0.15 : 0.10)
            : cardBg.withValues(alpha: 0.0);

    final barColor = isAdded
        ? emerald
        : isRemoved
            ? rose
            : cardBg.withValues(alpha: 0.0);

    final lineNumber = isAfterSide ? current.newLineNumber : current.oldLineNumber;
    final sigil = isAdded
        ? '+'
        : isRemoved
            ? '-'
            : ' ';
    final sigilColor = isAdded
        ? emerald
        : isRemoved
            ? rose
            : theme.mutedForeground.withValues(alpha: 0.4);
    final codeColor = isAdded
        ? Color.lerp(theme.foreground, emerald, 0.25)!
        : isRemoved
            ? Color.lerp(theme.foreground, rose, 0.25)!
            : theme.foreground.withValues(alpha: 0.88);

    const monoFallback = [
      'SF Mono',
      'Menlo',
      'JetBrains Mono',
      'Consolas',
    ];

    return Container(
      color: rowBg,
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 2.5, height: 18, color: barColor),
          SizedBox(
            width: 30,
            child: Padding(
              padding: const EdgeInsets.only(right: 5),
              child: Text(
                lineNumber?.toString() ?? '',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontFamilyFallback: monoFallback,
                  fontSize: 10.5,
                  height: 1.5,
                  color: theme.mutedForeground.withValues(alpha: 0.56),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 14,
            child: Text(
              sigil,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'monospace',
                fontFamilyFallback: monoFallback,
                fontSize: 11.5,
                height: 1.5,
                fontWeight: FontWeight.w700,
                color: sigilColor,
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Text(
                  current.content.isEmpty ? ' ' : current.content,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontFamilyFallback: monoFallback,
                    fontSize: 11.5,
                    height: 1.5,
                    color: codeColor,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DecisionDock extends StatelessWidget {
  const _DecisionDock({
    required this.pendingCount,
    required this.acceptedCount,
    required this.rejectedCount,
    required this.totalHunks,
    required this.onAcceptAll,
    required this.onRejectAll,
    required this.dockBg,
    required this.borderColor,
    required this.emerald,
    required this.rose,
    required this.theme,
    required this.ai,
    required this.animDuration,
  });

  final int pendingCount;
  final int acceptedCount;
  final int rejectedCount;
  final int totalHunks;
  final VoidCallback onAcceptAll;
  final VoidCallback onRejectAll;
  final Color dockBg;
  final Color borderColor;
  final Color emerald;
  final Color rose;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final Duration animDuration;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: dockBg,
        border: Border(
          top: BorderSide(color: borderColor.withValues(alpha: 0.75)),
        ),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _DockStatDot(
                color: ai.cyan,
                label: '$pendingCount pending',
                theme: theme,
              ),
              _DockStatDot(
                color: emerald,
                label: '$acceptedCount applied',
                theme: theme,
              ),
              _DockStatDot(
                color: rose,
                label: '$rejectedCount discarded',
                theme: theme,
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _DockRejectButton(
                onTap: onRejectAll,
                rose: rose,
                theme: theme,
                animDuration: animDuration,
              ),
              _DockAcceptAllButton(
                onTap: onAcceptAll,
                emerald: emerald,
                theme: theme,
                ai: ai,
                animDuration: animDuration,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DockStatDot extends StatelessWidget {
  const _DockStatDot({
    required this.color,
    required this.label,
    required this.theme,
  });

  final Color color;
  final String label;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: theme.mutedForeground,
          ),
        ),
      ],
    );
  }
}

class _DockRejectButton extends StatefulWidget {
  const _DockRejectButton({
    required this.onTap,
    required this.rose,
    required this.theme,
    required this.animDuration,
  });

  final VoidCallback onTap;
  final Color rose;
  final BitsThemeData theme;
  final Duration animDuration;

  @override
  State<_DockRejectButton> createState() => _DockRejectButtonState();
}

class _DockRejectButtonState extends State<_DockRejectButton> {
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7.5),
          decoration: BoxDecoration(
            color: widget.rose.withValues(
              alpha: _hovered ? (widget.theme.isDark ? 0.18 : 0.12) : 0.0,
            ),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: widget.rose.withValues(alpha: _hovered ? 0.58 : 0.34),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.close_rounded, size: 14, color: widget.rose),
              const SizedBox(width: 5),
              Text(
                'Reject All',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: widget.rose,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockAcceptAllButton extends StatefulWidget {
  const _DockAcceptAllButton({
    required this.onTap,
    required this.emerald,
    required this.theme,
    required this.ai,
    required this.animDuration,
  });

  final VoidCallback onTap;
  final Color emerald;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final Duration animDuration;

  @override
  State<_DockAcceptAllButton> createState() => _DockAcceptAllButtonState();
}

class _DockAcceptAllButtonState extends State<_DockAcceptAllButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final startColor = Color.lerp(widget.emerald, widget.ai.cyan, 0.35)!;
    final endColor = Color.lerp(widget.ai.cyan, widget.ai.violet, 0.32)!;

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
              colors: [startColor, endColor],
            ),
            boxShadow: [
              BoxShadow(
                color: startColor.withValues(
                  alpha: _hovered
                      ? (widget.theme.isDark ? 0.44 : 0.34)
                      : (widget.theme.isDark ? 0.28 : 0.20),
                ),
                blurRadius: _hovered ? 16 : 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.done_all_rounded, size: 14, color: Colors.white),
              SizedBox(width: 6),
              Text(
                'Accept All Changes',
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

class _EmptyDiffNotice extends StatelessWidget {
  const _EmptyDiffNotice({required this.theme, required this.ai});

  final BitsThemeData theme;
  final AiNeuralColors ai;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: theme.borderRadiusSm,
        border: Border.all(color: theme.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_outline_rounded, size: 16, color: ai.emerald),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'No pending diff hunks to review',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                color: theme.mutedForeground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
