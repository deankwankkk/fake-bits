import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/bits_theme.dart';

/// Draggable Tinder/deck card stack with rotation-by-drag-X, spring snap-back,
/// and swipe-to-send-to-back gesture.
class CardStack extends StatefulWidget {
  const CardStack({
    super.key,
    required this.cards,
    this.cardWidth = 260,
    this.cardHeight = 320,
    this.sensitivity = 110,
    this.rotationFactor = 0.0018,
    this.randomRotation = true,
    this.sendToBackOnClick = false,
    this.borderRadius,
    this.onCardSwiped,
    this.onCardTap,
  });

  /// Cards displayed in the interactive deck (index 0 starts at the front).
  final List<Widget> cards;

  /// Width of each card.
  final double cardWidth;

  /// Height of each card.
  final double cardHeight;

  /// Drag distance threshold (in logical pixels) to trigger cycling to back.
  final double sensitivity;

  /// Radians of rotation per pixel of horizontal drag.
  final double rotationFactor;

  /// Adds subtle randomized resting angles to cards behind the front card.
  final bool randomRotation;

  /// When true, tapping the top card also animates it to the back.
  final bool sendToBackOnClick;

  /// Corner radius for each card.
  final BorderRadius? borderRadius;

  /// Invoked when a card is swiped to the back, providing original index and
  /// swipe direction.
  final void Function(int index, AxisDirection direction)? onCardSwiped;

  /// Invoked when the top card is tapped.
  final ValueChanged<int>? onCardTap;

  @override
  State<CardStack> createState() => _CardStackState();
}

class _CardStackState extends State<CardStack> with TickerProviderStateMixin {
  late List<int> _order;
  late List<double> _randomAngles;
  late final AnimationController _snapX;
  late final AnimationController _snapY;
  late final AnimationController _flingController;

  Offset _dragOffset = Offset.zero;
  Offset _flingStart = Offset.zero;
  Offset _flingTarget = Offset.zero;
  bool _isDragging = false;
  bool _isFlinging = false;
  AxisDirection _pendingDirection = AxisDirection.right;

