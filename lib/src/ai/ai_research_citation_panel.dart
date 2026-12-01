import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Individual web or corpus source inspected inside [AiResearchCitationPanel].
@immutable
class AiResearchSource {
  const AiResearchSource({
    required this.index,
    required this.title,
    required this.domain,
    required this.snippet,
    required this.relevance,
    this.verified = true,
    this.tag,
  });

  final int index;
  final String title;
  final String domain;
  final String snippet;

  /// Relevance score normalized in `0.0..1.0`.
  final double relevance;
  final bool verified;
  final String? tag;
}

/// Synthesized AI research claim linked to one or more [AiResearchSource]
/// citation indices.
@immutable
class AiGroundedClaim {
  const AiGroundedClaim({
    required this.claim,
    required this.sourceIndices,
    required this.confidence,
  });

  final String claim;
  final List<int> sourceIndices;

  /// Grounding confidence normalized in `0.0..1.0`.
  final double confidence;
}

/// Perplexity-style Deep Research Source Matrix & Grounding Verifier featuring
/// an animated Research Funnel Telemetry Strip, bidirectional Interactive
/// Grounded Claims Matrix, and responsive Source Evidence Cards with custom
/// circular Relevance Score Rings.
class AiResearchCitationPanel extends StatefulWidget {
  const AiResearchCitationPanel({
    super.key,
    required this.query,
    required this.sourcesScanned,
    required this.sources,
    required this.claims,
    this.onSourceTap,
  });

  final String query;
  final int sourcesScanned;
  final List<AiResearchSource> sources;
  final List<AiGroundedClaim> claims;
  final ValueChanged<AiResearchSource>? onSourceTap;

  @override
  State<AiResearchCitationPanel> createState() =>
      _AiResearchCitationPanelState();
}

class _AiResearchCitationPanelState extends State<AiResearchCitationPanel> {
  int? _selectedClaimIdx;
  int? _selectedSourceIndex;

