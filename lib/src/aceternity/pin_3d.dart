import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Hover-activated 3D perspective pin card inspired by Aceternity UI's 3D Pin.
///
/// At rest, displays a crisp elevated card. On hover, smoothly tilts the card
/// backward into 3D space while raising a floating pill badge connected via a
/// luminous vertical laser stem and 3 pulsing concentric radar ripple rings on
/// the tilted card plane.
class Pin3D extends StatefulWidget {
  const Pin3D({
    super.key,
    required this.child,
    this.title = '/fakebits.dev',
    this.width = 280.0,
    this.height = 240.0,
    this.tiltAngle = 40.0,
    this.hoverScale = 0.85,
    this.accentColor = const Color(0xFF06B6D4),
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = 16.0,
    this.padding = const EdgeInsets.all(18),
    this.duration = const Duration(milliseconds: 520),
    this.onTap,
  });

  /// Main content inside the 3D card surface.
  final Widget child;

  /// Label shown inside the floating pill badge above the laser stem.
  final String title;

  /// Card width in logical pixels.
  final double? width;

  /// Card height in logical pixels.
  final double? height;

  /// Backward X-axis tilt angle in degrees on hover (default `40.0`).
  final double tiltAngle;

  /// Scale factor applied to the tilted card on hover (default `0.85`).
  final double hoverScale;

  /// Luminous accent color for the laser stem, pinpoint glow, and radar rings.
  final Color accentColor;

  /// Card surface background color override.
  final Color? backgroundColor;

  /// Card border color override.
  final Color? borderColor;

  /// Card corner radius.
  final double borderRadius;

  /// Internal padding around [child] inside the 3D card surface.
  final EdgeInsetsGeometry padding;

  /// Transition duration between resting and hovered 3D states.
  final Duration duration;

  /// Optional tap callback.
  final VoidCallback? onTap;

  @override
  State<Pin3D> createState() => _Pin3DState();
}

