import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';
import 'ai_visual_effects.dart';

/// Role of a message rendered by [AiChatBubble].
enum AiMessageRole {
  user,
  assistant,
  system,
}

/// Feedback state for an assistant message in [AiChatBubble].
enum AiMessageFeedback {
  none,
  helpful,
  unhelpful,
}

/// Source citation chip attached to an [AiChatBubble].
@immutable
class AiCitation {
  const AiCitation({
    required this.title,
    this.source,
    this.url,
    this.index,
    this.snippet,
  });

  final String title;
  final String? source;
  final String? url;
  final int? index;

  /// Optional short excerpt displayed inside the inline frosted source preview
  /// drawer when the citation chip is clicked.
  final String? snippet;
}

/// Spatial Neural Thread AI message component.
///
/// Assistant messages render with a left **Neural Telemetry Spine** descending
/// from the living [AiPrismOrb] down the full response height, a compact **Top
/// Metadata HUD** (sender name, glowing model tag, optional latency/token
/// telemetry pills, and timestamp), an asymmetrical spatial glass response
/// surface, interactive Perplexity-style citation chips with an **inline
/// frosted source preview drawer**, and a floating glass action micro-dock.
/// User messages remain distinct as elevated right-aligned glass capsules with
/// a luminous gradient border.
class AiChatBubble extends StatefulWidget {
  const AiChatBubble({
    super.key,
    required this.role,
    this.content,
    this.child,
    this.senderName,
    this.timestamp,
    this.modelTag,
    this.avatar,
    this.citations = const [],
    this.onCitationTap,
    this.showActions,
    this.onCopy,
    this.onRegenerate,
    this.feedback,
    this.onFeedbackChanged,
    this.isStreaming = false,
    this.maxWidth = 640,
    this.latencyLabel,
    this.tokenLabel,
  }) : assert(
          content != null || child != null,
          'AiChatBubble requires either content or child.',
        );

  final AiMessageRole role;
  final String? content;
  final Widget? child;
  final String? senderName;
  final String? timestamp;
  final String? modelTag;
  final Widget? avatar;
  final List<AiCitation> citations;
  final ValueChanged<AiCitation>? onCitationTap;

  /// Defaults to `true` for assistant messages and `false` for user/system.
  final bool? showActions;
  final VoidCallback? onCopy;
  final VoidCallback? onRegenerate;
  final AiMessageFeedback? feedback;
  final ValueChanged<AiMessageFeedback>? onFeedbackChanged;
  final bool isStreaming;
  final double maxWidth;

  /// Optional response latency telemetry label (e.g. `'0.8s'`).
  final String? latencyLabel;

  /// Optional response token count telemetry label (e.g. `'342 tok'`).
  final String? tokenLabel;

  @override
  State<AiChatBubble> createState() => _AiChatBubbleState();
}

class _AiChatBubbleState extends State<AiChatBubble> {
  bool _copied = false;
  Timer? _copyTimer;
  AiMessageFeedback _localFeedback = AiMessageFeedback.none;
  int? _selectedCitationIndex;

  AiMessageFeedback get _activeFeedback => widget.feedback ?? _localFeedback;

