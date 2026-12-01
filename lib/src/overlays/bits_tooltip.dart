import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Placement of a [BitsTooltip] relative to its target widget.
enum BitsTooltipPlacement {
  top,
  bottom,
  left,
  right,
}

/// Crisp floating tooltip with hover delay and fade+slide animation.
class BitsTooltip extends StatefulWidget {
  const BitsTooltip({
    super.key,
    required this.message,
    required this.child,
    this.richContent,
    this.shortcut,
    this.placement = BitsTooltipPlacement.top,
    this.waitDuration = const Duration(milliseconds: 320),
    this.offset = 8,
    this.maxWidth = 260,
  });

  final String message;
  final Widget? richContent;
  final String? shortcut;
  final Widget child;
  final BitsTooltipPlacement placement;
  final Duration waitDuration;
  final double offset;
  final double maxWidth;

  @override
  State<BitsTooltip> createState() => _BitsTooltipState();
}

class _BitsTooltipState extends State<BitsTooltip>
    with SingleTickerProviderStateMixin {
  final LayerLink _layerLink = LayerLink();
  late final AnimationController _controller;
  late final CurvedAnimation _curved;
  Timer? _showTimer;
  Timer? _autoHideTimer;
  OverlayEntry? _entry;
  bool _isVisible = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      reverseDuration: const Duration(milliseconds: 100),
    );
    _curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeIn,
    );
  }

  @override
  void dispose() {
    _showTimer?.cancel();
    _autoHideTimer?.cancel();
    _removeEntry();
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onHoverEnter() {
    _autoHideTimer?.cancel();
    _showTimer?.cancel();
    _showTimer = Timer(widget.waitDuration, () {
      if (mounted) {
        _showTooltip();
      }
    });
  }

  void _onHoverExit() {
    _showTimer?.cancel();
    _autoHideTimer?.cancel();
    _hideTooltip();
  }

  void _onLongPress() {
    _showTimer?.cancel();
    _showTooltip();
    _autoHideTimer?.cancel();
    _autoHideTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        _hideTooltip();
      }
    });
  }

  void _showTooltip() {
    if (_isVisible) return;
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    _isVisible = true;
    _entry = OverlayEntry(
      builder: (overlayContext) {
        final theme = BitsTheme.of(context);
        final anchors = _resolveAnchors(widget.placement, widget.offset);
        final bg = theme.isDark
            ? const Color(0xFF1A1430)
            : const Color(0xFF141024);
        const fg = Color(0xFFF8F7FC);

        return IgnorePointer(
          child: Stack(
            children: [
              CompositedTransformFollower(
                link: _layerLink,
                showWhenUnlinked: false,
                targetAnchor: anchors.targetAnchor,
                followerAnchor: anchors.followerAnchor,
                offset: anchors.offset,
                child: FadeTransition(
                  opacity: _curved,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: anchors.slideBegin,
                      end: Offset.zero,
                    ).animate(_curved),
                    child: Material(
                      type: MaterialType.transparency,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: widget.maxWidth),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(theme.radiusSm),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.35),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            child: widget.richContent ??
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        widget.message,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: fg,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                    if (widget.shortcut != null) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.12,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          widget.shortcut!,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: fg.withValues(alpha: 0.85),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    overlay.insert(_entry!);
    if (disableAnimations) {
      _controller.value = 1.0;
    } else {
      _controller.forward(from: 0.0);
    }
  }

  Future<void> _hideTooltip() async {
    if (!_isVisible) return;
    _isVisible = false;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!disableAnimations) {
      await _controller.reverse();
    } else {
      _controller.value = 0.0;
    }
    if (!mounted || !_isVisible) {
      _removeEntry();
    }
  }

  void _removeEntry() {
    _entry?.remove();
    _entry = null;
  }

  ({
    Alignment targetAnchor,
    Alignment followerAnchor,
    Offset offset,
    Offset slideBegin,
  }) _resolveAnchors(BitsTooltipPlacement placement, double gap) {
    return switch (placement) {
      BitsTooltipPlacement.top => (
          targetAnchor: Alignment.topCenter,
          followerAnchor: Alignment.bottomCenter,
          offset: Offset(0, -gap),
          slideBegin: const Offset(0, 0.16),
        ),
      BitsTooltipPlacement.bottom => (
          targetAnchor: Alignment.bottomCenter,
          followerAnchor: Alignment.topCenter,
          offset: Offset(0, gap),
          slideBegin: const Offset(0, -0.16),
        ),
      BitsTooltipPlacement.left => (
          targetAnchor: Alignment.centerLeft,
          followerAnchor: Alignment.centerRight,
          offset: Offset(-gap, 0),
          slideBegin: const Offset(0.16, 0),
        ),
      BitsTooltipPlacement.right => (
          targetAnchor: Alignment.centerRight,
          followerAnchor: Alignment.centerLeft,
          offset: Offset(gap, 0),
          slideBegin: const Offset(-0.16, 0),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: MouseRegion(
        onEnter: (_) => _onHoverEnter(),
        onExit: (_) => _onHoverExit(),
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onLongPress: _onLongPress,
          child: widget.child,
        ),
      ),
    );
  }
}
