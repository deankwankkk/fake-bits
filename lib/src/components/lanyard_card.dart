import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Interactive hanging badge / ID lanyard with damped spring-pendulum physics,
/// woven herringbone strap, metallic anchor rivet & swivel bulldog clip,
/// 3D velocity-coupled swivel twist, click-to-flip back face, and specular gloss.
///
/// Faithfully inspired by React Bits Lanyard (`reactbits.dev/components/lanyard`).
class LanyardCard extends StatefulWidget {
  const LanyardCard({
    super.key,
    this.frontChild,
    this.backChild,
    this.width = 220.0,
    this.height = 310.0,
    this.bandLength = 120.0,
    this.bandWidth = 26.0,
    this.bandColor,
    this.metalColor = silver,
    this.cardColor,
    this.cornerRadius = 18.0,
    this.gravity = 1.0,
    this.damping = 0.5,
    this.elasticity = 0.5,
    this.breeze = 0.5,
    this.interactive = true,
    this.flipOnClick = true,
    this.sheenIntensity = 0.38,
    this.onFlip,
  });

  /// Preset brushed silver metallic hardware finish (`#D4D4D8`).
  static const Color silver = Color(0xFFD4D4D8);

  /// Preset warm satin gold metallic hardware finish (`#EAB308`).
  static const Color gold = Color(0xFFEAB308);

  /// Preset anodized obsidian metallic hardware finish (`#27272A`).
  static const Color obsidian = Color(0xFF27272A);

  /// Content displayed on the front face of the ID card.
  /// When null, renders a crisp default studio pass card.
  final Widget? frontChild;

  /// Content displayed on the back face when flipped.
  /// When null, renders a matching reverse ID pass face.
  final Widget? backChild;

  /// Width of the hanging ID card in logical pixels.
  final double width;

  /// Height of the hanging ID card in logical pixels.
  final double height;

  /// Rest length of the woven lanyard strap from anchor rivet to clasp.
  final double bandLength;

  /// Width of the woven lanyard strap.
  final double bandWidth;

  /// Base fabric color of the woven strap. Defaults to deep carbon weave.
  final Color? bandColor;

  /// Metallic finish color for the top rivet, swivel clasp, and bulldog clip.
  /// Built-in presets: [LanyardCard.silver], [LanyardCard.gold], [LanyardCard.obsidian].
  final Color metalColor;

  /// Background surface color of the ID card. Adaptive to [BitsTheme] when null.
  final Color? cardColor;

  /// Corner radius of the ID card.
  final double cornerRadius;

  /// Gravitational pull multiplier (`0.1` .. `3.0`).
  final double gravity;

  /// Oscillation damping factor (`0.0` bouncy .. `1.0` heavily damped).
  final double damping;

  /// Strap elasticity (`0.0` taut woven strap .. `1.0` stretchy elastic bungee).
  final double elasticity;

  /// Ambient studio breeze intensity (`0.0` still .. `1.5` brisk sway).
  final double breeze;

  /// Whether the user can grab, pull, stretch, and fling the hanging card.
  final bool interactive;

  /// Whether tapping/clicking the card smoothly flips it 180° around the Y axis.
  final bool flipOnClick;

  /// Intensity (`0.0` matte .. `1.0` high-gloss) of the moving specular highlight.
  final double sheenIntensity;

  /// Called when the card flips between front (`false`) and back (`true`).
  final ValueChanged<bool>? onFlip;

  @override
  State<LanyardCard> createState() => _LanyardCardState();
}