  @override
  void didUpdateWidget(covariant AiResearchCitationPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedClaimIdx != null &&
        _selectedClaimIdx! >= widget.claims.length) {
      _selectedClaimIdx = null;
    }
    if (_selectedSourceIndex != null &&
        !widget.sources.any((s) => s.index == _selectedSourceIndex)) {
      _selectedSourceIndex = null;
    }
  }

  void _selectClaim(int claimIdx) {
    setState(() {
      if (_selectedClaimIdx == claimIdx) {
        _selectedClaimIdx = null;
      } else {
        _selectedClaimIdx = claimIdx;
        _selectedSourceIndex = null;
      }
    });
  }

  void _selectSource(AiResearchSource source) {
    setState(() {
      if (_selectedSourceIndex == source.index) {
        _selectedSourceIndex = null;
      } else {
        _selectedSourceIndex = source.index;
        _selectedClaimIdx = null;
      }
    });
    widget.onSourceTap?.call(source);
  }

  void _selectSourceByIndex(int sourceIndex) {
    setState(() {
      if (_selectedSourceIndex == sourceIndex) {
        _selectedSourceIndex = null;
      } else {
        _selectedSourceIndex = sourceIndex;
        _selectedClaimIdx = null;
      }
    });
    for (final src in widget.sources) {
      if (src.index == sourceIndex) {
        widget.onSourceTap?.call(src);
        break;
      }
    }
  }

  void _clearSelection() {
    setState(() {
      _selectedClaimIdx = null;
      _selectedSourceIndex = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);
    final metricDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 680);

    final emerald =
        theme.isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final amber =
        theme.isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);

    final verifiedCount = widget.sources.where((s) => s.verified).length;
    final avgGrounding = widget.claims.isNotEmpty
        ? widget.claims
                .map((c) => c.confidence.clamp(0.0, 1.0))
                .reduce((a, b) => a + b) /
            widget.claims.length
        : (widget.sources.isNotEmpty
            ? widget.sources
                    .map((s) => s.relevance.clamp(0.0, 1.0))
                    .reduce((a, b) => a + b) /
                widget.sources.length
            : 0.0);

    final hasSelection =
        _selectedClaimIdx != null || _selectedSourceIndex != null;

    final activeSourceIndices = <int>{};
    if (_selectedClaimIdx != null && _selectedClaimIdx! < widget.claims.length) {
      activeSourceIndices
          .addAll(widget.claims[_selectedClaimIdx!].sourceIndices);
    } else if (_selectedSourceIndex != null) {
      activeSourceIndices.add(_selectedSourceIndex!);
    }

    final shellBg = theme.isDark
        ? Color.lerp(theme.background, ai.surfaceTint, 0.56)!
        : Color.lerp(theme.surface, ai.surfaceTint, 0.25)!;
    final headerBg = theme.isDark
        ? Color.lerp(theme.surfaceElevated, ai.surfaceTint, 0.42)!
        : Color.lerp(theme.surfaceElevated, ai.surfaceTint, 0.34)!;
    final borderColor = Color.lerp(
      theme.border,
      ai.violet,
      theme.isDark ? 0.20 : 0.14,
    )!;

    return Container(
      decoration: BoxDecoration(
        color: shellBg,
        borderRadius: theme.borderRadiusMd,
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: (theme.isDark ? Colors.black : ai.violet).withValues(
              alpha: theme.isDark ? 0.28 : 0.07,
            ),
            blurRadius: theme.isDark ? 20 : 14,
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
            // Top Neural Gradient Hairline
            Container(
              height: 1.5,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [ai.cyan, ai.violet, ai.emerald],
                ),
              ),
            ),

            // Query Header + Research Funnel Telemetry Strip
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(color: headerBg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const AiPrismOrb(size: 24, active: true),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'DEEP RESEARCH GROUNDING',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.9,
                                color: ai.cyan,
                              ),
                            ),
                            const SizedBox(height: 1.5),
                            Text(
                              widget.query,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                height: 1.25,
                                letterSpacing: -0.2,
                                color: theme.foreground,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _ResearchFunnelStrip(
                    sourcesScanned: widget.sourcesScanned,
                    verifiedCount: verifiedCount,
                    totalSources: widget.sources.length,
                    avgGroundingPercent: (avgGrounding * 100).round(),
                    metricDuration: metricDuration,
                    emerald: emerald,
                    theme: theme,
                    ai: ai,
                  ),
                ],
              ),
            ),

            // Subtle neural divider hairline below telemetry strip
            Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    ai.cyan.withValues(alpha: theme.isDark ? 0.35 : 0.25),
                    ai.violet.withValues(alpha: theme.isDark ? 0.35 : 0.25),
                    ai.emerald.withValues(alpha: theme.isDark ? 0.35 : 0.25),
                  ],
                ),
              ),
            ),

            // Interactive Grounded Claims Matrix
            if (widget.claims.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SectionHeaderRow(
                      icon: Icons.hub_outlined,
                      title: 'GROUNDED CLAIMS MATRIX',
                      trailing: hasSelection
                          ? _TraceBadgeButton(
                              label: _selectedClaimIdx != null
                                  ? 'Tracing Claim #${_selectedClaimIdx! + 1} · Clear'
                                  : 'Tracing Source [$_selectedSourceIndex] · Clear',
                              onTap: _clearSelection,
                              ai: ai,
                              theme: theme,
                            )
                          : Text(
                              'Tap claim or source to trace',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: theme.mutedForeground,
                              ),
                            ),
                      ai: ai,
                      theme: theme,
                    ),
                    const SizedBox(height: 8),
                    for (int i = 0; i < widget.claims.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      _GroundedClaimTile(
                        claimIndex: i,
                        claim: widget.claims[i],
                        isSelected: _selectedClaimIdx == i,
                        isBackedBySelectedSource: _selectedSourceIndex != null &&
                            widget.claims[i].sourceIndices
                                .contains(_selectedSourceIndex),
                        dimmed: hasSelection &&
                            _selectedClaimIdx != i &&
                            !(_selectedSourceIndex != null &&
                                widget.claims[i].sourceIndices
                                    .contains(_selectedSourceIndex)),
                        highlightedSourceIndex: _selectedSourceIndex,
                        onTap: () => _selectClaim(i),
                        onCitationTap: _selectSourceByIndex,
                        emerald: emerald,
                        amber: amber,
                        theme: theme,
                        ai: ai,
                        animDuration: animDuration,
                      ),
                    ],
                  ],
                ),
              ),

            // Source Evidence Cards Grid
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SectionHeaderRow(
                    icon: Icons.source_outlined,
                    title: 'SOURCE EVIDENCE (${widget.sources.length})',
                    trailing: Text(
                      '$verifiedCount verified',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: emerald,
                      ),
                    ),
                    ai: ai,
                    theme: theme,
                  ),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      const gap = 10.0;
                      final maxW = constraints.maxWidth.isFinite
                          ? constraints.maxWidth
                          : 600.0;
                      final cols = maxW >= 760
                          ? 3
                          : (maxW >= 460 ? 2 : 1);
                      final cardWidth =
                          ((maxW - gap * (cols - 1)) / cols).clamp(140.0, maxW);

                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final source in widget.sources)
                            SizedBox(
                              width: cardWidth,
                              child: _SourceEvidenceCard(
                                source: source,
                                isHighlighted:
                                    activeSourceIndices.contains(source.index),
                                isPrimarySelected:
                                    _selectedSourceIndex == source.index,
                                dimmed: hasSelection &&
                                    !activeSourceIndices.contains(source.index),
                                linkedClaimLabel: _selectedClaimIdx != null &&
                                        activeSourceIndices
                                            .contains(source.index)
                                    ? 'Backs Claim #${_selectedClaimIdx! + 1}'
                                    : null,
                                onTap: () => _selectSource(source),
                                emerald: emerald,
                                theme: theme,
                                ai: ai,
                                animDuration: animDuration,
                                metricDuration: metricDuration,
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
      ),
    );
  }
}

