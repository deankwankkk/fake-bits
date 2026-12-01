import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Axis constraint for 3D tilting in [TiltedCard].
enum TiltAxis { both, x, y }

/// A 3D perspective tilting card with layered Z-depth parallax overlay,
/// specular pointer glare, directional 3D shadow, click-to-flip back face,
/// ambient floating tilt, and an optional floating cursor-tracking caption pill.
///
/// Inspired by React Bits Tilted Card.
class TiltedCard extends StatefulWidget {
  const TiltedCard({
    super.key,
    required this.child,
    this.overlayContent,
    this.captionText,
    this.width,
    this.height,
    this.borderRadius = 16.0,
    this.rotateAmplitude = 14.0,
    this.scaleOnHover = 1.05,
    this.parallaxDepth = 18.0,
    this.showTooltip = true,
    this.axis = TiltAxis.both,
    this.glareOpacity = 0.45,
    this.glareColor = Colors.white,
    this.shadowIntensity = 0.45,
    this.parallaxStrength = 1.0,
    this.perspective = 0.00125,
    this.smoothness = 0.6,
    this.flipOnClick = false,
    this.backChild,
    this.reverse = false,
    this.floating = false,
  }) : assert(
          borderRadius == null ||
              borderRadius is num ||
              borderRadius is BorderRadius,
          'borderRadius must be a double/num or BorderRadius',
        );

  final Widget child;

  /// Optional foreground widget that floats above the card surface with extra parallax.
  final Widget? overlayContent;

  /// Floating tooltip text that tracks the cursor while hovered.
  final String? captionText;

  final double? width;
  final double? height;

  /// Corner radius of the card. Accepts a [double] (default `16.0`) or a
  /// [BorderRadius] for backward compatibility.
  final Object? borderRadius;

  /// Maximum tilt angle in degrees along each enabled axis.
  final double rotateAmplitude;

  /// Scale multiplier applied on pointer hover.
  final double scaleOnHover;

  /// Base parallax translation amplitude in logical pixels for [overlayContent].
  final double parallaxDepth;

  /// Whether to render [captionText] as a floating cursor-tracking pill.
  final bool showTooltip;

  /// Restricts 3D tilt to both axes, X-only (vertical tilt), or Y-only (horizontal tilt).
  final TiltAxis axis;

  /// Peak opacity (`0.0` to `1.0`) of the specular pointer glare sheen.
  final double glareOpacity;

  /// Tint color of the specular glare highlight.
  final Color glareColor;

  /// Intensity (`0.0` to `1.0`) of the dynamic tilt-responsive drop shadow.
  final double shadowIntensity;

  /// Multiplier applied to [overlayContent] XY/Z parallax elevation.
  final double parallaxStrength;

  /// Perspective projection factor written to `Matrix4.setEntry(3, 2, perspective)`.
  final double perspective;

  /// Spring smoothness (`0.0` instant/snappy .. `1.0` silky damped inertia).
  final double smoothness;

  /// When true, clicking/tapping the card smoothly flips it 180° around Y.
  final bool flipOnClick;

  /// Optional reverse side shown when flipped via [flipOnClick].
  final Widget? backChild;

  /// Reverses the tilt polarity relative to the cursor position.
  final bool reverse;

  /// When true, applies a gentle ambient breathing 3D tilt when idle.
  final bool floating;

  @override
  State<TiltedCard> createState() => _TiltedCardState();
}