class _LanyardCardState extends State<LanyardCard>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration? _lastTick;
  double _time = 0.0;

  // Clasp / card top-pivot displacement relative to top anchor (0, 0).
  Offset _claspPos = Offset.zero;
  Offset _claspVel = Offset.zero;

  // Mid-strap control point for natural dynamic fabric curve & whip.
  Offset _midPos = Offset.zero;
  Offset _midVel = Offset.zero;

  // Card 2D swing angle around the clasp pivot (radians, 0 = straight down).
  double _cardAngle = 0.0;
  double _cardAngVel = 0.0;

  // 3D swivel twist around Y axis (coupled to lateral velocity & drag).
  double _twistY = 0.0;
  double _twistYVel = 0.0;

  // 3D pitch around X axis (coupled to vertical bounce / stretch).
  double _pitchX = 0.0;
  double _pitchXVel = 0.0;

  // Smooth click-to-flip state (0 .. pi).
  bool _isFlipped = false;
  double _flipAngle = 0.0;
  double _flipVel = 0.0;

  // Dragging interaction state.
  bool _isDragging = false;
  bool _isHoveringCard = false;
  Offset _dragTargetClasp = Offset.zero;
  Offset _dragGrabOffset = Offset.zero;
  Offset _pointerVelocity = Offset.zero;
  double _dragTotalDist = 0.0;

  static const double _anchorTopOffset = 22.0;
  static const double _claspAssemblyHeight = 30.0;

  @override
  void initState() {
    super.initState();
    _claspPos = Offset(0.0, widget.bandLength);
    _midPos = Offset(0.0, widget.bandLength * 0.5);
    // Gentle entrance sway so the lanyard feels alive on mount.
    _claspPos = Offset(18.0, widget.bandLength - 2.0);
    _claspVel = const Offset(-42.0, 0.0);
    _cardAngle = -0.09;
    _twistY = 0.14;
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didUpdateWidget(LanyardCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bandLength != widget.bandLength && !_isDragging) {
      // Smoothly let physics adjust to the new band length.
      _ensureTicking();
    }
    if (oldWidget.breeze != widget.breeze ||
        oldWidget.gravity != widget.gravity ||
        oldWidget.damping != widget.damping ||
        oldWidget.elasticity != widget.elasticity) {
      _ensureTicking();
    }
    if (!widget.flipOnClick && _isFlipped) {
      _isFlipped = false;
      _ensureTicking();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _ensureTicking() {
    if (!_ticker.isActive) {
      _lastTick = null;
      _ticker.start();
    }
  }

  void _toggleFlip() {
    if (!widget.flipOnClick) return;
    _isFlipped = !_isFlipped;
    // Give a small tactile nudge to swivel & swing on flip.
    _cardAngVel += _isFlipped ? 0.55 : -0.55;
    widget.onFlip?.call(_isFlipped);
    _ensureTicking();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == null
        ? 1 / 60.0
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.001, 0.035);
    _lastTick = elapsed;
    _time += dt;

    // Sub-step physics for crisp numerical stability at any elasticity/gravity.
    const subSteps = 2;
    final h = dt / subSteps;

    final gScale = widget.gravity.clamp(0.05, 3.5);
    final dampParam = widget.damping.clamp(0.0, 1.0);
    final elastParam = widget.elasticity.clamp(0.0, 1.0);
    final breezeParam = widget.breeze.clamp(0.0, 2.0);
    final restLen = widget.bandLength.clamp(40.0, 420.0);

    // Lower elasticity => stiffer woven strap; higher elasticity => bouncier bungee.
    final strapK = 190.0 + (1.0 - elastParam) * 760.0;
    final linearDamp = 1.1 + dampParam * 6.2;
    final angularDamp = 1.4 + dampParam * 7.5;
    final gravityAccel = 1350.0 * gScale;

    for (int s = 0; s < subSteps; s++) {
      final prevVx = _claspVel.dx;
      final prevVy = _claspVel.dy;

      // Ambient studio breeze (layered incommensurate harmonics).
      final windX = breezeParam *
          (math.sin(_time * 1.15) * 95.0 +
              math.sin(_time * 2.37 + 1.3) * 46.0 +
              math.cos(_time * 0.63 + 0.5) * 32.0);
      final windTwist = breezeParam *
          (math.cos(_time * 0.92 + 0.4) * 0.65 +
              math.sin(_time * 1.85) * 0.35);

      if (_isDragging) {
        // Spring-coupled drag so pulling feels weighted and stretches the strap.
        final pull = _dragTargetClasp - _claspPos;
        final dragForce = pull * 340.0 - _claspVel * 26.0;
        // Soft strap tension resistance when over-stretched.
        final dist = _claspPos.distance;
        Offset tension = Offset.zero;
        final maxSoftStretch = restLen * (1.05 + elastParam * 0.65);
        if (dist > maxSoftStretch && dist > 1e-4) {
          final excess = dist - maxSoftStretch;
          tension = -(_claspPos / dist) * (excess * strapK * 0.35);
        }
        _claspVel += (dragForce + tension) * h;
        _claspPos += _claspVel * h;
      } else {
        // Free hanging spring-pendulum physics.
        Offset accel = Offset(windX, gravityAccel);

        final dist = _claspPos.distance;
        if (dist > restLen && dist > 1e-4) {
          final dir = _claspPos / dist;
          final stretch = dist - restLen;
          // Radial velocity along the strap for realistic tension damping.
          final radialVel = _claspVel.dx * dir.dx + _claspVel.dy * dir.dy;
          final strapDamp = 2.0 * math.sqrt(strapK) * (0.28 + dampParam * 0.52);
          final tensionMag = stretch * strapK + radialVel * strapDamp;
          if (tensionMag > 0.0) {
            accel -= dir * tensionMag;
          }
        }

        // Air drag / linear damping.
        accel -= _claspVel * linearDamp;

        _claspVel += accel * h;
        _claspPos += _claspVel * h;

        // Hard safety clamp so extreme throws stay visually graceful.
        final maxDist = restLen * (1.45 + elastParam * 0.75);
        final newDist = _claspPos.distance;
        if (newDist > maxDist && newDist > 1e-4) {
          final dir = _claspPos / newDist;
          _claspPos = dir * maxDist;
          final radialVel = _claspVel.dx * dir.dx + _claspVel.dy * dir.dy;
          if (radialVel > 0) {
            _claspVel -= dir * (radialVel * (1.2 + (1.0 - dampParam) * 0.25));
          }
        }
        // Prevent clasp from flying above the mounting rivet.
        if (_claspPos.dy < 16.0) {
          _claspPos = Offset(_claspPos.dx, 16.0);
          if (_claspVel.dy < 0) {
            _claspVel = Offset(_claspVel.dx, -_claspVel.dy * 0.35);
          }
        }
      }

      // Clasp horizontal & vertical acceleration couple into card swing & pitch.
      final claspAx = (_claspVel.dx - prevVx) / h;
      final claspAy = (_claspVel.dy - prevVy) / h;

      // Natural pendulum torque on the card hanging below the clasp swivel.
      final strapAngle = math.atan2(_claspPos.dx, _claspPos.dy.clamp(8.0, 9999.0));
      final gravityTorque = -math.sin(_cardAngle) * (24.0 * gScale);
      final strapAlignTorque = (strapAngle - _cardAngle) * 7.5;
      final inertialTorque = -(claspAx.clamp(-4500.0, 4500.0)) * 0.0028;
      final breezeTorque = windX * 0.008;
      final grabTorque = _isDragging
          ? (_dragGrabOffset.dx / widget.width).clamp(-0.6, 0.6) * 2.2
          : 0.0;

      final angAccel = gravityTorque +
          strapAlignTorque +
          inertialTorque +
          breezeTorque +
          grabTorque -
          _cardAngVel * angularDamp;
      _cardAngVel += angAccel * h;
      _cardAngle = (_cardAngle + _cardAngVel * h).clamp(-1.35, 1.35);

      // 3D Y-axis swivel twist proportional to horizontal velocity & breeze.
      final targetTwist = (_claspVel.dx * 0.00145).clamp(-0.68, 0.68) +
          (_isDragging ? (_pointerVelocity.dx * 0.0005).clamp(-0.4, 0.4) : 0.0);
      final twistAccel =
          (targetTwist - _twistY) * 28.0 + windTwist - _twistYVel * (3.2 + dampParam * 4.0);
      _twistYVel += twistAccel * h;
      _twistY = (_twistY + _twistYVel * h).clamp(-0.95, 0.95);

      // Subtle 3D X-axis pitch from vertical stretch / bounce.
      final targetPitch =
          (-_claspVel.dy * 0.00075 - claspAy.clamp(-3000.0, 3000.0) * 0.00004)
              .clamp(-0.35, 0.35);
      final pitchAccel = (targetPitch - _pitchX) * 42.0 - _pitchXVel * 8.0;
      _pitchXVel += pitchAccel * h;
      _pitchX = (_pitchX + _pitchXVel * h).clamp(-0.42, 0.42);

      // Mid-strap control point tracks chord midpoint with realistic inertia & sag.
      final chordMid = _claspPos * 0.5;
      final slack = (restLen - _claspPos.distance).clamp(0.0, restLen * 0.5);
      final sagOffset = Offset(
        -_claspVel.dx * 0.018,
        slack * 0.38,
      );
      final midTarget = chordMid + sagOffset;
      final midAccel = (midTarget - _midPos) * 180.0 - _midVel * 18.0;
      _midVel += midAccel * h;
      _midPos += _midVel * h;
    }

    // Spring-driven 180° flip animation.
    final targetFlip = _isFlipped ? math.pi : 0.0;
    final flipDiff = targetFlip - _flipAngle;
    _flipVel += (flipDiff * 150.0 - _flipVel * 17.5) * dt;
    _flipAngle += _flipVel * dt;
    final flipSettled = flipDiff.abs() < 0.002 && _flipVel.abs() < 0.002;
    if (flipSettled) {
      _flipAngle = targetFlip;
      _flipVel = 0.0;
    }

    // Sleep ticker when completely still (breeze == 0).
    if (breezeParam <= 0.001 &&
        !_isDragging &&
        flipSettled &&
        (_claspPos - Offset(0.0, restLen)).distance < 0.25 &&
        _claspVel.distance < 0.4 &&
        _cardAngle.abs() < 0.002 &&
        _cardAngVel.abs() < 0.003 &&
        _twistY.abs() < 0.002 &&
        _twistYVel.abs() < 0.003) {
      _claspPos = Offset(0.0, restLen);
      _claspVel = Offset.zero;
      _midPos = Offset(0.0, restLen * 0.5);
      _midVel = Offset.zero;
      _cardAngle = 0.0;
      _cardAngVel = 0.0;
      _twistY = 0.0;
      _twistYVel = 0.0;
      _pitchX = 0.0;
      _pitchXVel = 0.0;
      _ticker.stop();
    }

    if (mounted) setState(() {});
  }

  void _onPanStart(DragStartDetails details, Offset anchor) {
    if (!widget.interactive) return;
    _isDragging = true;
    _dragTotalDist = 0.0;
    _pointerVelocity = Offset.zero;
    final localInCanvas = details.localPosition;
    // Offset from clasp to grab point in canvas coordinates.
    final currentClaspCanvas = anchor + _claspPos;
    _dragGrabOffset = localInCanvas - currentClaspCanvas;
    _dragTargetClasp = _claspPos;
    _ensureTicking();
    setState(() {});
  }

  void _onPanUpdate(DragUpdateDetails details, Offset anchor) {
    if (!widget.interactive || !_isDragging) return;
    _dragTotalDist += details.delta.distance;
    final targetCanvas = details.localPosition - _dragGrabOffset;
    var rel = targetCanvas - anchor;
    // Keep clasp gracefully below the anchor mounting plate.
    final maxPull = widget.bandLength * (1.55 + widget.elasticity.clamp(0.0, 1.0) * 0.65);
    if (rel.distance > maxPull && rel.distance > 1e-4) {
      rel = (rel / rel.distance) * maxPull;
    }
    if (rel.dy < 20.0) {
      rel = Offset(rel.dx, 20.0);
    }
    _dragTargetClasp = rel;
    _pointerVelocity = Offset.lerp(
      _pointerVelocity,
      details.delta * 60.0,
      0.35,
    )!;
    // Direct tactile twist impulse while dragging horizontally.
    _twistYVel += (details.delta.dx * 0.055).clamp(-1.8, 1.8);
    _ensureTicking();
  }

  void _onPanEnd(DragEndDetails details) {
    if (!_isDragging) return;
    _isDragging = false;
    _dragTotalDist = 0.0;
    final v = details.velocity.pixelsPerSecond;
    // Blend gesture velocity with smoothed pointer velocity for juicy release throws.
    final throwVx = (v.dx * 0.72 + _pointerVelocity.dx * 0.28).clamp(-1500.0, 1500.0);
    final throwVy = (v.dy * 0.72 + _pointerVelocity.dy * 0.28).clamp(-1200.0, 1200.0);
    _claspVel = Offset(throwVx, throwVy);
    _cardAngVel += (-throwVx * 0.0022).clamp(-4.5, 4.5);
    _twistYVel += (throwVx * 0.0055).clamp(-6.5, 6.5);
    _ensureTicking();
    setState(() {});
  }

  void _onPanCancel() {
    if (!_isDragging) return;
    _isDragging = false;
    _dragTotalDist = 0.0;
    _ensureTicking();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final effectiveBandColor = widget.bandColor ??
        (theme.isDark ? const Color(0xFF1A1B20) : const Color(0xFF202229));
    final effectiveCardColor = widget.cardColor ??
        (theme.isDark ? const Color(0xFF13151B) : const Color(0xFFFFFFFF));

    final naturalWidth = math.max(widget.width + 140.0, 320.0);
    final naturalHeight =
        _anchorTopOffset + widget.bandLength + _claspAssemblyHeight + widget.height + 56.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final canvasW = constraints.hasBoundedWidth && constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : naturalWidth;
        final canvasH = constraints.hasBoundedHeight && constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : naturalHeight;

        final anchor = Offset(canvasW * 0.5, _anchorTopOffset);
        final claspPos = reduceMotion
            ? Offset(0.0, widget.bandLength)
            : _claspPos;
        final midPos = reduceMotion
            ? Offset(0.0, widget.bandLength * 0.5)
            : _midPos;
        final cardAngle = reduceMotion ? 0.0 : _cardAngle;
        final twistY = reduceMotion ? 0.0 : _twistY;
        final pitchX = reduceMotion ? 0.0 : _pitchX;
        final flipAngle = reduceMotion ? (_isFlipped ? math.pi : 0.0) : _flipAngle;

        final totalRotY = twistY + flipAngle;
        final normFlip = flipAngle.abs() % (2.0 * math.pi);
        final showingBack = normFlip > math.pi * 0.5 && normFlip < math.pi * 1.5;

        // Pivot of the card top edge sits right inside the bulldog clip jaws.
        final claspCanvas = anchor + claspPos;
        final clipJawOffset = Offset(
          -math.sin(cardAngle) * _claspAssemblyHeight,
          math.cos(cardAngle) * _claspAssemblyHeight,
        );
        final cardTopCenter = claspCanvas + clipJawOffset;

        // Dynamic drop shadow responding to 3D swing & twist.
        final shadowDx = -math.sin(cardAngle) * 18.0 - totalRotY.clamp(-0.8, 0.8) * 16.0;
        final shadowDy = 16.0 + (_isDragging ? 10.0 : 0.0) + pitchX.abs() * 14.0;

        // Specular gloss alignment sweeping dynamically across the card face.
        final sheenAmount = widget.sheenIntensity.clamp(0.0, 1.0);
        final sheenSlide = (math.sin(totalRotY * 1.4) * 1.15 +
                cardAngle * 0.85 +
                pitchX * 0.6)
            .clamp(-1.4, 1.4);

        final cardMatrix = Matrix4.identity()
          ..setEntry(3, 2, 0.00145)
          ..rotateZ(cardAngle)
          ..rotateX(pitchX)
          ..rotateY(totalRotY);

        final activeFace = showingBack
            ? Transform(
                alignment: Alignment.center,
                transform: Matrix4.rotationY(math.pi),
                child: widget.backChild ??
                    _DefaultLanyardBack(
                      theme: theme,
                      cardColor: effectiveCardColor,
                      metalColor: widget.metalColor,
                      cornerRadius: widget.cornerRadius,
                    ),
              )
            : (widget.frontChild ??
                _DefaultLanyardFront(
                  theme: theme,
                  cardColor: effectiveCardColor,
                  metalColor: widget.metalColor,
                  cornerRadius: widget.cornerRadius,
                ));

        final cursor = !widget.interactive
            ? (widget.flipOnClick
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic)
            : (_isDragging
                ? SystemMouseCursors.grabbing
                : (_isHoveringCard
                    ? SystemMouseCursors.grab
                    : SystemMouseCursors.basic));

        return SizedBox(
          width: canvasW,
          height: canvasH,
          child: MouseRegion(
            cursor: cursor,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onPanStart: widget.interactive
                  ? (d) => _onPanStart(d, anchor)
                  : null,
              onPanUpdate: widget.interactive
                  ? (d) => _onPanUpdate(d, anchor)
                  : null,
              onPanEnd: widget.interactive ? _onPanEnd : null,
              onPanCancel: widget.interactive ? _onPanCancel : null,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Layer 1: Woven herringbone strap + top anchor rivet.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _LanyardStrapPainter(
                          anchor: anchor,
                          midPoint: anchor + midPos,
                          claspPoint: claspCanvas,
                          cardAngle: cardAngle,
                          bandWidth: widget.bandWidth,
                          bandColor: effectiveBandColor,
                          metalColor: widget.metalColor,
                          isDark: theme.isDark,
                        ),
                      ),
                    ),
                  ),

                  // Layer 2: 3D Hanging ID Card with die-cut slot & specular sheen.
                  Positioned(
                    left: cardTopCenter.dx - widget.width * 0.5,
                    top: cardTopCenter.dy,
                    width: widget.width,
                    height: widget.height,
                    child: MouseRegion(
                      onEnter: (_) => setState(() => _isHoveringCard = true),
                      onExit: (_) => setState(() => _isHoveringCard = false),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (!_isDragging && _dragTotalDist < 8.0) {
                            _toggleFlip();
                          }
                        },
                        child: Transform(
                          alignment: const Alignment(0.0, -1.0),
                          transform: cardMatrix,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(widget.cornerRadius),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: theme.isDark ? 0.52 : 0.22,
                                  ),
                                  blurRadius: _isDragging ? 34.0 : 24.0,
                                  spreadRadius: -4.0,
                                  offset: Offset(shadowDx, shadowDy),
                                ),
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: theme.isDark ? 0.28 : 0.08,
                                  ),
                                  blurRadius: 6.0,
                                  offset: const Offset(0.0, 2.0),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(widget.cornerRadius),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  // Base card background & content.
                                  ColoredBox(
                                    color: effectiveCardColor,
                                    child: activeFace,
                                  ),

                                  // Crisp die-cut lanyard slot at top center.
                                  Positioned(
                                    top: 11.0,
                                    left: 0.0,
                                    right: 0.0,
                                    child: Center(
                                      child: Container(
                                        width: 44.0,
                                        height: 9.0,
                                        decoration: BoxDecoration(
                                          color: theme.background.withValues(
                                            alpha: 0.92,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(5.0),
                                          border: Border.all(
                                            color: Colors.black.withValues(
                                              alpha: 0.35,
                                            ),
                                            width: 1.0,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.white.withValues(
                                                alpha: theme.isDark ? 0.14 : 0.7,
                                              ),
                                              blurRadius: 1.0,
                                              offset: const Offset(0.0, 1.0),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),

                                  // Moving diagonal specular gloss sheen.
                                  if (sheenAmount > 0.005)
                                    IgnorePointer(
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment(
                                              -1.35 + sheenSlide,
                                              -1.15,
                                            ),
                                            end: Alignment(
                                              0.95 + sheenSlide,
                                              1.15,
                                            ),
                                            colors: [
                                              Colors.white.withValues(alpha: 0.0),
                                              Colors.white.withValues(
                                                alpha: sheenAmount * 0.22,
                                              ),
                                              Colors.white.withValues(
                                                alpha: sheenAmount * 0.72,
                                              ),
                                              Colors.white.withValues(
                                                alpha: sheenAmount * 0.14,
                                              ),
                                              Colors.white.withValues(alpha: 0.0),
                                            ],
                                            stops: const [
                                              0.0,
                                              0.36,
                                              0.48,
                                              0.60,
                                              1.0,
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),

                                  // Subtle bevel rim highlight around card perimeter.
                                  IgnorePointer(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          widget.cornerRadius,
                                        ),
                                        border: Border.all(
                                          color: (theme.isDark
                                                  ? Colors.white
                                                  : Colors.black)
                                              .withValues(
                                            alpha: theme.isDark ? 0.14 : 0.09,
                                          ),
                                          width: 1.0,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Layer 3: Foreground swivel clasp & bulldog clip clamping the card slot.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _LanyardClaspPainter(
                          claspPoint: claspCanvas,
                          cardAngle: cardAngle,
                          bandWidth: widget.bandWidth,
                          metalColor: widget.metalColor,
                          isDark: theme.isDark,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Paints the top metallic anchor rivet and the curved woven herringbone strap.
class _LanyardStrapPainter extends CustomPainter {
  const _LanyardStrapPainter({
    required this.anchor,
    required this.midPoint,
    required this.claspPoint,
    required this.cardAngle,
    required this.bandWidth,
    required this.bandColor,
    required this.metalColor,
    required this.isDark,
  });

  final Offset anchor;
  final Offset midPoint;
  final Offset claspPoint;
  final double cardAngle;
  final double bandWidth;
  final Color bandColor;
  final Color metalColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final halfW = bandWidth.clamp(12.0, 56.0) * 0.5;

    // Sample quadratic Bezier spine from anchor -> midPoint -> claspPoint.
    const segments = 24;
    final leftPts = <Offset>[];
    final rightPts = <Offset>[];
    final spinePts = <Offset>[];
    final normals = <Offset>[];

    for (int i = 0; i <= segments; i++) {
      final t = i / segments;
      final inv = 1.0 - t;
      final p = Offset(
        inv * inv * anchor.dx +
            2.0 * inv * t * midPoint.dx +
            t * t * claspPoint.dx,
        inv * inv * anchor.dy +
            2.0 * inv * t * midPoint.dy +
            t * t * claspPoint.dy,
      );
      // Derivative tangent.
      final tx = 2.0 * inv * (midPoint.dx - anchor.dx) +
          2.0 * t * (claspPoint.dx - midPoint.dx);
      final ty = 2.0 * inv * (midPoint.dy - anchor.dy) +
          2.0 * t * (claspPoint.dy - midPoint.dy);
      final tLen = math.sqrt(tx * tx + ty * ty);
      final nx = tLen > 1e-4 ? -ty / tLen : -1.0;
      final ny = tLen > 1e-4 ? tx / tLen : 0.0;

      // Subtle taper near the bottom metal crimp.
      final taper = 1.0 - 0.14 * math.pow(t, 4).toDouble();
      final w = halfW * taper;
      final n = Offset(nx, ny);
      spinePts.add(p);
      normals.add(n);
      leftPts.add(p + n * w);
      rightPts.add(p - n * w);
    }

    final strapPath = Path()..moveTo(leftPts.first.dx, leftPts.first.dy);
    for (int i = 1; i <= segments; i++) {
      strapPath.lineTo(leftPts[i].dx, leftPts[i].dy);
    }
    for (int i = segments; i >= 0; i--) {
      strapPath.lineTo(rightPts[i].dx, rightPts[i].dy);
    }
    strapPath.close();

    // Soft cast shadow behind woven strap.
    canvas.save();
    canvas.translate(3.0, 5.0);
    canvas.drawPath(
      strapPath,
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.35 : 0.14)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0),
    );
    canvas.restore();

    // Base woven fabric fill.
    canvas.save();
    canvas.clipPath(strapPath);

    final bounds = strapPath.getBounds();
    final darkerBand = Color.lerp(bandColor, Colors.black, 0.28)!;
    final lighterBand = Color.lerp(bandColor, Colors.white, 0.10)!;

    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [darkerBand, lighterBand, bandColor, darkerBand],
          stops: const [0.0, 0.28, 0.72, 1.0],
        ).createShader(bounds),
    );

    // Subtle diagonal herringbone weave pattern following the curved spine.
    final weaveLight = Paint()
      ..color = Colors.white.withValues(alpha: 0.085)
      ..strokeWidth = 1.15
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final weaveDark = Paint()
      ..color = Colors.black.withValues(alpha: 0.22)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < segments; i++) {
      final p0 = spinePts[i];
      final p1 = spinePts[i + 1];
      final n0 = normals[i];
      final w = halfW * 0.92;
      // Left chevron diagonal (\) and right chevron diagonal (/) forming herringbone V.
      final leftEdge0 = p0 + n0 * w;
      final rightEdge0 = p0 - n0 * w;
      final center1 = p1;
      canvas.drawLine(leftEdge0, center1, i.isEven ? weaveLight : weaveDark);
      canvas.drawLine(rightEdge0, center1, i.isEven ? weaveDark : weaveLight);
    }

    // Crisp woven edge piping / stitching lines along left & right hems.
    final edgePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final leftHem = Path();
    final rightHem = Path();
    for (int i = 0; i <= segments; i++) {
      final insetL = spinePts[i] + normals[i] * (halfW * 0.76);
      final insetR = spinePts[i] - normals[i] * (halfW * 0.76);
      if (i == 0) {
        leftHem.moveTo(insetL.dx, insetL.dy);
        rightHem.moveTo(insetR.dx, insetR.dy);
      } else {
        leftHem.lineTo(insetL.dx, insetL.dy);
        rightHem.lineTo(insetR.dx, insetR.dy);
      }
    }
    canvas.drawPath(leftHem, edgePaint);
    canvas.drawPath(rightHem, edgePaint);
    canvas.restore();

    // Subtle crisp outline on strap edges.
    canvas.drawPath(
      strapPath,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    // Top metallic anchor rivet & grommet assembly.
    _paintAnchorRivet(canvas, anchor);
  }

  void _paintAnchorRivet(Canvas canvas, Offset center) {
    final highlight = Color.lerp(metalColor, Colors.white, 0.58)!;
    final shadow = Color.lerp(metalColor, Colors.black, 0.52)!;
    final deep = Color.lerp(metalColor, Colors.black, 0.75)!;

    // Soft mounting shadow.
    canvas.drawCircle(
      center + const Offset(0, 2.5),
      13.5,
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.5 : 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
    );

    // Outer metallic flange.
    final outerRect = Rect.fromCircle(center: center, radius: 13.0);
    canvas.drawCircle(
      center,
      13.0,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [highlight, metalColor, shadow],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(outerRect),
    );

    // Recessed grommet bevel.
    canvas.drawCircle(
      center,
      8.2,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [deep, metalColor],
        ).createShader(Rect.fromCircle(center: center, radius: 8.2)),
    );

    // Inner domed rivet stud.
    canvas.drawCircle(
      center,
      5.6,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          radius: 0.85,
          colors: [highlight, metalColor, shadow],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: 5.6)),
    );

    // Crisp rim highlight.
    canvas.drawCircle(
      center,
      13.0,
      Paint()
        ..color = highlight.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85,
    );
  }

  @override
  bool shouldRepaint(covariant _LanyardStrapPainter old) {
    return old.anchor != anchor ||
        old.midPoint != midPoint ||
        old.claspPoint != claspPoint ||
        old.cardAngle != cardAngle ||
        old.bandWidth != bandWidth ||
        old.bandColor != bandColor ||
        old.metalColor != metalColor ||
        old.isDark != isDark;
  }
}

