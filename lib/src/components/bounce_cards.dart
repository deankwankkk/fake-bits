import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Rest pose for a card inside [BounceCards].
@immutable
class BounceCardTransform {
  const BounceCardTransform({
    this.rotationDegrees = 0,
    this.offsetX = 0,
    this.offsetY = 0,
  });

  final double rotationDegrees;
  final double offsetX;
  final double offsetY;
}

class _SpringChannel {
  _SpringChannel(this.value) : target = value;

  double value;
  double velocity = 0;
  double target;

  bool step(double dt, {required double stiffness, required double damping}) {
    final force = (target - value) * stiffness;
    final damp = -velocity * damping;
    velocity += (force + damp) * dt;
    value += velocity * dt;
    final settled = (target - value).abs() < 0.002 && velocity.abs() < 0.002;
    if (settled) {
      value = target;
      velocity = 0;
    }
    return !settled;
  }
}

class _CardSpringState {
  _CardSpringState({
    required double x,
    required double y,
    required double rotation,
    required double scale,
  })  : x = _SpringChannel(x),
        y = _SpringChannel(y),
        rotation = _SpringChannel(rotation),
        scale = _SpringChannel(scale);

  final _SpringChannel x;
  final _SpringChannel y;
  final _SpringChannel rotation;
  final _SpringChannel scale;

  bool step(double dt, {required double bounciness}) {
    final b = bounciness.clamp(0.0, 1.0);
    // Higher bounciness -> crisper stiffness & lower damping ratio (playful spring overshoot).
    final baseStiffness = 210.0 + b * 150.0;
    final dampingRatio = 1.02 - b * 0.64; // 1.02 (no overshoot) down to 0.38 (bouncy)
    final baseDamping = 2.0 * math.sqrt(baseStiffness) * dampingRatio;

    final a = x.step(dt, stiffness: baseStiffness, damping: baseDamping);
    final c = y.step(
      dt,
      stiffness: baseStiffness * 1.08,
      damping: baseDamping * 1.04,
    );
    final d = rotation.step(
      dt,
      stiffness: baseStiffness * 1.05,
      damping: baseDamping * 0.96,
    );
    final e = scale.step(
      dt,
      stiffness: baseStiffness * 1.18,
      damping: baseDamping * 1.08,
    );
    return a || c || d || e;
  }
}

/// Fanned stack of overlapping cards tilted at angles, inspired by React Bits
/// Bounce Cards.
///
/// Hovering (or tapping) any card straightens, enlarges, and lifts it while
/// pushing neighboring cards aside with live-configurable spring physics.
class BounceCards extends StatefulWidget {
  const BounceCards({
    super.key,
    required this.cards,
    this.transforms,
    this.cardSize = 190.0,
    this.cardWidth,
    this.cardHeight,
    this.containerHeight,
    this.spread = 75.0,
    this.rotation = 10.0,
    this.arc = 0.0,
    this.pushDistance = 140.0,
    this.hoverLift = 18.0,
    this.hoverScale = 1.06,
    this.bounciness = 0.6,
    this.borderWidth = 5.0,
    this.borderColor,
    this.borderRadius = 22.0,
    this.showShadow = true,
    this.enableHover = true,
    this.onCardTap,
  }) : assert(
          borderRadius == null ||
              borderRadius is num ||
              borderRadius is BorderRadius,
          'borderRadius must be a double/num or BorderRadius',
        );

  /// Card widgets to fan across the stack.
  final List<Widget> cards;

  /// Optional custom rest transforms per card. If omitted, an organic fanned
  /// arc is computed automatically from [spread], [rotation], and [arc].
  final List<BounceCardTransform>? transforms;

  /// Default square size of each card when [cardWidth]/[cardHeight] are omitted.
  final double cardSize;

  /// Optional explicit width override for each card.
  final double? cardWidth;

  /// Optional explicit height override for each card.
  final double? cardHeight;

  /// Optional minimum height reserved for the fanned deck.
  final double? containerHeight;

  /// Horizontal spacing step between adjacent cards at rest.
  final double spread;

  /// Angular tilt step in degrees per card from center.
  final double rotation;

  /// Vertical parabolic arch offset applied to outer cards.
  final double arc;

  /// Horizontal distance neighbor cards are pushed away on hover.
  final double pushDistance;

  /// Vertical lift applied to the hovered card.
  final double hoverLift;

  /// Scale multiplier applied to the hovered card.
  final double hoverScale;

  /// Spring overshoot intensity (`0.0` critically damped .. `1.0` super bouncy).
  final double bounciness;

  /// Frame border width around each card.
  final double borderWidth;

  /// Frame border color around each card (defaults to crisp white/surface frame).
  final Color? borderColor;