class _TiltedCardState extends State<TiltedCard>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Offset _targetNorm = const Offset(0.5, 0.5);
  Offset _norm = const Offset(0.5, 0.5);
  Offset _vel = Offset.zero;
  Offset _localCursor = Offset.zero;
  Offset _smoothCursor = Offset.zero;
  bool _hovered = false;
  double _hover = 0.0;
  bool _isFlipped = false;
  double _flipAngle = 0.0;
  double _flipVel = 0.0;
  double _floatTime = 0.0;
  Duration? _lastTick;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    if (widget.floating) {
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(TiltedCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.floating && !_ticker.isActive) {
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
    _ensureTicking();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == null
        ? 1 / 60.0
        : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;

    final smooth = widget.smoothness.clamp(0.0, 1.0);
    // Smoothness 0 -> snappy (420), 0.6 -> balanced (165), 1.0 -> dreamy (70)
    final stiffness = 420.0 * math.pow(0.17, smooth).toDouble();
    final damping = 2.0 * math.sqrt(stiffness) * (0.78 + smooth * 0.14);

    final diff = _targetNorm - _norm;
    _vel += (diff * stiffness - _vel * damping) * dt;
    _norm += _vel * dt;

    final cursorRate = 12.0 + (1.0 - smooth) * 18.0;
    final cursorAlpha = 1.0 - math.exp(-dt * cursorRate);
    _smoothCursor = Offset.lerp(_smoothCursor, _localCursor, cursorAlpha)!;

    final hoverAlpha = 1.0 - math.exp(-dt * 10.0);
    _hover += ((_hovered ? 1.0 : 0.0) - _hover) * hoverAlpha;

    // Spring-driven 180-degree Y flip
    final targetFlip = _isFlipped ? math.pi : 0.0;
    final flipDiff = targetFlip - _flipAngle;
    _flipVel += (flipDiff * 145.0 - _flipVel * 17.5) * dt;
    _flipAngle += _flipVel * dt;

    if (widget.floating) {
      _floatTime += dt;
    }

    final flipSettled = flipDiff.abs() < 0.002 && _flipVel.abs() < 0.002;
    if (flipSettled) {
      _flipAngle = targetFlip;
      _flipVel = 0.0;
    }

    if (!widget.floating &&
        !_hovered &&
        diff.distance < 0.0008 &&
        _vel.distance < 0.001 &&
        _hover < 0.002 &&
        flipSettled) {
      _norm = const Offset(0.5, 0.5);
      _vel = Offset.zero;
      _hover = 0.0;
      _ticker.stop();
    }
    if (mounted) setState(() {});
  }

  void _handlePointer(Offset pos, Size size) {
    _localCursor = pos;
    if (_hover < 0.05) {
      _smoothCursor = pos;
    }
    if (size.width > 0 && size.height > 0) {
      _targetNorm = Offset(
        (pos.dx / size.width).clamp(0.0, 1.0),
        (pos.dy / size.height).clamp(0.0, 1.0),
      );
    }
    _ensureTicking();
  }

  BorderRadius _resolveBorderRadius() {
    final br = widget.borderRadius;
    if (br is BorderRadius) return br;
    if (br is num) return BorderRadius.circular(br.toDouble().clamp(0.0, 200.0));
    return BorderRadius.circular(16.0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final resolvedRadius = _resolveBorderRadius();
    final polarity = widget.reverse ? -1.0 : 1.0;

    final maxRad = widget.rotateAmplitude * math.pi / 180.0;

    // Gentle ambient floating tilt when enabled and idle
    final floatWeight =
        (!reduceMotion && widget.floating) ? (1.0 - _hover * 0.75) : 0.0;
    final floatRotX = math.sin(_floatTime * 1.35) * maxRad * 0.34 * floatWeight;
    final floatRotY = math.cos(_floatTime * 1.05) * maxRad * 0.38 * floatWeight;
    final floatTranslateY = math.sin(_floatTime * 1.7) * 5.0 * floatWeight;

    double rotY = reduceMotion
        ? 0.0
        : (_norm.dx - 0.5) * 2.0 * maxRad * _hover * polarity + floatRotY;
    double rotX = reduceMotion
        ? 0.0
        : (0.5 - _norm.dy) * 2.0 * maxRad * _hover * polarity + floatRotX;

    if (widget.axis == TiltAxis.x) {
      rotY = 0.0;
    } else if (widget.axis == TiltAxis.y) {
      rotX = 0.0;
    }

    final effectiveFlip = reduceMotion ? (_isFlipped ? math.pi : 0.0) : _flipAngle;
    final showingBack = (effectiveFlip.abs() % (2 * math.pi)) > math.pi / 2 &&
        (effectiveFlip.abs() % (2 * math.pi)) < 3 * math.pi / 2;

    final scale =
        reduceMotion ? 1.0 : 1.0 + (widget.scaleOnHover - 1.0) * _hover;

    final matrix = Matrix4.identity()
      ..setEntry(3, 2, widget.perspective)
      ..multiply(Matrix4.translationValues(0.0, floatTranslateY, 0.0))
      ..rotateX(rotX)
      ..rotateY(rotY + effectiveFlip);

    final parallaxScale = widget.parallaxDepth * widget.parallaxStrength;
    final parallaxOffset = reduceMotion
        ? Offset.zero
        : Offset(
            (_norm.dx - 0.5) * parallaxScale * _hover * polarity,
            (_norm.dy - 0.5) * parallaxScale * _hover * polarity,
          );
    final overlayScale = reduceMotion
        ? 1.0
        : 1.0 + 0.025 * widget.parallaxStrength.clamp(0.0, 3.0) * _hover;

    final shadowAlpha = widget.shadowIntensity.clamp(0.0, 1.0);
    final shadowDx = -rotY * 42.0;
    final shadowDy = 12.0 + _hover * 12.0 + rotX * 36.0;
    final shadows = shadowAlpha <= 0.001
        ? const <BoxShadow>[]
        : [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: shadowAlpha * (theme.isDark ? 0.65 : 0.36) * (0.65 + 0.35 * _hover),
              ),
              blurRadius: 18.0 + _hover * 20.0,
              spreadRadius: -4.0 + _hover * 2.0,
              offset: Offset(shadowDx, shadowDy),
            ),
            BoxShadow(
              color: Colors.black.withValues(
                alpha: shadowAlpha * (theme.isDark ? 0.3 : 0.14),
              ),
              blurRadius: 6.0,
              offset: const Offset(0, 3),
            ),
          ];

    final glareAmt =
        widget.glareOpacity.clamp(0.0, 1.0) * math.max(_hover, floatWeight * 0.38);
    final glareAlignX = ((_norm.dx - 0.5) * 2.0 * polarity +
            math.cos(_floatTime * 1.05) * 0.45 * floatWeight)
        .clamp(-1.1, 1.1);
    final glareAlignY = ((_norm.dy - 0.5) * 2.0 * polarity +
            math.sin(_floatTime * 1.35) * 0.45 * floatWeight)
        .clamp(-1.1, 1.1);

    Widget activeFace;
    if (showingBack) {
      activeFace = Transform(
        alignment: Alignment.center,
        transform: Matrix4.rotationY(math.pi),
        child: widget.backChild ?? _DefaultBackFace(theme: theme),
      );
    } else {
      activeFace = Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          if (widget.overlayContent != null)
            Positioned.fill(
              child: Transform.translate(
                offset: parallaxOffset,
                child: Transform.scale(
                  scale: overlayScale,
                  child: widget.overlayContent!,
                ),
              ),
            ),
        ],
      );
    }

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return MouseRegion(
            cursor: widget.flipOnClick
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onEnter: (e) {
              _hovered = true;
              _handlePointer(e.localPosition, constraints.biggest);
            },
            onHover: (e) {
              _hovered = true;
              _handlePointer(e.localPosition, constraints.biggest);
            },
            onExit: (_) {
              _hovered = false;
              _targetNorm = const Offset(0.5, 0.5);
              _ensureTicking();
            },
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: widget.flipOnClick ? _toggleFlip : null,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Transform(
                    alignment: Alignment.center,
                    transform: matrix,
                    child: Transform.scale(
                      scale: scale,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: resolvedRadius,
                          boxShadow: shadows,
                        ),
                        child: ClipRRect(
                          borderRadius: resolvedRadius,
                          child: Stack(
                            fit: StackFit.passthrough,
                            children: [
                              activeFace,
                              if (!reduceMotion && glareAmt > 0.005)
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: RadialGradient(
                                          center: Alignment(
                                            glareAlignX,
                                            glareAlignY,
                                          ),
                                          radius: 0.95,
                                          colors: [
                                            widget.glareColor.withValues(
                                              alpha: glareAmt,
                                            ),
                                            widget.glareColor.withValues(
                                              alpha: glareAmt * 0.28,
                                            ),
                                            widget.glareColor.withValues(
                                              alpha: 0.0,
                                            ),
                                          ],
                                          stops: const [0.0, 0.42, 1.0],
                                        ),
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
                  if (widget.showTooltip &&
                      widget.captionText != null &&
                      _hover > 0.02)
                    Positioned(
                      left: _smoothCursor.dx + 14,
                      top: _smoothCursor.dy - 14,
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: _hover.clamp(0.0, 1.0),
                          child: Transform.rotate(
                            angle: (_vel.dx * 0.08).clamp(-0.22, 0.22),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(7),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x40000000),
                                    blurRadius: 12,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Text(
                                widget.captionText!,
                                style: const TextStyle(
                                  color: Color(0xFF14111F),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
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
      ),
    );
  }
}

class _DefaultBackFace extends StatelessWidget {
  const _DefaultBackFace({required this.theme});

  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: theme.isDark
              ? [const Color(0xFF191B22), const Color(0xFF0E1015)]
              : [const Color(0xFFF6F7FA), const Color(0xFFE6E9F0)],
        ),
        border: Border.all(color: theme.borderStrong),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.flip_camera_android_rounded,
            size: 32,
            color: theme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            'REVERSE SIDE',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 2.0,
              color: theme.mutedForeground,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tap again to flip back',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: theme.foreground,
            ),
          ),
        ],
      ),
    );
  }
}