class _ResearchFunnelStrip extends StatelessWidget {
  const _ResearchFunnelStrip({
    required this.sourcesScanned,
    required this.verifiedCount,
    required this.totalSources,
    required this.avgGroundingPercent,
    required this.metricDuration,
    required this.emerald,
    required this.theme,
    required this.ai,
  });

  final int sourcesScanned;
  final int verifiedCount;
  final int totalSources;
  final int avgGroundingPercent;
  final Duration metricDuration;
  final Color emerald;
  final BitsThemeData theme;
  final AiNeuralColors ai;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 460;

        final scannedPill = _FunnelMetricPill(
          label: 'Scanned',
          targetValue: sourcesScanned.toDouble(),
          formatter: (v) => '${v.round()}',
          suffix: 'docs',
          icon: Icons.radar_rounded,
          accent: ai.cyan,
          duration: metricDuration,
          theme: theme,
        );

        final verifiedPill = _FunnelMetricPill(
          label: 'Verified Sources',
          targetValue: verifiedCount.toDouble(),
          formatter: (v) => '${v.round()}/$totalSources',
          suffix: '',
          icon: Icons.verified_rounded,
          accent: ai.violet,
          duration: metricDuration,
          theme: theme,
        );

        final groundingPill = _FunnelMetricPill(
          label: 'Avg Grounding',
          targetValue: avgGroundingPercent.toDouble(),
          formatter: (v) => '${v.round()}%',
          suffix: '',
          icon: Icons.fact_check_outlined,
          accent: emerald,
          duration: metricDuration,
          theme: theme,
        );

        if (isCompact) {
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [scannedPill, verifiedPill, groundingPill],
          );
        }

        final arrow = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Icon(
            Icons.arrow_forward_rounded,
            size: 14,
            color: theme.mutedForeground.withValues(alpha: 0.55),
          ),
        );

        return Row(
          children: [
            Expanded(child: scannedPill),
            arrow,
            Expanded(child: verifiedPill),
            arrow,
            Expanded(child: groundingPill),
          ],
        );
      },
    );
  }
}

class _FunnelMetricPill extends StatelessWidget {
  const _FunnelMetricPill({
    required this.label,
    required this.targetValue,
    required this.formatter,
    required this.suffix,
    required this.icon,
    required this.accent,
    required this.duration,
    required this.theme,
  });