class _Pin3DState extends State<Pin3D> with TickerProviderStateMixin {
  late final AnimationController _hoverController;
  late final AnimationController _rippleController;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _hoverController = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
  }

  @override
  void didUpdateWidget(Pin3D oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _hoverController.duration = widget.duration;
    }
  }

  @override
  void dispose() {
    _hoverController.dispose();
    _rippleController.dispose();
    super.dispose();
  }

  void _setHovered(bool hovered) {
    if (_isHovered == hovered) return;
    _isHovered = hovered;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    if (hovered) {
      if (disableAnimations) {
        _hoverController.value = 1.0;
      } else {
        _hoverController.forward();
        if (!_rippleController.isAnimating) {
          _rippleController.repeat();
        }
      }
    } else {
      if (disableAnimations) {
        _hoverController.value = 0.0;
      } else {
        _hoverController.reverse().then((_) {
          if (mounted && !_isHovered) {
            _rippleController.stop();
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final cardWidth = widget.width ?? 280.0;
    final cardHeight = widget.height ?? 240.0;
    final topStageSpace = 112.0;

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: (_) => _setHovered(true),
        onTapCancel: () => _setHovered(false),
        child: SizedBox(
          width: cardWidth + 40,
          height: cardHeight + topStageSpace,
          child: AnimatedBuilder(
            animation: Listenable.merge([_hoverController, _rippleController]),
            builder: (context, _) {
              final t = Curves.easeOutCubic.transform(_hoverController.value);
              final tiltRad = (widget.tiltAngle * math.pi / 180.0) * t;
              final scale = 1.0 + (widget.hoverScale - 1.0) * t;

              final cardMatrix = Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateX(tiltRad)
                ..multiply(Matrix4.diagonal3Values(scale, scale, 1.0));

              final cardCenterY = topStageSpace + cardHeight * 0.5;
              final pillTop = 18.0 + (1.0 - t) * 20.0;
              final stemTop = pillTop + 34.0;

              return Stack(
                alignment: Alignment.topCenter,
                clipBehavior: Clip.none,
                children: [
                  // 1. Tilting 3D Card.
                  Positioned(
                    top: topStageSpace,
                    child: Transform(
                      alignment: Alignment.center,
                      transform: cardMatrix,
                      child: Container(
                        width: cardWidth,
                        height: cardHeight,
                        decoration: BoxDecoration(
                          color: widget.backgroundColor ?? theme.surface,
                          borderRadius:
                              BorderRadius.circular(widget.borderRadius),
                          border: Border.all(
                            color: Color.lerp(
                              widget.borderColor ?? theme.border,
                              widget.accentColor.withValues(alpha: 0.45),
                              t * 0.6,
                            )!,
                            width: 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: (theme.isDark ? 0.50 : 0.14) + t * 0.18,
                              ),
                              blurRadius: 24 + t * 24,
                              offset: Offset(0, 10 + t * 14),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius:
                              BorderRadius.circular(widget.borderRadius),
                          child: Padding(
                            padding: widget.padding,
                            child: widget.child,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 2. Concentric pulsing radar ripple rings on the 3D plane.
                  if (t > 0.01)
                    Positioned(
                      top: cardCenterY - 90,
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: t,
                          child: Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.0012)
                              ..rotateX(math.max(tiltRad, 0.45)),
                            child: SizedBox(
                              width: 180,
                              height: 180,
                              child: CustomPaint(
                                painter: _PinRadarRingsPainter(
                                  progress: _rippleController.value,
                                  color: widget.accentColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                  // 3. Glowing vertical laser stem & pinpoint dot.
                  if (t > 0.01)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _PinLaserStemPainter(
                            progress: t,
                            topY: stemTop,
                            bottomY: cardCenterY,
                            accentColor: widget.accentColor,
                          ),
                        ),
                      ),
                    ),

                  // 4. Floating pill badge.
                  if (t > 0.01)
                    Positioned(
                      top: pillTop,
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: t,
                          child: _PinFloatingPill(
                            title: widget.title,
                            accentColor: widget.accentColor,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PinFloatingPill extends StatelessWidget {
  const _PinFloatingPill({
    required this.title,
    required this.accentColor,
  });

  final String title;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final pillBg = theme.isDark
        ? const Color(0xFF09090B)
        : theme.foreground;
    final pillFg = theme.isDark
        ? const Color(0xFFFAFAFA)
        : theme.background;
    final highlightColor =
        Color.lerp(const Color(0xFF34D399), accentColor, 0.45) ?? accentColor;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(
            color: pillBg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.24),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            title,
            style: TextStyle(
              color: pillFg,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ),
        // Aceternity's iconic ultra-thin 1px glowing emerald/cyan highlight
        // line flush along the very bottom edge of the floating pill badge.
        Positioned(
          bottom: 0,
          left: 14,
          right: 14,
          child: IgnorePointer(
            child: Container(
              height: 1.0,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    highlightColor.withValues(alpha: 0.0),
                    highlightColor.withValues(alpha: 0.92),
                    highlightColor.withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: highlightColor.withValues(alpha: 0.55),
                    blurRadius: 5.0,
                    spreadRadius: 0.2,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PinLaserStemPainter extends CustomPainter {
  const _PinLaserStemPainter({
    required this.progress,
    required this.topY,
    required this.bottomY,
    required this.accentColor,
  });

  final double progress;
  final double topY;
  final double bottomY;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final currentTopY = bottomY - (bottomY - topY) * progress;

    // Wide soft atmospheric glow beam.
    final glowPaint = Paint()
      ..strokeWidth = 5.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0)
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          accentColor.withValues(alpha: 0.65 * progress),
        ],
      ).createShader(Rect.fromLTRB(cx - 4, currentTopY, cx + 4, bottomY));
    canvas.drawLine(Offset(cx, currentTopY), Offset(cx, bottomY), glowPaint);

    // Crisp 1.5px core beam.
    final corePaint = Paint()
      ..strokeWidth = 1.5
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          accentColor.withValues(alpha: 0.95 * progress),
          Colors.white.withValues(alpha: 0.9 * progress),
        ],
        stops: const [0.0, 0.85, 1.0],
      ).createShader(Rect.fromLTRB(cx - 1, currentTopY, cx + 1, bottomY));
    canvas.drawLine(Offset(cx, currentTopY), Offset(cx, bottomY), corePaint);

    // Pinpoint contact halo & bright core dot on the card surface.
    final center = Offset(cx, bottomY);
    canvas.drawCircle(
      center,
      7.0 * progress,
      Paint()
        ..color = accentColor.withValues(alpha: 0.55 * progress)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.0),
    );
    canvas.drawCircle(
      center,
      2.6 * progress,
      Paint()..color = accentColor.withValues(alpha: progress),
    );
    canvas.drawCircle(
      center,
      1.3 * progress,
      Paint()..color = Colors.white.withValues(alpha: progress),
    );
  }

  @override
  bool shouldRepaint(_PinLaserStemPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.topY != topY ||
        oldDelegate.bottomY != bottomY ||
        oldDelegate.accentColor != accentColor;
  }
}

class _PinRadarRingsPainter extends CustomPainter {
  const _PinRadarRingsPainter({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width * 0.48;

    for (var i = 0; i < 3; i++) {
      final phase = (progress + i / 3.0) % 1.0;
      final eased = Curves.easeOut.transform(phase);
      final radius = maxRadius * (0.12 + 0.88 * eased);
      final envelope = phase < 0.18
          ? (phase / 0.18)
          : math.pow((1.0 - phase) / 0.82, 1.25).toDouble();
      final opacity = (envelope * 0.34).clamp(0.0, 1.0);

      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = color.withValues(alpha: opacity * 0.18)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = color.withValues(alpha: opacity * 0.82)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9,
      );
    }
  }

  @override
  bool shouldRepaint(_PinRadarRingsPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