  /// Card corner radius. Accepts either a [double] (default `22.0`) or a
  /// [BorderRadius] for backward compatibility.
  final Object? borderRadius;

  /// Whether cards cast elevated ambient shadows.
  final bool showShadow;

  /// Whether pointer hover triggers the spring fan-out.
  final bool enableHover;

  /// Called when a card is tapped.
  final ValueChanged<int>? onCardTap;

  double get effectiveCardWidth => cardWidth ?? cardSize;
  double get effectiveCardHeight => cardHeight ?? cardSize;

  @override
  State<BounceCards> createState() => _BounceCardsState();
}

class _BounceCardsState extends State<BounceCards>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late List<_CardSpringState> _springs;
  int? _activeIndex;
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _initSprings();
  }

  @override
  void didUpdateWidget(BounceCards oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cards.length != widget.cards.length) {
      _initSprings();
      return;
    }
    if (!widget.enableHover && _activeIndex != null) {
      _updateTargets(null);
      return;
    }
    if (oldWidget.transforms != widget.transforms ||
        oldWidget.spread != widget.spread ||
        oldWidget.rotation != widget.rotation ||
        oldWidget.arc != widget.arc ||
        oldWidget.pushDistance != widget.pushDistance ||
        oldWidget.hoverScale != widget.hoverScale ||
        oldWidget.hoverLift != widget.hoverLift) {
      _updateTargets(_activeIndex);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  BounceCardTransform _restTransformFor(int index) {
    if (widget.transforms != null && index < widget.transforms!.length) {
      return widget.transforms![index];
    }
    final count = widget.cards.length;
    if (count <= 1) return const BounceCardTransform();
    final mid = (count - 1) / 2.0;
    final delta = index - mid;
    final angle = delta * widget.rotation;
    final arcY = delta * delta * widget.arc;
    return BounceCardTransform(
      rotationDegrees: angle,
      offsetX: delta * widget.spread,
      offsetY: arcY,
    );
  }

  void _initSprings() {
    _springs = List.generate(widget.cards.length, (i) {
      final rest = _restTransformFor(i);
      return _CardSpringState(
        x: rest.offsetX,
        y: rest.offsetY,
        rotation: rest.rotationDegrees,
        scale: 1.0,
      );
    });
    _activeIndex = null;
  }

  void _updateTargets(int? activeIndex) {
    _activeIndex = activeIndex;
    final reducedMotion =
        mounted && (MediaQuery.maybeDisableAnimationsOf(context) ?? false);

    for (var i = 0; i < _springs.length; i++) {
      final rest = _restTransformFor(i);
      final spring = _springs[i];

      if (activeIndex == null) {
        spring.x.target = rest.offsetX;
        spring.y.target = rest.offsetY;
        spring.rotation.target = rest.rotationDegrees;
        spring.scale.target = 1.0;
      } else if (i == activeIndex) {
        spring.x.target = rest.offsetX;
        spring.y.target = rest.offsetY - widget.hoverLift;
        spring.rotation.target = 0.0;
        spring.scale.target = widget.hoverScale;
      } else {
        final dist = (i - activeIndex).abs();
        final direction = i < activeIndex ? -1.0 : 1.0;
        final falloff = 1.0 / (1.0 + (dist - 1) * 0.28);
        spring.x.target =
            rest.offsetX + direction * widget.pushDistance * falloff;
        spring.y.target = rest.offsetY + 6.0;
        spring.rotation.target = rest.rotationDegrees + direction * 2.5;
        spring.scale.target = 0.96;
      }

      if (reducedMotion) {
        spring.x.value = spring.x.target;
        spring.y.value = spring.y.target;
        spring.rotation.value = spring.rotation.target;
        spring.scale.value = spring.scale.target;
      }
    }

    if (reducedMotion) {
      setState(() {});
      return;
    }

    _lastTick = Duration.zero;
    if (!_ticker.isActive) {
      _ticker.start();
    }
    setState(() {});
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 1 / 60
        : ((elapsed - _lastTick).inMicroseconds / 1000000.0).clamp(0.001, 0.04);
    _lastTick = elapsed;

    bool anyMoving = false;
    for (final spring in _springs) {
      if (spring.step(dt, bounciness: widget.bounciness)) {
        anyMoving = true;
      }
    }

    if (!anyMoving) {
      _ticker.stop();
    }

    if (mounted) {
      setState(() {});
    }
  }

  BorderRadius _resolveBorderRadius(BitsThemeData theme) {
    final br = widget.borderRadius;
    if (br is BorderRadius) return br;
    if (br is num) return BorderRadius.circular(br.toDouble().clamp(0.0, 200.0));
    return theme.borderRadiusLg;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final radius = _resolveBorderRadius(theme);
    final cardW = widget.effectiveCardWidth;
    final cardH = widget.effectiveCardHeight;

    if (widget.cards.isEmpty) {
      return SizedBox(height: widget.containerHeight ?? cardH);
    }

    // Dynamically compute a finite bounding box large enough to enclose all
    // fanned, rotated, arched, and pushed cards at any slider configuration so
    // hit-testing works reliably inside FittedBox / Center / Playground.
    double maxAbsX = 0;
    double maxAbsY = 0;
    double maxAngleRad = 0;
    for (var i = 0; i < widget.cards.length; i++) {
      final rest = _restTransformFor(i);
      maxAbsX = math.max(maxAbsX, rest.offsetX.abs());
      maxAbsY = math.max(maxAbsY, rest.offsetY.abs());
      maxAngleRad = math.max(
        maxAngleRad,
        (rest.rotationDegrees.abs() + 4.0) * math.pi / 180.0,
      );
    }
    final cosA = math.cos(maxAngleRad).abs();
    final sinA = math.sin(maxAngleRad).abs();
    final rotW = cardW * cosA + cardH * sinA;
    final rotH = cardW * sinA + cardH * cosA;
    final scaleFactor = math.max(1.0, widget.hoverScale);

    final totalWidth = math.max(cardW, rotW) * scaleFactor +
        (maxAbsX + widget.pushDistance.abs()) * 2.0 +
        36.0;
    final computedHeight = math.max(cardH, rotH) * scaleFactor +
        (maxAbsY + widget.hoverLift.abs()) * 2.0 +
        40.0;
    final totalHeight = widget.containerHeight != null
        ? math.max(widget.containerHeight!, computedHeight)
        : computedHeight;

    // Paint non-hovered cards first, then active card on top for crisp overlap.
    final renderOrder = List<int>.generate(widget.cards.length, (i) => i);
    if (_activeIndex != null && _activeIndex! < renderOrder.length) {
      renderOrder.remove(_activeIndex);
      renderOrder.add(_activeIndex!);
    }

    return SizedBox(
      height: totalHeight,
      width: totalWidth,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          for (final index in renderOrder)
            _buildCard(context, index, theme, radius, cardW, cardH),
        ],
      ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    int index,
    BitsThemeData theme,
    BorderRadius radius,
    double cardW,
    double cardH,
  ) {
    final s = _springs[index];
    final isHovered = _activeIndex == index;
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.001)
      ..multiply(Matrix4.translationValues(s.x.value, s.y.value, 0))
      ..multiply(Matrix4.rotationZ(s.rotation.value * math.pi / 180))
      ..multiply(Matrix4.diagonal3Values(s.scale.value, s.scale.value, 1));

    final effectiveBorderColor = widget.borderColor ??
        (theme.isDark ? const Color(0xFFFFFFFF) : const Color(0xFFFFFFFF));
    final bw = widget.borderWidth.clamp(0.0, 24.0);

    final shadows = !widget.showShadow
        ? const <BoxShadow>[]
        : isHovered
            ? [
                BoxShadow(
                  color: Colors.black
                      .withValues(alpha: theme.isDark ? 0.48 : 0.22),
                  blurRadius: 30,
                  offset: const Offset(0, 16),
                ),
                BoxShadow(
                  color: theme.primary.withValues(alpha: 0.22),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black
                      .withValues(alpha: theme.isDark ? 0.36 : 0.14),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: Colors.black
                      .withValues(alpha: theme.isDark ? 0.20 : 0.06),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ];

    return KeyedSubtree(
      key: ValueKey<int>(index),
      child: Transform(
        alignment: Alignment.center,
        transform: matrix,
        child: MouseRegion(
          cursor: widget.enableHover
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onEnter: widget.enableHover ? (_) => _updateTargets(index) : null,
          onHover: widget.enableHover
              ? (_) {
                  if (_activeIndex != index) {
                    _updateTargets(index);
                  }
                }
              : null,
          onExit: widget.enableHover
              ? (_) {
                  if (_activeIndex == index) {
                    _updateTargets(null);
                  }
                }
              : null,
          child: GestureDetector(
            onTap: () {
              if (widget.enableHover) {
                if (_activeIndex == index) {
                  _updateTargets(null);
                } else {
                  _updateTargets(index);
                }
              }
              widget.onCardTap?.call(index);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: cardW,
              height: cardH,
              decoration: BoxDecoration(
                color: theme.surfaceElevated,
                borderRadius: radius,
                boxShadow: shadows,
              ),
              foregroundDecoration: bw > 0
                  ? BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(
                        color: effectiveBorderColor,
                        width: bw,
                      ),
                    )
                  : null,
              child: ClipRRect(
                borderRadius: radius,
                child: widget.cards[index],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