  final String label;
  final double targetValue;
  final String Function(double) formatter;
  final String suffix;
  final IconData icon;
  final Color accent;
  final Duration duration;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: theme.surface.withValues(alpha: theme.isDark ? 0.78 : 0.94),
        borderRadius: theme.borderRadiusSm,
        border: Border.all(
          color: accent.withValues(alpha: theme.isDark ? 0.30 : 0.22),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: theme.isDark ? 0.18 : 0.11),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(icon, size: 14, color: accent),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: theme.mutedForeground,
                  ),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: targetValue),
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    final text = suffix.isEmpty
                        ? formatter(value)
                        : '${formatter(value)} $suffix';
                    return Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: theme.foreground,
                      ),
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

class _SectionHeaderRow extends StatelessWidget {
  const _SectionHeaderRow({
    required this.icon,
    required this.title,
    required this.trailing,
    required this.ai,
    required this.theme,
  });

  final IconData icon;
  final String title;
  final Widget trailing;
  final AiNeuralColors ai;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: ai.violet),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.75,
                  color: theme.mutedForeground,
                ),
              ),
            ),
          ],
        ),
        trailing,
      ],
    );
  }
}

class _TraceBadgeButton extends StatefulWidget {
  const _TraceBadgeButton({
    required this.label,
    required this.onTap,
    required this.ai,
    required this.theme,
  });

  final String label;
  final VoidCallback onTap;
  final AiNeuralColors ai;
  final BitsThemeData theme;

  @override
  State<_TraceBadgeButton> createState() => _TraceBadgeButtonState();
}

class _TraceBadgeButtonState extends State<_TraceBadgeButton> {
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
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
          decoration: BoxDecoration(
            color: widget.ai.cyan.withValues(
              alpha: _hovered
                  ? (widget.theme.isDark ? 0.24 : 0.16)
                  : (widget.theme.isDark ? 0.16 : 0.10),
            ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: widget.ai.cyan.withValues(alpha: 0.45),
            ),
          ),
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: widget.ai.cyan,
            ),
          ),
        ),
      ),
    );
  }
}

class _GroundedClaimTile extends StatefulWidget {
  const _GroundedClaimTile({
    required this.claimIndex,
    required this.claim,
    required this.isSelected,
    required this.isBackedBySelectedSource,
    required this.dimmed,
    required this.highlightedSourceIndex,
    required this.onTap,
    required this.onCitationTap,
    required this.emerald,
    required this.amber,
    required this.theme,
    required this.ai,
    required this.animDuration,
  });

  final int claimIndex;
  final AiGroundedClaim claim;
  final bool isSelected;
  final bool isBackedBySelectedSource;
  final bool dimmed;
  final int? highlightedSourceIndex;
  final VoidCallback onTap;
  final ValueChanged<int> onCitationTap;
  final Color emerald;
  final Color amber;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final Duration animDuration;

  @override
  State<_GroundedClaimTile> createState() => _GroundedClaimTileState();
}