  @override
  void didUpdateWidget(covariant AiChatBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedCitationIndex != null &&
        _selectedCitationIndex! >= widget.citations.length) {
      _selectedCitationIndex = null;
    }
  }

  @override
  void dispose() {
    _copyTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleCopy() async {
    final text = widget.content;
    if (text != null && text.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: text));
    }
    widget.onCopy?.call();
    if (!mounted) return;
    setState(() => _copied = true);
    _copyTimer?.cancel();
    _copyTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _copied = false);
      }
    });
  }

  void _setFeedback(AiMessageFeedback next) {
    final resolved = _activeFeedback == next ? AiMessageFeedback.none : next;
    if (widget.feedback == null) {
      setState(() => _localFeedback = resolved);
    }
    widget.onFeedbackChanged?.call(resolved);
  }

  void _handleCitationTap(int index, AiCitation citation) {
    setState(() {
      _selectedCitationIndex = _selectedCitationIndex == index ? null : index;
    });
    widget.onCitationTap?.call(citation);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final isUser = widget.role == AiMessageRole.user;
    final isSystem = widget.role == AiMessageRole.system;
    final shouldShowActions =
        widget.showActions ?? (widget.role == AiMessageRole.assistant);

    if (isSystem) {
      return Center(
        child: Container(
          constraints: BoxConstraints(maxWidth: widget.maxWidth),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Color.lerp(
              theme.surfaceElevated,
              ai.surfaceTint,
              theme.isDark ? 0.55 : 0.45,
            ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: ai.cyan.withValues(alpha: theme.isDark ? 0.28 : 0.20),
            ),
          ),
          child: widget.child ??
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 5.5,
                    height: 5.5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ai.cyan,
                      boxShadow: [
                        BoxShadow(
                          color: ai.cyan.withValues(alpha: 0.7),
                          blurRadius: 5,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      widget.content!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: theme.mutedForeground,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
        ),
      );
    }

    final avatarWidget = widget.avatar ??
        _DefaultAvatar(
          role: widget.role,
          isStreaming: widget.isStreaming,
        );

    final selectedCitation = (_selectedCitationIndex != null &&
            _selectedCitationIndex! < widget.citations.length)
        ? widget.citations[_selectedCitationIndex!]
        : null;

    final innerContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.child != null)
          widget.child!
        else
          SelectableText(
            widget.content!,
            style: TextStyle(
              color: theme.foreground,
              fontSize: 14,
              height: 1.58,
              letterSpacing: -0.1,
            ),
          ),
        if (widget.citations.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.hub_outlined,
                size: 11.5,
                color: ai.cyan.withValues(alpha: theme.isDark ? 0.85 : 0.75),
              ),
              const SizedBox(width: 5),
              Text(
                'GROUNDED SOURCES',
                style: TextStyle(
                  color: theme.mutedForeground,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.75,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < widget.citations.length; i++)
                _CitationChip(
                  citation: widget.citations[i],
                  displayIndex: widget.citations[i].index ?? (i + 1),
                  selected: _selectedCitationIndex == i,
                  onTap: () => _handleCitationTap(i, widget.citations[i]),
                ),
            ],
          ),
          ClipRect(
            child: AnimatedSize(
              duration: duration,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: selectedCitation != null
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _InlineCitationDrawer(
                        citation: selectedCitation,
                        displayIndex: selectedCitation.index ??
                            (_selectedCitationIndex! + 1),
                        onClose: () =>
                            setState(() => _selectedCitationIndex = null),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ],
    );

    final actionDock = (shouldShowActions && !widget.isStreaming)
        ? Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              decoration: BoxDecoration(
                color: Color.lerp(
                  theme.surfaceElevated,
                  ai.surfaceTint,
                  theme.isDark ? 0.55 : 0.45,
                )!
                    .withValues(alpha: theme.isDark ? 0.82 : 0.90),
                borderRadius: BorderRadius.circular(theme.radiusMd),
                border: Border.all(
                  color: Color.lerp(
                    theme.border,
                    ai.cyan,
                    theme.isDark ? 0.16 : 0.12,
                  )!,
                ),
                boxShadow: [
                  BoxShadow(
                    color: ai.glow.withValues(
                      alpha: theme.isDark ? 0.10 : 0.05,
                    ),
                    blurRadius: 10,
                    spreadRadius: -3,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Wrap(
                spacing: 2,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _BubbleActionButton(
                    icon: _copied ? Icons.check_rounded : Icons.copy_rounded,
                    label: _copied ? 'Copied' : null,
                    active: _copied,
                    activeColor: theme.success,
                    tooltip: 'Copy response',
                    onTap: _handleCopy,
                  ),
                  if (widget.onRegenerate != null)
                    _BubbleActionButton(
                      icon: Icons.refresh_rounded,
                      tooltip: 'Regenerate',
                      onTap: widget.onRegenerate!,
                    ),
                  _BubbleActionButton(
                    icon: _activeFeedback == AiMessageFeedback.helpful
                        ? Icons.thumb_up_rounded
                        : Icons.thumb_up_outlined,
                    active: _activeFeedback == AiMessageFeedback.helpful,
                    activeColor: theme.success,
                    tooltip: 'Helpful',
                    onTap: () => _setFeedback(AiMessageFeedback.helpful),
                  ),
                  _BubbleActionButton(
                    icon: _activeFeedback == AiMessageFeedback.unhelpful
                        ? Icons.thumb_down_rounded
                        : Icons.thumb_down_outlined,
                    active: _activeFeedback == AiMessageFeedback.unhelpful,
                    activeColor: theme.destructive,
                    tooltip: 'Not helpful',
                    onTap: () => _setFeedback(AiMessageFeedback.unhelpful),
                  ),
                ],
              ),
            ),
          )
        : null;

    // ─── USER ROLE: Distinct sleek elevated right-aligned glass capsule ────
    if (isUser) {
      final bubbleRadius = BorderRadius.only(
        topLeft: Radius.circular(theme.radiusLg),
        topRight: Radius.circular(theme.radiusSm),
        bottomLeft: Radius.circular(theme.radiusLg),
        bottomRight: Radius.circular(theme.radiusLg),
      );
      final innerUserRadius = BorderRadius.only(
        topLeft: Radius.circular((theme.radiusLg - 1).clamp(0.0, 999.0)),
        topRight: Radius.circular((theme.radiusSm - 1).clamp(0.0, 999.0)),
        bottomLeft: Radius.circular((theme.radiusLg - 1).clamp(0.0, 999.0)),
        bottomRight: Radius.circular((theme.radiusLg - 1).clamp(0.0, 999.0)),
      );
      final userSurfaceTop = Color.lerp(
        theme.surfaceElevated,
        ai.surfaceTint,
        theme.isDark ? 0.54 : 0.58,
      )!;
      final userSurfaceBottom = Color.lerp(
        theme.surface,
        theme.surfaceElevated,
        theme.isDark ? 0.65 : 0.85,
      )!;

      final userCard = Container(
        padding: const EdgeInsets.all(1.1),
        decoration: BoxDecoration(
          borderRadius: bubbleRadius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              ai.cyan.withValues(alpha: theme.isDark ? 0.48 : 0.36),
              ai.violet.withValues(alpha: theme.isDark ? 0.38 : 0.28),
              theme.borderStrong.withValues(alpha: theme.isDark ? 0.72 : 0.55),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: ai.glow.withValues(alpha: theme.isDark ? 0.14 : 0.08),
              blurRadius: 16,
              spreadRadius: -4,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: innerUserRadius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [userSurfaceTop, userSurfaceBottom],
            ),
          ),
          child: innerContent,
        ),
      );

      final userBody = ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.maxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.senderName != null ||
                widget.timestamp != null ||
                widget.modelTag != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (widget.senderName != null)
                      Text(
                        widget.senderName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.foreground,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                        ),
                      ),
                    if (widget.modelTag != null)
                      _ModelTagBadge(label: widget.modelTag!),
                    if (widget.timestamp != null)
                      Text(
                        widget.timestamp!,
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
            userCard,
            ?actionDock,
          ],
        ),
      );

      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(child: userBody),
          const SizedBox(width: 10),
          avatarWidget,
        ],
      );
    }

    // ─── ASSISTANT ROLE: Spatial Neural Thread Card with Left Telemetry Spine ─
    final assistantSurfaceStart = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark ? 0.72 : 0.56,
    )!;
    final assistantSurfaceEnd = Color.lerp(
      theme.surface,
      ai.surfaceTint,
      theme.isDark ? 0.34 : 0.22,
    )!;

    final threadRadius = BorderRadius.only(
      topLeft: Radius.circular(math.max(4.0, theme.radiusSm * 0.6)),
      topRight: Radius.circular(theme.radiusLg),
      bottomLeft: Radius.circular(theme.radiusMd),
      bottomRight: Radius.circular(theme.radiusLg),
    );

    final hasMetadata = widget.senderName != null ||
        widget.modelTag != null ||
        widget.latencyLabel != null ||
        widget.tokenLabel != null ||
        widget.timestamp != null ||
        widget.isStreaming;

    final spatialCard = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            assistantSurfaceStart.withValues(alpha: theme.isDark ? 0.90 : 0.96),
            assistantSurfaceEnd.withValues(alpha: theme.isDark ? 0.72 : 0.86),
          ],
        ),
        borderRadius: threadRadius,
        border: Border.all(
          color: widget.isStreaming
              ? ai.cyan.withValues(alpha: theme.isDark ? 0.45 : 0.36)
              : Color.lerp(
                  theme.border,
                  ai.violet,
                  theme.isDark ? 0.18 : 0.12,
                )!,
        ),
        boxShadow: [
          BoxShadow(
            color: ai.glow.withValues(
              alpha: widget.isStreaming
                  ? (theme.isDark ? 0.18 : 0.10)
                  : (theme.isDark ? 0.08 : 0.04),
            ),
            blurRadius: widget.isStreaming ? 20 : 14,
            spreadRadius: -4,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: threadRadius,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 13, 15, 12.5),
              child: innerContent,
            ),
            // Luminous top gradient hairline accent
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 1.6,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      ai.cyan.withValues(alpha: theme.isDark ? 0.92 : 0.80),
                      ai.violet.withValues(alpha: theme.isDark ? 0.85 : 0.72),
                      ai.emerald.withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
            // Subtle vertical corner energy bar along top-left edge
            Positioned(
              top: 0,
              left: 0,
              width: 2.2,
              height: 36,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      ai.cyan.withValues(alpha: theme.isDark ? 0.90 : 0.78),
                      ai.violet.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.maxWidth + 44),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Living Prism Orb / Avatar pinned top-left
            Positioned(
              left: 0,
              top: 0,
              child: avatarWidget,
            ),
            // Left Neural Telemetry Spine descending from orb to micro-node dot
            Positioned(
              left: 15,
              top: 38,
              bottom: 10,
              width: 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      ai.cyan.withValues(
                        alpha: widget.isStreaming
                            ? (theme.isDark ? 0.92 : 0.80)
                            : (theme.isDark ? 0.68 : 0.52),
                      ),
                      ai.violet.withValues(
                        alpha: widget.isStreaming
                            ? (theme.isDark ? 0.72 : 0.56)
                            : (theme.isDark ? 0.44 : 0.34),
                      ),
                      ai.violet.withValues(alpha: 0.08),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: ai.cyan.withValues(
                        alpha: widget.isStreaming
                            ? (theme.isDark ? 0.38 : 0.24)
                            : (theme.isDark ? 0.18 : 0.10),
                      ),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ),
            // Terminating glowing micro-node dot at the base of the telemetry spine
            Positioned(
              left: 12.5,
              bottom: 5,
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [ai.cyan, ai.violet],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: ai.violet.withValues(
                        alpha: theme.isDark ? 0.75 : 0.50,
                      ),
                      blurRadius: 7,
                      spreadRadius: 0.5,
                    ),
                  ],
                ),
              ),
            ),
            // Main spatial thread column (minHeight guarantees spine geometry)
            Padding(
              padding: const EdgeInsets.only(left: 44),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: 54,
                  maxWidth: widget.maxWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasMetadata)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 7, top: 2),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 5,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (widget.senderName != null)
                              Text(
                                widget.senderName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: theme.foreground,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.1,
                                ),
                              ),
                            if (widget.modelTag != null)
                              _ModelTagBadge(label: widget.modelTag!),
                            if (widget.latencyLabel != null ||
                                widget.tokenLabel != null)
                              _TelemetryMetricPill(
                                latencyLabel: widget.latencyLabel,
                                tokenLabel: widget.tokenLabel,
                              ),
                            if (widget.isStreaming) _LiveStreamingPill(),
                            if (widget.timestamp != null)
                              Text(
                                widget.timestamp!,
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
                    spatialCard,
                    ?actionDock,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TelemetryMetricPill extends StatelessWidget {
  const _TelemetryMetricPill({
    this.latencyLabel,
    this.tokenLabel,
  });

  final String? latencyLabel;
  final String? tokenLabel;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    final parts = <String>[
      ?latencyLabel,
      ?tokenLabel,
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2),
      decoration: BoxDecoration(
        color: Color.lerp(
          theme.surfaceElevated,
          ai.surfaceTint,
          theme.isDark ? 0.55 : 0.45,
        ),
        borderRadius: BorderRadius.circular(theme.radiusSm),
        border: Border.all(
          color: ai.emerald.withValues(alpha: theme.isDark ? 0.34 : 0.28),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.bolt_rounded,
            size: 10.5,
            color: ai.emerald,
          ),
          const SizedBox(width: 3),
          Text(
            parts.join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.mutedForeground,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveStreamingPill extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: ai.cyan.withValues(alpha: theme.isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: ai.cyan.withValues(alpha: theme.isDark ? 0.50 : 0.38),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ai.cyan,
              boxShadow: [
                BoxShadow(
                  color: ai.cyan.withValues(alpha: 0.8),
                  blurRadius: 5,
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Text(
            'LIVE',
            style: TextStyle(
              color: theme.isDark ? ai.cyan : theme.foreground,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineCitationDrawer extends StatelessWidget {
  const _InlineCitationDrawer({
    required this.citation,
    required this.displayIndex,
    required this.onClose,
  });

  final AiCitation citation;
  final int displayIndex;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    final drawerBg = Color.lerp(
      theme.surfaceElevated,
      ai.surfaceTint,
      theme.isDark ? 0.72 : 0.58,
    )!;

    return Container(
      padding: const EdgeInsets.fromLTRB(11, 9, 10, 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(drawerBg, ai.cyan, theme.isDark ? 0.08 : 0.05)!,
            drawerBg,
          ],
        ),
        borderRadius: theme.borderRadiusMd,
        border: Border.all(
          color: ai.cyan.withValues(alpha: theme.isDark ? 0.38 : 0.30),
        ),
        boxShadow: [
          BoxShadow(
            color: ai.cyan.withValues(alpha: theme.isDark ? 0.14 : 0.08),
            blurRadius: 12,
            spreadRadius: -3,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 19,
                height: 19,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [ai.cyan, ai.violet]),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$displayIndex',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  citation.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.foreground,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: ai.emerald.withValues(
                    alpha: theme.isDark ? 0.18 : 0.12,
                  ),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: ai.emerald.withValues(
                      alpha: theme.isDark ? 0.45 : 0.34,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      size: 10.5,
                      color: ai.emerald,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      'VERIFIED',
                      style: TextStyle(
                        color: theme.isDark ? ai.emerald : theme.foreground,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: onClose,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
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
          if (citation.snippet != null) ...[
            const SizedBox(height: 6),
            Text(
              citation.snippet!,
              style: TextStyle(
                color: theme.foreground.withValues(alpha: 0.86),
                fontSize: 12,
                height: 1.48,
              ),
            ),
          ],
          if (citation.source != null || citation.url != null) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (citation.source != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.public_rounded,
                        size: 11.5,
                        color: ai.cyan,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        citation.source!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.foreground,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                if (citation.url != null)
                  Text(
                    citation.url!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.mutedForeground,
                      fontSize: 10.5,
                      fontFamily: 'monospace',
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

class _ModelTagBadge extends StatelessWidget {
  const _ModelTagBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ai.cyan.withValues(alpha: theme.isDark ? 0.18 : 0.12),
            ai.violet.withValues(alpha: theme.isDark ? 0.16 : 0.10),
          ],
        ),
        borderRadius: BorderRadius.circular(theme.radiusSm),
        border: Border.all(
          color: ai.cyan.withValues(alpha: theme.isDark ? 0.42 : 0.34),
        ),
        boxShadow: [
          BoxShadow(
            color: ai.cyan.withValues(alpha: theme.isDark ? 0.18 : 0.10),
            blurRadius: 8,
            spreadRadius: -1,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5.5,
            height: 5.5,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [ai.cyan, ai.violet]),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: ai.cyan.withValues(alpha: 0.85),
                  blurRadius: 5,
                  spreadRadius: 0.5,
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: theme.foreground,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DefaultAvatar extends StatelessWidget {
  const _DefaultAvatar({
    required this.role,
    required this.isStreaming,
  });

  final AiMessageRole role;
  final bool isStreaming;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final isAssistant = role == AiMessageRole.assistant;

    if (isAssistant) {
      return AiPrismOrb(
        size: 32,
        active: isStreaming,
        speaking: isStreaming,
      );
    }

    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(
              theme.surfaceElevated,
              ai.surfaceTint,
              theme.isDark ? 0.5 : 0.4,
            )!,
            theme.surface,
          ],
        ),
        shape: BoxShape.circle,
        border: Border.all(
          color: Color.lerp(
            theme.borderStrong,
            ai.violet,
            theme.isDark ? 0.25 : 0.18,
          )!,
        ),
        boxShadow: [
          BoxShadow(
            color: ai.glow.withValues(alpha: theme.isDark ? 0.10 : 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.person_outline_rounded,
        size: 16,
        color: theme.foreground,
      ),
    );
  }
}

class _CitationChip extends StatefulWidget {
  const _CitationChip({
    required this.citation,
    required this.displayIndex,
    required this.selected,
    required this.onTap,
  });

  final AiCitation citation;
  final int displayIndex;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_CitationChip> createState() => _CitationChipState();
}

class _CitationChipState extends State<_CitationChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final baseBg = Color.lerp(
      theme.surfaceElevated,
      ai.surfaceTint,
      theme.isDark ? 0.55 : 0.45,
    )!;
    final activeBg = Color.lerp(
      baseBg,
      ai.cyan,
      theme.isDark ? 0.22 : 0.14,
    )!;
    final hoverBg = Color.lerp(
      baseBg,
      ai.cyan,
      theme.isDark ? 0.14 : 0.09,
    )!;

    final highlighted = widget.selected || _hovered;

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
              : const Duration(milliseconds: 150),
          padding: const EdgeInsets.fromLTRB(5, 4, 9, 4),
          decoration: BoxDecoration(
            color: widget.selected ? activeBg : (_hovered ? hoverBg : baseBg),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: widget.selected
                  ? ai.cyan.withValues(alpha: theme.isDark ? 0.82 : 0.65)
                  : (_hovered
                      ? ai.cyan.withValues(alpha: theme.isDark ? 0.68 : 0.54)
                      : ai.cyan.withValues(alpha: theme.isDark ? 0.24 : 0.20)),
            ),
            boxShadow: highlighted
                ? [
                    BoxShadow(
                      color: ai.cyan.withValues(
                        alpha: widget.selected
                            ? (theme.isDark ? 0.32 : 0.18)
                            : (theme.isDark ? 0.24 : 0.14),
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
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: widget.selected
                        ? [ai.cyan, ai.violet]
                        : [
                            ai.cyan.withValues(
                              alpha: theme.isDark ? 0.30 : 0.20,
                            ),
                            ai.violet.withValues(
                              alpha: theme.isDark ? 0.24 : 0.14,
                            ),
                          ],
                  ),
                  border: Border.all(
                    color: ai.cyan.withValues(
                      alpha: theme.isDark ? 0.62 : 0.48,
                    ),
                    width: 1,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${widget.displayIndex}',
                  style: TextStyle(
                    color: widget.selected
                        ? Colors.white
                        : (theme.isDark ? ai.cyan : theme.foreground),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Text(
                  widget.citation.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.foreground,
                    fontSize: 11.5,
                    fontWeight:
                        widget.selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
              if (widget.citation.source != null) ...[
                const SizedBox(width: 5),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 96),
                  child: Text(
                    widget.citation.source!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.mutedForeground,
                      fontSize: 10.5,
                    ),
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

class _BubbleActionButton extends StatefulWidget {
  const _BubbleActionButton({
    required this.icon,
    required this.onTap,
    this.label,
    this.active = false,
    this.activeColor,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? label;
  final bool active;
  final Color? activeColor;
  final String? tooltip;

  @override
  State<_BubbleActionButton> createState() => _BubbleActionButtonState();
}

class _BubbleActionButtonState extends State<_BubbleActionButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final accent = widget.active
        ? (widget.activeColor ?? ai.cyan)
        : ai.cyan;
    final fg = widget.active
        ? accent
        : (_hovered ? theme.foreground : theme.mutedForeground);

    final Color bg;
    if (widget.active) {
      bg = accent.withValues(alpha: theme.isDark ? 0.18 : 0.12);
    } else if (_hovered) {
      bg = ai.cyan.withValues(alpha: theme.isDark ? 0.16 : 0.11);
    } else {
      bg = accent.withValues(alpha: 0.0);
    }

    final Color borderColor;
    if (widget.active) {
      borderColor = accent.withValues(alpha: theme.isDark ? 0.42 : 0.32);
    } else if (_hovered) {
      borderColor = ai.cyan.withValues(alpha: theme.isDark ? 0.45 : 0.35);
    } else {
      borderColor = accent.withValues(alpha: 0.0);
    }

    Widget button = MouseRegion(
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
          padding: EdgeInsets.symmetric(
            horizontal: widget.label != null ? 8 : 6,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(theme.radiusSm),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: _hovered || widget.active
                ? [
                    BoxShadow(
                      color: accent.withValues(
                        alpha: theme.isDark ? 0.22 : 0.12,
                      ),
                      blurRadius: 8,
                      spreadRadius: -1,
                    ),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 14, color: fg),
              if (widget.label != null) ...[
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    widget.label!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      button = Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}
