import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// Placement of a [BitsPopover] relative to its trigger widget.
enum BitsPopoverAlignment {
  topStart,
  topCenter,
  topEnd,
  bottomStart,
  bottomCenter,
  bottomEnd,
  leftCenter,
  rightCenter,
}

/// Optional programmatic controller for [BitsPopover].
class BitsPopoverController extends ChangeNotifier {
  bool _isOpen = false;

  bool get isOpen => _isOpen;

  void open() {
    if (_isOpen) return;
    _isOpen = true;
    notifyListeners();
  }

  void close() {
    if (!_isOpen) return;
    _isOpen = false;
    notifyListeners();
  }

  void toggle() {
    _isOpen = !_isOpen;
    notifyListeners();
  }
}

/// Anchored floating popover overlay with outside-tap dismiss and scale+fade motion.
class BitsPopover extends StatefulWidget {
  const BitsPopover({
    super.key,
    required this.child,
    required this.content,
    this.controller,
    this.alignment = BitsPopoverAlignment.bottomCenter,
    this.offset = 8,
    this.maxWidth = 320,
    this.padding = const EdgeInsets.all(14),
    this.closeOnTapOutside = true,
    this.onOpenChanged,
  });

  final Widget child;
  final Widget content;
  final BitsPopoverController? controller;
  final BitsPopoverAlignment alignment;
  final double offset;
  final double maxWidth;
  final EdgeInsetsGeometry padding;
  final bool closeOnTapOutside;
  final ValueChanged<bool>? onOpenChanged;

  @override
  State<BitsPopover> createState() => _BitsPopoverState();
}

class _BitsPopoverState extends State<BitsPopover>
    with SingleTickerProviderStateMixin {
  final LayerLink _layerLink = LayerLink();
  late final AnimationController _animController;
  late final CurvedAnimation _curved;
  final FocusNode _overlayFocusNode = FocusNode();
  BitsPopoverController? _internalController;
  OverlayEntry? _entry;

  BitsPopoverController get _effectiveController =>
      widget.controller ?? (_internalController ??= BitsPopoverController());

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 170),
      reverseDuration: const Duration(milliseconds: 130),
    );
    _curved = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _effectiveController.addListener(_handleControllerChanged);
    if (_effectiveController.isOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _effectiveController.isOpen) {
          _showOverlay();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant BitsPopover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _internalController)
          ?.removeListener(_handleControllerChanged);
      _effectiveController.addListener(_handleControllerChanged);
    }
    _entry?.markNeedsBuild();
  }

  @override
  void dispose() {
    _effectiveController.removeListener(_handleControllerChanged);
    _internalController?.dispose();
    _removeOverlayImmediate();
    _curved.dispose();
    _animController.dispose();
    _overlayFocusNode.dispose();
    super.dispose();
  }

  void _handleControllerChanged() {
    if (!mounted) return;
    if (_effectiveController.isOpen) {
      _showOverlay();
    } else {
      _hideOverlay();
    }
    widget.onOpenChanged?.call(_effectiveController.isOpen);
  }

  void _showOverlay() {
    if (_entry != null) {
      _animController.forward();
      return;
    }

    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    _entry = OverlayEntry(
      builder: (overlayContext) {
        final theme = BitsTheme.of(context);
        final anchors = _resolveAnchors(widget.alignment, widget.offset);

        return BitsTheme(
          data: theme,
          child: Stack(
            children: [
              if (widget.closeOnTapOutside)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => _effectiveController.close(),
                  ),
                ),
              CompositedTransformFollower(
                link: _layerLink,
                showWhenUnlinked: false,
                targetAnchor: anchors.targetAnchor,
                followerAnchor: anchors.followerAnchor,
                offset: anchors.offset,
                child: CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.escape): () {
                      _effectiveController.close();
                    },
                  },
                  child: Focus(
                    focusNode: _overlayFocusNode,
                    autofocus: true,
                    child: FadeTransition(
                      opacity: _curved,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.94, end: 1.0)
                            .animate(_curved),
                        alignment: anchors.followerAnchor,
                        child: Material(
                          type: MaterialType.transparency,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: widget.maxWidth,
                            ),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: theme.surfaceElevated,
                                borderRadius: theme.borderRadiusMd,
                                border: Border.all(
                                  color: theme.borderStrong.withValues(
                                    alpha: 0.85,
                                  ),
                                ),
                                boxShadow: theme.floatingShadow,
                              ),
                              child: Padding(
                                padding: widget.padding,
                                child: DefaultTextStyle(
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: theme.foreground,
                                  ),
                                  child: widget.content,
                                ),
                              ),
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
      _animController.value = 1.0;
    } else {
      _animController.forward(from: 0.0);
    }
  }

  Future<void> _hideOverlay() async {
    if (_entry == null) return;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!disableAnimations) {
      await _animController.reverse();
    } else {
      _animController.value = 0.0;
    }
    if (!mounted || !_effectiveController.isOpen) {
      _removeOverlayImmediate();
    }
  }

  void _removeOverlayImmediate() {
    _entry?.remove();
    _entry = null;
  }

  ({Alignment targetAnchor, Alignment followerAnchor, Offset offset})
      _resolveAnchors(BitsPopoverAlignment alignment, double gap) {
    return switch (alignment) {
      BitsPopoverAlignment.topStart => (
          targetAnchor: Alignment.topLeft,
          followerAnchor: Alignment.bottomLeft,
          offset: Offset(0, -gap),
        ),
      BitsPopoverAlignment.topCenter => (
          targetAnchor: Alignment.topCenter,
          followerAnchor: Alignment.bottomCenter,
          offset: Offset(0, -gap),
        ),
      BitsPopoverAlignment.topEnd => (
          targetAnchor: Alignment.topRight,
          followerAnchor: Alignment.bottomRight,
          offset: Offset(0, -gap),
        ),
      BitsPopoverAlignment.bottomStart => (
          targetAnchor: Alignment.bottomLeft,
          followerAnchor: Alignment.topLeft,
          offset: Offset(0, gap),
        ),
      BitsPopoverAlignment.bottomCenter => (
          targetAnchor: Alignment.bottomCenter,
          followerAnchor: Alignment.topCenter,
          offset: Offset(0, gap),
        ),
      BitsPopoverAlignment.bottomEnd => (
          targetAnchor: Alignment.bottomRight,
          followerAnchor: Alignment.topRight,
          offset: Offset(0, gap),
        ),
      BitsPopoverAlignment.leftCenter => (
          targetAnchor: Alignment.centerLeft,
          followerAnchor: Alignment.centerRight,
          offset: Offset(-gap, 0),
        ),
      BitsPopoverAlignment.rightCenter => (
          targetAnchor: Alignment.centerRight,
          followerAnchor: Alignment.centerLeft,
          offset: Offset(gap, 0),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => _effectiveController.toggle(),
        child: widget.child,
      ),
    );
  }
}