class _GroundedClaimTileState extends State<_GroundedClaimTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final highlighted = widget.isSelected || widget.isBackedBySelectedSource;
    final confidence = widget.claim.confidence.clamp(0.0, 1.0);
    final confidencePct = (confidence * 100).round();
    final confColor = confidence >= 0.85
        ? widget.emerald
        : (confidence >= 0.7 ? widget.ai.cyan : widget.amber);

    final activeRingColor =
        widget.isSelected ? widget.ai.cyan : widget.ai.violet;

    final bgColor = highlighted
        ? Color.lerp(
            widget.theme.surface,
            activeRingColor,
            widget.theme.isDark ? 0.12 : 0.07,
          )!
        : (_hovered ? widget.theme.surfaceHover : widget.theme.surface);

    final borderCol = highlighted
        ? activeRingColor.withValues(alpha: widget.theme.isDark ? 0.65 : 0.55)
        : (_hovered
            ? widget.theme.borderStrong
            : widget.theme.border.withValues(alpha: 0.85));

    return AnimatedOpacity(
      duration: widget.animDuration,
      opacity: widget.dimmed ? 0.48 : 1.0,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: widget.animDuration,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: widget.theme.borderRadiusSm,
              border: Border.all(color: borderCol),
              boxShadow: [
                BoxShadow(
                  color: activeRingColor.withValues(
                    alpha: highlighted
                        ? (widget.theme.isDark ? 0.22 : 0.12)
                        : 0.0,
                  ),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: highlighted
                            ? activeRingColor.withValues(
                                alpha: widget.theme.isDark ? 0.24 : 0.16,
                              )
                            : widget.theme.surfaceElevated,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: highlighted
                              ? activeRingColor.withValues(alpha: 0.52)
                              : widget.theme.border,
                        ),
                      ),
                      child: Text(
                        '${widget.claimIndex + 1}',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: highlighted
                              ? activeRingColor
                              : widget.theme.mutedForeground,
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        widget.claim.claim,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          fontWeight:
                              highlighted ? FontWeight.w600 : FontWeight.w500,
                          color: widget.theme.foreground,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const SizedBox(width: 23),
                    for (final idx in widget.claim.sourceIndices)
                      _InlineCitationChip(
                        index: idx,
                        active: widget.isSelected ||
                            widget.highlightedSourceIndex == idx,
                        onTap: () => widget.onCitationTap(idx),
                        ai: widget.ai,
                        theme: widget.theme,
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: confColor.withValues(
                          alpha: widget.theme.isDark ? 0.16 : 0.10,
                        ),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: confColor.withValues(alpha: 0.34),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 5.5,
                            height: 5.5,
                            decoration: BoxDecoration(
                              color: confColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$confidencePct% grounded',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: confColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineCitationChip extends StatelessWidget {
  const _InlineCitationChip({
    required this.index,
    required this.active,
    required this.onTap,
    required this.ai,
    required this.theme,
  });

  final int index;
  final bool active;
  final VoidCallback onTap;
  final AiNeuralColors ai;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    final accent = active ? ai.cyan : ai.violet;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: accent.withValues(
              alpha: active
                  ? (theme.isDark ? 0.26 : 0.16)
                  : (theme.isDark ? 0.12 : 0.08),
            ),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: accent.withValues(alpha: active ? 0.65 : 0.30),
            ),
          ),
          child: Text(
            '[$index]',
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ),
      ),
    );
  }
}

class _SourceEvidenceCard extends StatefulWidget {
  const _SourceEvidenceCard({
    required this.source,
    required this.isHighlighted,
    required this.isPrimarySelected,
    required this.dimmed,
    required this.linkedClaimLabel,
    required this.onTap,
    required this.emerald,
    required this.theme,
    required this.ai,
    required this.animDuration,
    required this.metricDuration,
  });

  final AiResearchSource source;
  final bool isHighlighted;
  final bool isPrimarySelected;
  final bool dimmed;
  final String? linkedClaimLabel;
  final VoidCallback onTap;
  final Color emerald;
  final BitsThemeData theme;
  final AiNeuralColors ai;
  final Duration animDuration;
  final Duration metricDuration;

  @override
  State<_SourceEvidenceCard> createState() => _SourceEvidenceCardState();
}