  @override
  void initState() {
    super.initState();
    _initDeck();
    _snapX = AnimationController.unbounded(vsync: this)
      ..addListener(_onSpringTick);
    _snapY = AnimationController.unbounded(vsync: this)
      ..addListener(_onSpringTick);
    _flingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    )
      ..addListener(_onFlingTick)
      ..addStatusListener(_onFlingStatus);
  }

  @override
  void didUpdateWidget(CardStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cards.length != widget.cards.length) {
      _initDeck();
      _dragOffset = Offset.zero;
      _isFlinging = false;
    }
  }

  @override
  void dispose() {
    _snapX.dispose();
    _snapY.dispose();
    _flingController.dispose();
    super.dispose();
  }

  void _initDeck() {
    final rng = math.Random(17);
    _order = List<int>.generate(widget.cards.length, (i) => i);
    _randomAngles = List<double>.generate(
      widget.cards.length,
      (i) => (rng.nextDouble() * 10 - 5) * math.pi / 180.0,
    );
  }

  void _onSpringTick() {
    if (!mounted) return;
    setState(() {
      _dragOffset = Offset(_snapX.value, _snapY.value);
    });
  }

  void _onFlingTick() {
    if (!mounted) return;
    final t = Curves.easeOutCubic.transform(_flingController.value);
    setState(() {
      _dragOffset = Offset.lerp(_flingStart, _flingTarget, t)!;
    });
  }

  void _onFlingStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      final swipedIndex = _order.first;
      setState(() {
        _order.add(_order.removeAt(0));
        _dragOffset = Offset.zero;
        _isFlinging = false;
      });
      _flingController.reset();
      widget.onCardSwiped?.call(swipedIndex, _pendingDirection);
    }
  }

  void _handlePanStart(DragStartDetails details) {
    if (_isFlinging || _order.length < 2) return;
    _snapX.stop();
    _snapY.stop();
    setState(() => _isDragging = true);
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    if (_isFlinging || _order.length < 2) return;
    setState(() {
      _dragOffset += details.delta;
    });
  }

  void _handlePanEnd(DragEndDetails details) {
    if (_isFlinging || _order.length < 2) return;
    _isDragging = false;
    final velocity = details.velocity.pixelsPerSecond;
    final distance = _dragOffset.distance;
    final fastSwipe = velocity.distance > 650;

    if (distance >= widget.sensitivity || fastSwipe) {
      final dirVector = distance > 10 ? _dragOffset : velocity;
      _flingCard(dirVector);
    } else {
      _springSnapBack(velocity);
    }
  }

  void _flingCard(Offset vector) {
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final direction = _directionFromOffset(vector);
    _pendingDirection = direction;

    if (reducedMotion) {
      final swipedIndex = _order.first;
      setState(() {
        _order.add(_order.removeAt(0));
        _dragOffset = Offset.zero;
      });
      widget.onCardSwiped?.call(swipedIndex, direction);
      return;
    }

    final norm = vector.distance > 0.1
        ? vector / vector.distance
        : const Offset(1, 0);
    _isFlinging = true;
    _flingStart = _dragOffset;
    _flingTarget = norm * (widget.cardWidth * 1.45);
    _flingController.forward(from: 0);
  }

  void _springSnapBack(Offset velocity) {
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reducedMotion) {
      setState(() => _dragOffset = Offset.zero);
      return;
    }

    const spring = SpringDescription(mass: 1.0, stiffness: 320, damping: 20);
    _snapX.animateWith(
      SpringSimulation(spring, _dragOffset.dx, 0, velocity.dx * 0.25),
    );
    _snapY.animateWith(
      SpringSimulation(spring, _dragOffset.dy, 0, velocity.dy * 0.25),
    );
  }

  AxisDirection _directionFromOffset(Offset offset) {
    if (offset.dx.abs() >= offset.dy.abs()) {
      return offset.dx >= 0 ? AxisDirection.right : AxisDirection.left;
    }
    return offset.dy >= 0 ? AxisDirection.down : AxisDirection.up;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final radius = widget.borderRadius ?? theme.borderRadiusLg;

    if (_order.isEmpty) {
      return SizedBox(width: widget.cardWidth, height: widget.cardHeight);
    }

    final dragProgress =
        (_dragOffset.distance / (widget.sensitivity * 1.4)).clamp(0.0, 1.0);
    final visibleCount = math.min(_order.length, 4);

    return SizedBox(
      width: widget.cardWidth + 48,
      height: widget.cardHeight + 48,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          for (var depth = visibleCount - 1; depth >= 0; depth--)
            _buildDeckCard(
              depth: depth,
              cardIndex: _order[depth],
              dragProgress: dragProgress,
              theme: theme,
              radius: radius,
            ),
        ],
      ),
    );
  }

  Widget _buildDeckCard({
    required int depth,
    required int cardIndex,
    required double dragProgress,
    required BitsThemeData theme,
    required BorderRadius radius,
  }) {
    final isTop = depth == 0;
    final effectiveDepth = isTop ? 0.0 : (depth - dragProgress).clamp(0.0, 4.0);

    final scale = isTop ? 1.0 : (1.0 - effectiveDepth * 0.055).clamp(0.8, 1.0);
    final offsetY = isTop ? _dragOffset.dy : effectiveDepth * 10.0;
    final offsetX = isTop ? _dragOffset.dx : 0.0;

    final baseAngle = widget.randomRotation && !isTop
        ? _randomAngles[cardIndex] * (effectiveDepth / math.max(1, depth))
        : 0.0;
    final rotation = isTop
        ? _dragOffset.dx * widget.rotationFactor
        : baseAngle;

    final opacity = isTop && _isFlinging
        ? (1.0 - _flingController.value * 0.85).clamp(0.0, 1.0)
        : (1.0 - effectiveDepth * 0.14).clamp(0.35, 1.0);

    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.001)
      ..multiply(Matrix4.translationValues(offsetX, offsetY, 0))
      ..multiply(Matrix4.rotationZ(rotation))
      ..multiply(Matrix4.diagonal3Values(scale, scale, 1));

    final cardBody = Opacity(
      opacity: opacity,
      child: Transform(
        alignment: Alignment.center,
        transform: matrix,
        child: Container(
          width: widget.cardWidth,
          height: widget.cardHeight,
          decoration: BoxDecoration(
            color: theme.surfaceElevated,
            borderRadius: radius,
            border: Border.all(
              color: isTop
                  ? (_isDragging
                      ? theme.primary.withValues(alpha: 0.75)
                      : theme.borderStrong)
                  : theme.border,
              width: isTop ? 1.5 : 1.0,
            ),
            boxShadow: isTop
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: theme.isDark ? 0.45 : 0.14),
                      blurRadius: 26,
                      offset: const Offset(0, 14),
                    ),
                  ]
                : theme.floatingShadow,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: widget.cards[cardIndex],
          ),
        ),
      ),
    );

    if (!isTop) return IgnorePointer(child: cardBody);

    return MouseRegion(
      cursor: _isDragging
          ? SystemMouseCursors.grabbing
          : SystemMouseCursors.grab,
      child: GestureDetector(
        onPanStart: _handlePanStart,
        onPanUpdate: _handlePanUpdate,
        onPanEnd: _handlePanEnd,
        onTap: () {
          widget.onCardTap?.call(cardIndex);
          if (widget.sendToBackOnClick && _order.length > 1 && !_isFlinging) {
            _flingCard(const Offset(1, -0.15));
          }
        },
        child: cardBody,
      ),
    );
  }
}
