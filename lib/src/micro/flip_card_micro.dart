import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// A crisp 3D perspective flip card that smoothly rotates 180 degrees around
/// the vertical (Y) or horizontal (X) axis with accurate backface culling and
/// a studio mid-flip specular lighting sheen.
class FlipCard extends StatefulWidget {
  const FlipCard({
    super.key,
    required this.front,
    required this.back,
    this.width,
    this.height,
    this.axis = Axis.horizontal,
    this.flipOnHover = false,
    this.duration = const Duration(milliseconds: 520),
    this.perspective = 0.0012,
    this.flipped,
    this.onFlip,
    this.borderRadius,
  });

  /// Widget shown on the front face (`0°`).
  final Widget front;

  /// Widget shown on the back face (`180°`).
  final Widget back;

  /// Optional explicit card width.
  final double? width;

  /// Optional explicit card height.
  final double? height;

  /// Flip direction: [Axis.horizontal] rotates around the Y-axis;
  /// [Axis.vertical] rotates around the X-axis.
  final Axis axis;

  /// When true, hovering flips to the back face and exiting returns to front.
  /// When false, tapping toggles the flip state.
  final bool flipOnHover;

  /// Duration of the 180-degree flip transition.
  final Duration duration;

  /// 3D perspective projection depth factor (`Matrix4` entry `[3, 2]`).
  final double perspective;

  /// Optional controlled flip state. Omit for self-managed tap/hover flipping.
  final bool? flipped;

  /// Called whenever the flip state changes.
  final ValueChanged<bool>? onFlip;

  /// Optional border radius for clipping the subtle mid-flip lighting sheen.
  final BorderRadius? borderRadius;

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _curved;
  bool _isFlipped = false;

  @override
  void initState() {
    super.initState();
    _isFlipped = widget.flipped ?? false;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: _isFlipped ? 1.0 : 0.0,
    );
    _curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubicEmphasized,
    );
  }

  @override
  void didUpdateWidget(FlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (widget.flipped != null && widget.flipped != _isFlipped) {
      _setFlipped(widget.flipped!, notify: false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _setFlipped(bool next, {bool notify = true}) {
    if (_isFlipped == next) return;
    _isFlipped = next;
    if (_reduceMotion) {
      _controller.value = next ? 1.0 : 0.0;
    } else if (next) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
    if (notify) {
      widget.onFlip?.call(next);
    }
  }

  void _toggle() => _setFlipped(!_isFlipped);

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final radius = widget.borderRadius ?? theme.borderRadiusLg;

    Widget content = AnimatedBuilder(
      animation: _curved,
      builder: (context, _) {
        final t = _curved.value.clamp(0.0, 1.0);
        final angle = t * math.pi;
        final isBackVisible = angle > math.pi / 2;

        // Subtle mid-flip breath lift & studio sheen intensity peaking near 90°
        final midSin = math.sin(angle);
        final liftScale = 1.0 + midSin * 0.032;
        final sheenAlpha = midSin * (theme.isDark ? 0.16 : 0.22);

        final matrix = Matrix4.identity()
          ..setEntry(3, 2, widget.perspective);
        if (widget.axis == Axis.horizontal) {
          matrix.rotateY(angle);
        } else {
          matrix.rotateX(angle);
        }

        // Counter-rotate back face by 180° so back content reads right-side up
        final faceChild = isBackVisible
            ? Transform(
                alignment: Alignment.center,
                transform: widget.axis == Axis.horizontal
                    ? (Matrix4.identity()..rotateY(math.pi))
                    : (Matrix4.identity()..rotateX(math.pi)),
                child: widget.back,
              )
            : widget.front;

        return Transform.scale(
          scale: _reduceMotion ? 1.0 : liftScale,
          child: Transform(
            alignment: Alignment.center,
            transform: matrix,
            child: Stack(
              fit: StackFit.passthrough,
              children: [
                faceChild,
                if (sheenAlpha > 0.005 && !_reduceMotion)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ClipRRect(
                        borderRadius: radius,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: widget.axis == Axis.horizontal
                                  ? Alignment(-1.4 + t * 2.8, -0.4)
                                  : Alignment(-0.4, -1.4 + t * 2.8),
                              end: widget.axis == Axis.horizontal
                                  ? Alignment(-0.2 + t * 2.8, 0.4)
                                  : Alignment(0.4, -0.2 + t * 2.8),
                              colors: [
                                const Color(0xFFFFFFFF).withValues(alpha: 0.0),
                                const Color(0xFFFFFFFF)
                                    .withValues(alpha: sheenAlpha),
                                const Color(0xFFFFFFFF).withValues(alpha: 0.0),
                              ],
                              stops: const [0.0, 0.5, 1.0],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (widget.width != null || widget.height != null) {
      content = SizedBox(
        width: widget.width,
        height: widget.height,
        child: content,
      );
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: widget.flipOnHover ? (_) => _setFlipped(true) : null,
      onExit: widget.flipOnHover ? (_) => _setFlipped(false) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.flipOnHover ? null : _toggle,
        child: content,
      ),
    );
  }
}