class _SourceEvidenceCardState extends State<_SourceEvidenceCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final ringAccent =
        widget.isPrimarySelected ? widget.ai.cyan : widget.ai.violet;
    final relevance = widget.source.relevance.clamp(0.0, 1.0);

    final bgColor = widget.isHighlighted
        ? Color.lerp(
            widget.theme.surface,
            ringAccent,
            widget.theme.isDark ? 0.12 : 0.07,
          )!
        : (_hovered ? widget.theme.surfaceHover : widget.theme.surface);

    final borderCol = widget.isHighlighted
        ? ringAccent.withValues(alpha: widget.theme.isDark ? 0.78 : 0.68)
        : (_hovered
            ? widget.theme.borderStrong
            : widget.theme.border.withValues(alpha: 0.9));

    return AnimatedOpacity(
      duration: widget.animDuration,
      opacity: widget.dimmed ? 0.46 : 1.0,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: widget.animDuration,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: widget.theme.borderRadiusSm,
              border: Border.all(
                color: borderCol,
                width: widget.isHighlighted ? 1.4 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: ringAccent.withValues(
                    alpha: widget.isHighlighted
                        ? (widget.theme.isDark ? 0.30 : 0.18)
                        : 0.0,
                  ),
                  blurRadius: widget.isHighlighted ? 16 : 6,
                  spreadRadius: widget.isHighlighted ? 0.5 : 0,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Index Badge + Domain/Verified + Circular Relevance Score Ring
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: (widget.isHighlighted
                                ? ringAccent
                                : widget.ai.cyan)
                            .withValues(
                          alpha: widget.theme.isDark ? 0.22 : 0.14,
                        ),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: (widget.isHighlighted
                                  ? ringAccent
                                  : widget.ai.cyan)
                              .withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        '[${widget.source.index}]',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: widget.isHighlighted
                              ? ringAccent
                              : widget.ai.cyan,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  widget.source.domain,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: widget.theme.mutedForeground,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                widget.source.verified
                                    ? Icons.verified_rounded
                                    : Icons.info_outline_rounded,
                                size: 12.5,
                                color: widget.source.verified
                                    ? widget.emerald
                                    : widget.theme.mutedForeground,
                              ),
                            ],
                          ),
                          if (widget.source.tag != null &&
                              widget.source.tag!.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              widget.source.tag!.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                                color: widget.ai.violet,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _RelevanceScoreRing(
                      relevance: relevance,
                      duration: widget.metricDuration,
                      ai: widget.ai,
                      emerald: widget.emerald,
                      theme: widget.theme,
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Source Title
                Text(
                  widget.source.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: widget.theme.foreground,
                  ),
                ),
                const SizedBox(height: 6),

                // Quote Snippet
                Container(
                  padding: const EdgeInsets.only(left: 8),
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(
                        width: 2,
                        color: (widget.isHighlighted
                                ? ringAccent
                                : widget.theme.borderStrong)
                            .withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                  child: Text(
                    widget.source.snippet,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.38,
                      color: widget.theme.mutedForeground,
                    ),
                  ),
                ),

                if (widget.linkedClaimLabel != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: ringAccent.withValues(
                        alpha: widget.theme.isDark ? 0.20 : 0.12,
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.link_rounded,
                          size: 11,
                          color: ringAccent,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            widget.linkedClaimLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: ringAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RelevanceScoreRing extends StatelessWidget {
  const _RelevanceScoreRing({
    required this.relevance,
    required this.duration,
    required this.ai,
    required this.emerald,
    required this.theme,
  });

  final double relevance;
  final Duration duration;
  final AiNeuralColors ai;
  final Color emerald;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    final startColor = relevance >= 0.85 ? emerald : ai.cyan;
    final endColor = relevance >= 0.85 ? ai.cyan : ai.violet;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: relevance),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        final pct = (value * 100).round();
        return SizedBox(
          width: 38,
          height: 38,
          child: CustomPaint(
            painter: _RelevanceRingPainter(
              progress: value,
              trackColor: theme.border.withValues(
                alpha: theme.isDark ? 0.72 : 0.85,
              ),
              startColor: startColor,
              endColor: endColor,
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Text(
                    '$pct%',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: theme.foreground,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RelevanceRingPainter extends CustomPainter {
  const _RelevanceRingPainter({
    required this.progress,
    required this.trackColor,
    required this.startColor,
    required this.endColor,
  });

  final double progress;
  final Color trackColor;
  final Color startColor;
  final Color endColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 3.0;
    final radius = (size.shortestSide - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = trackColor
        ..isAntiAlias = true,
    );

    final sweep = progress.clamp(0.0, 1.0) * math.pi * 2.0;
    if (sweep <= 0.001) return;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: [startColor, endColor, startColor],
      ).createShader(rect)
      ..isAntiAlias = true;

    canvas.drawArc(rect, -math.pi / 2, sweep, false, paint);
  }

  @override
  bool shouldRepaint(covariant _RelevanceRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.startColor != startColor ||
      oldDelegate.endColor != endColor;
}