/// Paints the metallic strap crimp, swivel barrel, and bulldog clip jaws
/// in front of the card's top die-cut slot.
class _LanyardClaspPainter extends CustomPainter {
  const _LanyardClaspPainter({
    required this.claspPoint,
    required this.cardAngle,
    required this.bandWidth,
    required this.metalColor,
    required this.isDark,
  });

  final Offset claspPoint;
  final double cardAngle;
  final double bandWidth;
  final Color metalColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final highlight = Color.lerp(metalColor, Colors.white, 0.62)!;
    final midLight = Color.lerp(metalColor, Colors.white, 0.24)!;
    final dark = Color.lerp(metalColor, Colors.black, 0.48)!;
    final deep = Color.lerp(metalColor, Colors.black, 0.72)!;

    canvas.save();
    canvas.translate(claspPoint.dx, claspPoint.dy);
    canvas.rotate(cardAngle);

    // 1. Strap metallic crimp collar (where the woven band terminates).
    final crimpW = (bandWidth * 0.94).clamp(16.0, 42.0);
    final crimpRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, -1), width: crimpW, height: 10.5),
      const Radius.circular(3.0),
    );
    canvas.drawRRect(
      crimpRect.shift(const Offset(0, 2.0)),
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.45 : 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
    );
    canvas.drawRRect(
      crimpRect,
      Paint()
        ..shader = LinearGradient(
          colors: [dark, highlight, metalColor, midLight, dark],
          stops: const [0.0, 0.24, 0.52, 0.78, 1.0],
        ).createShader(crimpRect.outerRect),
    );
    // Horizontal knurled groove on the crimp.
    canvas.drawLine(
      Offset(-crimpW * 0.42, -1),
      Offset(crimpW * 0.42, -1),
      Paint()
        ..color = deep.withValues(alpha: 0.45)
        ..strokeWidth = 0.9,
    );

    // 2. Trapezoidal D-ring wire loop connecting crimp to swivel.
    final loopPath = Path()
      ..moveTo(-crimpW * 0.34, 4.0)
      ..lineTo(-5.5, 13.0)
      ..quadraticBezierTo(0, 15.5, 5.5, 13.0)
      ..lineTo(crimpW * 0.34, 4.0);
    canvas.drawPath(
      loopPath,
      Paint()
        ..color = deep.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      loopPath,
      Paint()
        ..shader = LinearGradient(
          colors: [dark, highlight, metalColor, dark],
        ).createShader(const Rect.fromLTWH(-14, 3, 28, 14))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // 3. Cylindrical swivel barrel.
    final barrelRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, 18.0), width: 10.5, height: 11.5),
      const Radius.circular(3.5),
    );
    canvas.drawRRect(
      barrelRect,
      Paint()
        ..shader = LinearGradient(
          colors: [dark, highlight, metalColor, deep],
          stops: const [0.0, 0.32, 0.65, 1.0],
        ).createShader(barrelRect.outerRect),
    );

    // Swivel collar ring.
    final ringRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, 23.0), width: 13.5, height: 4.0),
      const Radius.circular(2.0),
    );
    canvas.drawRRect(
      ringRect,
      Paint()
        ..shader = LinearGradient(
          colors: [deep, highlight, dark],
        ).createShader(ringRect.outerRect),
    );

    // 4. Bulldog / badge clip jaws clamping onto the card's die-cut slot.
    final clipBody = RRect.fromRectAndCorners(
      const Rect.fromLTRB(-13.0, 24.5, 13.0, 44.5),
      topLeft: const Radius.circular(4.0),
      topRight: const Radius.circular(4.0),
      bottomLeft: const Radius.circular(3.0),
      bottomRight: const Radius.circular(3.0),
    );

    // Clip cast shadow onto card top.
    canvas.drawRRect(
      clipBody.shift(const Offset(0.0, 3.0)),
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.52 : 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
    );

    // Main bulldog clip metallic plate.
    canvas.drawRRect(
      clipBody,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [dark, midLight, highlight, metalColor, dark],
          stops: const [0.0, 0.2, 0.42, 0.72, 1.0],
        ).createShader(clipBody.outerRect),
    );

    // Center embossed spine rib on the clip.
    final ribRect = RRect.fromRectAndRadius(
      const Rect.fromLTRB(-3.4, 27.0, 3.4, 41.5),
      const Radius.circular(1.8),
    );
    canvas.drawRRect(
      ribRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [highlight, metalColor, dark],
        ).createShader(ribRect.outerRect),
    );

    // Side hinge pins.
    final pinPaint = Paint()..color = deep;
    canvas.drawCircle(const Offset(-10.0, 32.5), 1.6, pinPaint);
    canvas.drawCircle(const Offset(10.0, 32.5), 1.6, pinPaint);
    canvas.drawCircle(
      const Offset(-10.4, 32.1),
      0.6,
      Paint()..color = highlight,
    );
    canvas.drawCircle(
      const Offset(9.6, 32.1),
      0.6,
      Paint()..color = highlight,
    );

    // Lower jaw grip lip.
    canvas.drawLine(
      const Offset(-11.5, 42.5),
      const Offset(11.5, 42.5),
      Paint()
        ..color = deep.withValues(alpha: 0.55)
        ..strokeWidth = 1.2,
    );

    // Crisp metallic perimeter stroke.
    canvas.drawRRect(
      clipBody,
      Paint()
        ..color = highlight.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LanyardClaspPainter old) {
    return old.claspPoint != claspPoint ||
        old.cardAngle != cardAngle ||
        old.bandWidth != bandWidth ||
        old.metalColor != metalColor ||
        old.isDark != isDark;
  }
}

