import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Stacked 3D perspective card deck where the front card periodically (or on
/// tap) drops away and cycles smoothly to the back while remaining cards step
/// forward.
class CardSwap extends StatefulWidget {
  const CardSwap({
    super.key,
    required this.cards,
    this.width = 300,
    this.height = 220,
    this.cardDistance = 28,
    this.verticalDistance = 26,
    this.delay = const Duration(milliseconds: 3600),
    this.swapDuration = const Duration(milliseconds: 900),
    this.pauseOnHover = true,
    this.autoSwap = true,
    this.skewAmount = 4.0,
    this.dropDistance = 220,
    this.borderRadius,
    this.onCardClick,
    this.onCardChanged,
  });

  /// Cards to cycle through the deck.
  final List<Widget> cards;

  /// Width of each card.
  final double width;

  /// Height of each card.
  final double height;

  /// Horizontal step between stacked cards.
  final double cardDistance;

  /// Vertical step upward between stacked cards.
  final double verticalDistance;

  /// Interval between automatic swaps.
  final Duration delay;

  /// Total duration of one drop-and-promote swap cycle.
  final Duration swapDuration;

  /// Pause auto-swapping while pointer hovers over the deck.
  final bool pauseOnHover;

  /// Whether cards cycle automatically.
  final bool autoSwap;

  /// Subtle 3D Y-skew angle in degrees for perspective depth.
  final double skewAmount;

  /// Vertical distance the exiting front card drops before returning to back.
  final double dropDistance;

  /// Corner radius for each card frame.
  final BorderRadius? borderRadius;

  /// Callback invoked with the original card index when tapped.
  final ValueChanged<int>? onCardClick;

  /// Callback invoked when the front card index changes.
  final ValueChanged<int>? onCardChanged;

  @override
  State<CardSwap> createState() => _CardSwapState();
}

class _CardSwapState extends State<CardSwap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<int> _order;
  Timer? _timer;
  bool _isHovered = false;
  bool _isSwapping = false;

  @override
  void initState() {
    super.initState();
    _order = List<int>.generate(widget.cards.length, (i) => i);
    _controller = AnimationController(
      vsync: this,
      duration: widget.swapDuration,
    )..addStatusListener(_handleAnimationStatus);
    _scheduleNextSwap();
  }

  @override
  void didUpdateWidget(CardSwap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cards.length != widget.cards.length) {
      _order = List<int>.generate(widget.cards.length, (i) => i);
      _controller.reset();
      _isSwapping = false;
    }
    if (oldWidget.swapDuration != widget.swapDuration) {
      _controller.duration = widget.swapDuration;
    }
    if (oldWidget.autoSwap != widget.autoSwap ||
        oldWidget.delay != widget.delay) {
      _scheduleNextSwap();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller
      ..removeStatusListener(_handleAnimationStatus)
      ..dispose();
    super.dispose();
  }

  void _scheduleNextSwap() {
    _timer?.cancel();
    if (!widget.autoSwap || widget.cards.length < 2) return;
    _timer = Timer.periodic(widget.delay, (_) {
      if (!mounted) return;
      if (widget.pauseOnHover && _isHovered) return;
      triggerSwap();
    });
  }

  /// Manually advances the front card to the back of the deck.
  void triggerSwap() {
    if (_isSwapping || _order.length < 2) return;
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reducedMotion) {
      setState(() {
        final front = _order.removeAt(0);
        _order.add(front);
      });
      widget.onCardChanged?.call(_order.first);
      return;
    }

    setState(() => _isSwapping = true);
    _controller.forward(from: 0);
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() {
        final front = _order.removeAt(0);
        _order.add(front);
        _isSwapping = false;
      });
      _controller.reset();
      widget.onCardChanged?.call(_order.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final radius = widget.borderRadius ?? theme.borderRadiusLg;
    final count = _order.length;

    if (count == 0) {
      return SizedBox(width: widget.width, height: widget.height);
    }

    final totalWidth = widget.width + (count - 1) * widget.cardDistance;
    final totalHeight = widget.height + (count - 1) * widget.verticalDistance;

    return MouseRegion(
      onEnter: (_) => _isHovered = true,
      onExit: (_) => _isHovered = false,
      child: SizedBox(
        width: totalWidth + 24,
        height: totalHeight + 36,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            // Phase 1 (0..0.52): front card drops down & tilts.
            // Phase 2 (0.35..0.85): remaining cards glide forward one slot.
            // Phase 3 (0.52..1.0): dropped card slides into the back slot.
            final dropT = Curves.easeInCubic.transform((t / 0.52).clamp(0.0, 1.0));
            final promoteT = Curves.easeOutBack
                .transform(((t - 0.30) / 0.58).clamp(0.0, 1.0));
            final returnT = Curves.easeOutCubic
                .transform(((t - 0.52) / 0.48).clamp(0.0, 1.0));

            final frontBehind = _isSwapping && t >= 0.52;

            // Build paint order from back to front.
            final paintSlots = <int>[];
            if (frontBehind) {
              paintSlots.add(0); // Dropping front card now sits behind the deck.
            }
            for (var slot = count - 1; slot >= 1; slot--) {
              paintSlots.add(slot);
            }
            if (!frontBehind) {
              paintSlots.add(0);
            }

            return Stack(
              alignment: Alignment.bottomLeft,
              clipBehavior: Clip.none,
              children: [
                for (final slot in paintSlots)
                  _buildSlotCard(
                    slot: slot,
                    cardIndex: _order[slot],
                    count: count,
                    dropT: dropT,
                    promoteT: promoteT,
                    returnT: returnT,
                    frontBehind: frontBehind,
                    theme: theme,
                    radius: radius,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSlotCard({
    required int slot,
    required int cardIndex,
    required int count,
    required double dropT,
    required double promoteT,
    required double returnT,
    required bool frontBehind,
    required BitsThemeData theme,
    required BorderRadius radius,
  }) {
    double dx;
    double dy;
    double scale;
    double opacity;
    double rotX = 0;
    double rotZ = 0;

    final backSlot = (count - 1).toDouble();

    if (slot == 0) {
      if (!_isSwapping) {
        dx = 0;
        dy = 0;
        scale = 1.0;
        opacity = 1.0;
      } else if (!frontBehind) {
        dx = -12 * dropT;
        dy = widget.dropDistance * dropT;
        scale = 1.0 - 0.08 * dropT;
        opacity = (1.0 - 0.65 * dropT).clamp(0.0, 1.0);
        rotX = 0.22 * dropT;
        rotZ = -0.06 * dropT;
      } else {
        final targetX = backSlot * widget.cardDistance;
        final targetY = -backSlot * widget.verticalDistance;
        final targetScale = math.max(0.84, 1.0 - backSlot * 0.04);
        dx = _lerp(-12, targetX, returnT);
        dy = _lerp(widget.dropDistance * 0.45, targetY, returnT);
        scale = _lerp(0.86, targetScale, returnT);
        opacity = _lerp(0.35, math.max(0.65, 1.0 - backSlot * 0.1), returnT);
        rotX = _lerp(0.12, 0.0, returnT);
        rotZ = _lerp(-0.04, 0.0, returnT);
      }
    } else {
      final effectiveSlot = _isSwapping ? slot - promoteT : slot.toDouble();
      dx = effectiveSlot * widget.cardDistance;
      dy = -effectiveSlot * widget.verticalDistance;
      scale = math.max(0.82, 1.0 - effectiveSlot * 0.04);
      opacity = math.max(0.55, 1.0 - effectiveSlot * 0.1);
    }

    final skewRad = widget.skewAmount * math.pi / 180.0;
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0014)
      ..multiply(Matrix4.translationValues(dx, dy, 0))
      ..multiply(Matrix4.rotationX(rotX))
      ..multiply(Matrix4.rotationZ(rotZ))
      ..multiply(Matrix4.skewY(-skewRad * 0.35))
      ..multiply(Matrix4.diagonal3Values(scale, scale, 1));

    final isFront = slot == 0 && !frontBehind;

    return Positioned(
      left: 8,
      bottom: 8,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform(
          alignment: Alignment.center,
          transform: matrix,
          child: MouseRegion(
            cursor: isFront
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            child: GestureDetector(
              onTap: () {
                widget.onCardClick?.call(cardIndex);
                if (isFront) {
                  triggerSwap();
                }
              },
              child: Container(
                width: widget.width,
                height: widget.height,
                decoration: BoxDecoration(
                  color: theme.surfaceElevated,
                  borderRadius: radius,
                  border: Border.all(
                    color: isFront
                        ? theme.borderStrong
                        : theme.border,
                    width: 1.2,
                  ),
                  boxShadow: theme.floatingShadow,
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: widget.cards[cardIndex],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;
}
