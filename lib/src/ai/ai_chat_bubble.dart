import 'dart:async';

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
  });

  final String title;
  final String? source;
  final String? url;
  final int? index;
}

/// User & Assistant AI chat message bubble with living holographic prism orb
/// avatar, glowing model badge, neural hairline assistant card, Perplexity-style
/// citation chips, and a floating glass action micro-dock.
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

  @override
  State<AiChatBubble> createState() => _AiChatBubbleState();
}

class _AiChatBubbleState extends State<AiChatBubble> {
  bool _copied = false;
  Timer? _copyTimer;
  AiMessageFeedback _localFeedback = AiMessageFeedback.none;

  AiMessageFeedback get _activeFeedback => widget.feedback ?? _localFeedback;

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

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);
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
            borderRadius: theme.borderRadiusSm,
            border: Border.all(
              color: ai.cyan.withValues(alpha: theme.isDark ? 0.24 : 0.18),
            ),
          ),
          child: widget.child ??
              Text(
                widget.content!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.mutedForeground,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
        ),
      );
    }

    final avatarWidget = widget.avatar ??
        _DefaultAvatar(
          role: widget.role,
          isStreaming: widget.isStreaming,
        );

    final bubbleRadius = BorderRadius.only(
      topLeft: Radius.circular(isUser ? theme.radiusLg : theme.radiusSm),
      topRight: Radius.circular(isUser ? theme.radiusSm : theme.radiusLg),
      bottomLeft: Radius.circular(theme.radiusLg),
      bottomRight: Radius.circular(theme.radiusLg),
    );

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
              height: 1.55,
              letterSpacing: -0.1,
            ),
          ),
        if (widget.citations.isNotEmpty) ...[
          const SizedBox(height: 11),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < widget.citations.length; i++)
                _CitationChip(
                  citation: widget.citations[i],
                  displayIndex: widget.citations[i].index ?? (i + 1),
                  onTap: widget.onCitationTap != null
                      ? () => widget.onCitationTap!(widget.citations[i])
                      : null,
                ),
            ],
          ),
        ],
      ],
    );

    final Widget bubbleCard;
    if (isUser) {
      final innerUserRadius = BorderRadius.only(
        topLeft: Radius.circular((theme.radiusLg - 1).clamp(0.0, 999.0)),
        topRight: Radius.circular((theme.radiusSm - 1).clamp(0.0, 999.0)),
        bottomLeft: Radius.circular((theme.radiusLg - 1).clamp(0.0, 999.0)),
        bottomRight: Radius.circular((theme.radiusLg - 1).clamp(0.0, 999.0)),
      );
      final userSurfaceTop = Color.lerp(
        theme.surfaceElevated,
        ai.surfaceTint,
        theme.isDark ? 0.50 : 0.55,
      )!;
      final userSurfaceBottom = Color.lerp(
        theme.surface,
        theme.surfaceElevated,
        theme.isDark ? 0.65 : 0.85,
      )!;

      bubbleCard = Container(
        padding: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          borderRadius: bubbleRadius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              ai.cyan.withValues(alpha: theme.isDark ? 0.44 : 0.34),
              ai.violet.withValues(alpha: theme.isDark ? 0.36 : 0.26),
              theme.borderStrong.withValues(alpha: theme.isDark ? 0.70 : 0.55),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: ai.glow.withValues(alpha: theme.isDark ? 0.12 : 0.07),
              blurRadius: 14,
              spreadRadius: -4,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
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
    } else {
      final assistantSurface = Color.lerp(
        theme.surface,
        ai.surfaceTint,
        theme.isDark ? 0.68 : 0.52,
      )!;

      bubbleCard = Container(
        decoration: BoxDecoration(
          color: assistantSurface.withValues(alpha: theme.isDark ? 0.92 : 0.96),
          borderRadius: bubbleRadius,
          border: Border.all(
            color: widget.isStreaming
                ? ai.cyan.withValues(alpha: theme.isDark ? 0.42 : 0.34)
                : Color.lerp(
                    theme.border,
                    ai.violet,
                    theme.isDark ? 0.16 : 0.12,
                  )!,
          ),
          boxShadow: [
            BoxShadow(
              color: ai.glow.withValues(
                alpha: widget.isStreaming
                    ? (theme.isDark ? 0.18 : 0.10)
                    : (theme.isDark ? 0.10 : 0.05),
              ),
              blurRadius: widget.isStreaming ? 20 : 14,
              spreadRadius: -4,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: bubbleRadius,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12.5, 14, 11.5),
                child: innerContent,
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 1.5,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        ai.cyan.withValues(alpha: theme.isDark ? 0.92 : 0.80),
                        ai.violet.withValues(alpha: theme.isDark ? 0.90 : 0.78),
                        ai.emerald.withValues(
                          alpha: theme.isDark ? 0.85 : 0.72,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final bubbleBody = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.maxWidth),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.senderName != null ||
              widget.timestamp != null ||
              widget.modelTag != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.senderName != null)
                    Flexible(
                      child: Text(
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
                    ),
                  if (widget.modelTag != null) ...[
                    if (widget.senderName != null) const SizedBox(width: 6),
                    Flexible(
                      child: _ModelTagBadge(label: widget.modelTag!),
                    ),
                  ],
                  if (widget.timestamp != null) ...[
                    if (widget.senderName != null || widget.modelTag != null)
                      const SizedBox(width: 6),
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
                ],
              ),
            ),
          bubbleCard,
          if (shouldShowActions && !widget.isStreaming) ...[
            const SizedBox(height: 7),
            Container(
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
          ],
        ],
      ),
    );

    return Row(
      mainAxisAlignment:
          isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isUser) ...[
          avatarWidget,
          const SizedBox(width: 10),
        ],
        Flexible(child: bubbleBody),
        if (isUser) ...[
          const SizedBox(width: 10),
          avatarWidget,
        ],
      ],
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
    this.onTap,
  });

  final AiCitation citation;
  final int displayIndex;
  final VoidCallback? onTap;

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
    final hoverBg = Color.lerp(
      baseBg,
      ai.cyan,
      theme.isDark ? 0.14 : 0.09,
    )!;

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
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
            color: _hovered ? hoverBg : baseBg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: _hovered
                  ? ai.cyan.withValues(alpha: theme.isDark ? 0.68 : 0.54)
                  : ai.cyan.withValues(alpha: theme.isDark ? 0.24 : 0.20),
            ),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: ai.cyan.withValues(
                        alpha: theme.isDark ? 0.24 : 0.14,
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
                    colors: [
                      ai.cyan.withValues(alpha: theme.isDark ? 0.30 : 0.20),
                      ai.violet.withValues(alpha: theme.isDark ? 0.24 : 0.14),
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
                    color: theme.isDark ? ai.cyan : theme.foreground,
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
                    fontWeight: FontWeight.w500,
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