class _DefaultLanyardFront extends StatelessWidget {
  const _DefaultLanyardFront({
    required this.theme,
    required this.cardColor,
    required this.metalColor,
    required this.cornerRadius,
  });

  final BitsThemeData theme;
  final Color cardColor;
  final Color metalColor;
  final double cornerRadius;

  @override
  Widget build(BuildContext context) {
    final isDarkCard = cardColor.computeLuminance() < 0.35;
    final fg = isDarkCard ? const Color(0xFFF4F5F7) : const Color(0xFF141519);
    final muted = isDarkCard ? const Color(0xFF8A8F9E) : const Color(0xFF6B7280);
    final subtleLine =
        (isDarkCard ? Colors.white : Colors.black).withValues(alpha: 0.08);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(cardColor, isDarkCard ? Colors.white : theme.primary, 0.04)!,
            cardColor,
            Color.lerp(cardColor, Colors.black, isDarkCard ? 0.25 : 0.03)!,
          ],
        ),
      ),
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 220,
          height: 310,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          // Top header badge & status dot.
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: theme.primary.withValues(alpha: 0.35),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: theme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'ALL ACCESS',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.3,
                        color: theme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                '#042',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: muted,
                ),
              ),
            ],
          ),
          const Spacer(),
          // Geometric studio emblem.
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  theme.primary,
                  Color.lerp(theme.primary, theme.accent, 0.65)!,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: theme.primary.withValues(alpha: 0.32),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'FAKE BITS',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 2.0,
              color: muted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Creative\nEngineer',
            style: TextStyle(
              fontSize: 22,
              height: 1.12,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: fg,
            ),
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: subtleLine),
          const SizedBox(height: 12),
          // Footer micro-details & tap-to-flip hint.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'STUDIO PASS',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '2026 EDITION',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: fg,
                    ),
                  ),
                ],
              ),
              Icon(
                Icons.qr_code_2_rounded,
                size: 26,
                color: muted.withValues(alpha: 0.8),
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

class _DefaultLanyardBack extends StatelessWidget {
  const _DefaultLanyardBack({
    required this.theme,
    required this.cardColor,
    required this.metalColor,
    required this.cornerRadius,
  });

  final BitsThemeData theme;
  final Color cardColor;
  final Color metalColor;
  final double cornerRadius;

  @override
  Widget build(BuildContext context) {
    final isDarkCard = cardColor.computeLuminance() < 0.35;
    final fg = isDarkCard ? const Color(0xFFF4F5F7) : const Color(0xFF141519);
    final muted = isDarkCard ? const Color(0xFF8A8F9E) : const Color(0xFF6B7280);

    return Container(
      color: cardColor,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 220,
          height: 310,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
          const SizedBox(height: 36),
          // Magnetic security stripe.
          Container(
            height: 34,
            color: isDarkCard ? const Color(0xFF07080A) : const Color(0xFF1C1E24),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'VERIFIED CREDENTIAL',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.6,
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Drag & fling to test spring-pendulum physics. Tap card to return to front.',
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.45,
                      color: fg.withValues(alpha: 0.82),
                    ),
                  ),
                  const Spacer(),
                  // Stylized barcode strip.
                  SizedBox(
                    height: 34,
                    child: CustomPaint(
                      painter: _MiniBarcodePainter(
                        color: fg.withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: Text(
                      'FB-042-8891-MOTION',
                      style: TextStyle(
                        fontSize: 9,
                        letterSpacing: 2.0,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
        ),
      ),
    );
  }
}

class _MiniBarcodePainter extends CustomPainter {
  const _MiniBarcodePainter({required this.color});
  final Color color;

  static const _weights = [
    2, 1, 3, 1, 1, 2, 1, 3, 2, 1, 1, 2, 3, 1, 2, 1, 1, 3, 1, 2, 1, 2, 1, 3, 2,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final total = _weights.fold<int>(0, (a, b) => a + b) + _weights.length;
    final unit = size.width / total;
    final paint = Paint()..color = color;
    double x = 0.0;
    for (int i = 0; i < _weights.length; i++) {
      final w = _weights[i] * unit;
      if (i.isEven) {
        canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), paint);
      }
      x += w + unit * 0.85;
    }
  }

  @override
  bool shouldRepaint(covariant _MiniBarcodePainter old) => old.color != color;
}
