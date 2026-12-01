import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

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

/// User & Assistant AI chat message bubble with avatar, sender metadata,
/// timestamp, citation chips, 1-click copy with checkmark feedback, regenerate,
/// and thumbs up/down feedback actions.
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
            color: theme.surfaceElevated,
            borderRadius: theme.borderRadiusSm,
            border: Border.all(color: theme.border),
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

    final avatarWidget = widget.avatar ?? _DefaultAvatar(role: widget.role);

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
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.senderName != null)
                    Text(
                      widget.senderName!,
                      style: TextStyle(
                        color: theme.foreground,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                      ),
                    ),
                  if (widget.modelTag != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: theme.surfaceElevated,
                        borderRadius: BorderRadius.circular(theme.radiusSm),
                        border: Border.all(color: theme.border),
                      ),
                      child: Text(
                        widget.modelTag!,
                        style: TextStyle(
                          color: theme.mutedForeground,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  if (widget.timestamp != null) ...[
                    const SizedBox(width: 6),
                    Text(
                      widget.timestamp!,
                      style: TextStyle(
                        color: theme.mutedForeground,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: isUser ? theme.surfaceElevated : theme.surface,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(isUser ? theme.radiusLg : theme.radiusSm),
                topRight:
                    Radius.circular(isUser ? theme.radiusSm : theme.radiusLg),
                bottomLeft: Radius.circular(theme.radiusLg),
                bottomRight: Radius.circular(theme.radiusLg),
              ),
              border: Border.all(
                color: isUser ? theme.borderStrong : theme.border,
              ),
            ),
            child: Column(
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
                  const SizedBox(height: 10),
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
            ),
          ),
          if (shouldShowActions && !widget.isStreaming) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 4,
              runSpacing: 4,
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

class _DefaultAvatar extends StatelessWidget {
  const _DefaultAvatar({required this.role});

  final AiMessageRole role;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final isAssistant = role == AiMessageRole.assistant;

    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: isAssistant ? theme.primary : theme.surfaceElevated,
        borderRadius: BorderRadius.circular(theme.radiusSm + 1),
        border: Border.all(
          color: isAssistant ? Colors.transparent : theme.border,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        isAssistant ? Icons.auto_awesome_rounded : Icons.person_outline_rounded,
        size: 15,
        color: isAssistant ? theme.primaryForeground : theme.foreground,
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
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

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
              : const Duration(milliseconds: 140),
          padding: const EdgeInsets.fromLTRB(5, 4, 8, 4),
          decoration: BoxDecoration(
            color: _hovered ? theme.surfaceHover : theme.surfaceElevated,
            borderRadius: theme.borderRadiusSm,
            border: Border.all(
              color: _hovered ? theme.borderStrong : theme.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: theme.primary.withValues(alpha: theme.isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${widget.displayIndex}',
                  style: TextStyle(
                    color: theme.foreground,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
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
                Text(
                  widget.citation.source!,
                  style: TextStyle(
                    color: theme.mutedForeground,
                    fontSize: 10.5,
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
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final fg = widget.active
        ? (widget.activeColor ?? theme.primary)
        : (_hovered ? theme.foreground : theme.mutedForeground);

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
              : const Duration(milliseconds: 130),
          padding: EdgeInsets.symmetric(
            horizontal: widget.label != null ? 7 : 6,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            color: _hovered
                ? theme.surfaceHover
                : theme.surfaceHover.withValues(alpha: 0.0),
            borderRadius: BorderRadius.circular(theme.radiusSm),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 14, color: fg),
              if (widget.label != null) ...[
                const SizedBox(width: 4),
                Text(
                  widget.label!,
                  style: TextStyle(
                    color: fg,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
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
