import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Pointer interaction mode for [CompareSlider].
enum CompareSlideMode {
  /// Moving the cursor across the widget immediately scrubs the divider.
  hover,

  /// Requires dragging to move the divider.
  drag,
}

/// Before/after interactive comparison slider inspired by Aceternity UI's
/// Compare component.
///
/// Clips [firstChild] over [secondChild] at a glowing vertical divider line
/// complete with animated drifting sparkle particles, optional autoplay sweep,
/// and a sleek `⋮` grip handlebar.
class CompareSlider extends StatefulWidget {
  const CompareSlider({
    super.key,
    required this.firstChild,
    required this.secondChild,
    this.width = 480.0,
    this.height = 340.0,
    this.initialSliderPercentage = 0.5,
    this.slideMode = CompareSlideMode.hover,
    this.showHandlebar = true,
    this.autoplay = false,
    this.autoplayDuration = const Duration(milliseconds: 5000),
    this.dividerColor = const Color(0xFF6366F1),
    this.showSparkles = true,
    this.borderRadius = 16.0,
    this.onChanged,
  });

  /// Left / "before" layer clipped cleanly at the divider X position.
  final Widget firstChild;

  /// Right / "after" base layer displayed underneath [firstChild].
  final Widget secondChild;

  /// Optional fixed width; expands to parent constraints when null.
  final double? width;

  /// Optional fixed height; expands to parent constraints when null.
  final double? height;

  /// Initial normalized divider position in `[0.0, 1.0]`.
  final double initialSliderPercentage;

  /// Whether pointer hover or explicit dragging controls the divider.
  final CompareSlideMode slideMode;

  /// Whether to render the centered `⋮` drag pill handle on the divider.
  final bool showHandlebar;

  /// Smoothly sweeps the divider back and forth when idle.
  final bool autoplay;

  /// Full oscillation period for [autoplay].
  final Duration autoplayDuration;

  /// Luminous accent color of the vertical divider beam and sparkles.
  final Color dividerColor;

  /// Whether to paint animated drifting sparkle particles along the divider.
  final bool showSparkles;

  /// Outer container corner radius.
  final double borderRadius;

  /// Called whenever the normalized divider percentage changes.
  final ValueChanged<double>? onChanged;

  @override
  State<CompareSlider> createState() => _CompareSliderState();
}

class _CompareSliderState extends State<CompareSlider>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late double _percentage;
  double _timeSeconds = 0.0;
  Duration _lastElapsed = Duration.zero;
  bool _isInteracting = false;

  @override
  void initState() {
    super.initState();
    _percentage = widget.initialSliderPercentage.clamp(0.0, 1.0);
    _ticker = createTicker(_onTick);
    _syncTicker();
  }

  @override
  void didUpdateWidget(CompareSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSliderPercentage != widget.initialSliderPercentage &&
        !_isInteracting) {
      _percentage = widget.initialSliderPercentage.clamp(0.0, 1.0);
    }
    if (oldWidget.autoplay != widget.autoplay ||
        oldWidget.showSparkles != widget.showSparkles ||
        oldWidget.autoplayDuration != widget.autoplayDuration) {
      _syncTicker();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _syncTicker() {
    final needsTicker = widget.showSparkles || widget.autoplay;
    if (needsTicker && !_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    } else if (!needsTicker && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 1 / 60
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastElapsed = elapsed;

    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) return;

    setState(() {
      _timeSeconds += dt;
      if (widget.autoplay && !_isInteracting) {
        final period =
            (widget.autoplayDuration.inMilliseconds / 1000.0).clamp(0.5, 60.0);
        final wave = 0.5 - 0.36 * math.cos(_timeSeconds * 2 * math.pi / period);
        _percentage = wave.clamp(0.05, 0.95);
      }
    });
  }

  void _updateFromX(double dx, double width) {
    if (width <= 0) return;
    final next = (dx / width).clamp(0.0, 1.0);
    if ((next - _percentage).abs() > 0.0005) {
      setState(() => _percentage = next);
      widget.onChanged?.call(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final radius = BorderRadius.circular(widget.borderRadius);

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : (widget.width ?? 480.0);
          final height = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : (widget.height ?? 340.0);
          final sliderX = (_percentage * width).clamp(0.0, width);

          return MouseRegion(
            cursor: widget.slideMode == CompareSlideMode.drag
                ? SystemMouseCursors.resizeLeftRight
                : SystemMouseCursors.resizeColumn,
            onEnter: (e) {
              _isInteracting = true;
              if (widget.slideMode == CompareSlideMode.hover) {
                _updateFromX(e.localPosition.dx, width);
              }
            },
            onHover: (e) {
              if (widget.slideMode == CompareSlideMode.hover) {
                _isInteracting = true;
                _updateFromX(e.localPosition.dx, width);
              }
            },
            onExit: (_) => _isInteracting = false,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (d) {
                _isInteracting = true;
                _updateFromX(d.localPosition.dx, width);
              },
              onHorizontalDragUpdate: (d) {
                _updateFromX(d.localPosition.dx, width);
              },
              onHorizontalDragEnd: (_) => _isInteracting = false,
              onHorizontalDragCancel: () => _isInteracting = false,
              onTapDown: (d) => _updateFromX(d.localPosition.dx, width),
              child: Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: theme.border, width: 1.0),
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Right / base layer.
                      Positioned.fill(child: widget.secondChild),

                      // Left / clipped comparison layer.
                      Positioned.fill(
                        child: ClipRect(
                          clipper: _CompareHorizontalClipper(clipWidth: sliderX),
                          child: widget.firstChild,
                        ),
                      ),

                      // Glowing vertical divider beam + animated sparkles.
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _CompareBeamSparklesPainter(
                              sliderX: sliderX,
                              dividerColor: widget.dividerColor,
                              showSparkles: widget.showSparkles,
                              timeSeconds: _timeSeconds,
                            ),
                          ),
                        ),
                      ),

                      // Centered sleek `⋮` pill handlebar.
                      if (widget.showHandlebar)
                        Positioned(
                          left: (sliderX - 12).clamp(0.0, math.max(0.0, width - 24)),
                          top: (height / 2) - 18,
                          child: IgnorePointer(
                            child: _CompareHandlebar(
                              accentColor: widget.dividerColor,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CompareHorizontalClipper extends CustomClipper<Rect> {
  const _CompareHorizontalClipper({required this.clipWidth});

  final double clipWidth;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, clipWidth, size.height);

  @override
  bool shouldReclip(_CompareHorizontalClipper oldClipper) =>
      oldClipper.clipWidth != clipWidth;
}

class _CompareHandlebar extends StatelessWidget {
  const _CompareHandlebar({required this.accentColor});

  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 36,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.35),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.32),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: accentColor.withValues(alpha: 0.35),
            blurRadius: 12,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(3, (i) {
          return Container(
            width: 3.2,
            height: 3.2,
            margin: const EdgeInsets.symmetric(vertical: 1.6),
            decoration: const BoxDecoration(
              color: Color(0xFF18181B),
              shape: BoxShape.circle,
            ),
          );
        }),
      ),
    );
  }
}

class _CompareBeamSparklesPainter extends CustomPainter {
  const _CompareBeamSparklesPainter({
    required this.sliderX,
    required this.dividerColor,
    required this.showSparkles,
    required this.timeSeconds,
  });

  final double sliderX;
  final Color dividerColor;
  final bool showSparkles;
  final double timeSeconds;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // 1. Tall, smooth edge-free vertical atmospheric mist radiating off the
    //    divider (fades smoothly both horizontally and vertically to alpha 0.0
    //    well before any clip boundary, with zero sharp oval edge).
    const rightMistWidth = 88.0;
    const leftMistWidth = 18.0;
    final mistRect = Rect.fromLTWH(
      sliderX - leftMistWidth,
      0,
      leftMistWidth + rightMistWidth,
      size.height,
    );

    canvas.saveLayer(mistRect, Paint());

    // Whisper-soft left-side bleed so the beam feels volumetrically seated.
    final leftRect = Rect.fromLTWH(
      sliderX - leftMistWidth,
      0,
      leftMistWidth,
      size.height,
    );
    canvas.drawRect(
      leftRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [
            dividerColor.withValues(alpha: 0.14),
            dividerColor.withValues(alpha: 0.04),
            dividerColor.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(leftRect),
    );

    // Wide smooth right-side atmospheric mist.
    final rightRect = Rect.fromLTWH(sliderX, 0, rightMistWidth, size.height);
    canvas.drawRect(
      rightRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            dividerColor.withValues(alpha: 0.34),
            dividerColor.withValues(alpha: 0.16),
            dividerColor.withValues(alpha: 0.05),
            dividerColor.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.28, 0.64, 1.0],
        ).createShader(rightRect),
    );

    // Tighter luminous inner mist hugging the right side of the divider.
    const innerMistWidth = 28.0;
    final innerRect = Rect.fromLTWH(sliderX, 0, innerMistWidth, size.height);
    canvas.drawRect(
      innerRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            dividerColor.withValues(alpha: 0.26),
            dividerColor.withValues(alpha: 0.08),
            dividerColor.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(innerRect),
    );

    // Smooth vertical bell-curve alpha mask fading completely to 0.0 at top & bottom.
    canvas.drawRect(
      mistRect,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x00FFFFFF),
            Color(0x66FFFFFF),
            Color(0xE6FFFFFF),
            Color(0xFFFFFFFF),
            Color(0xE6FFFFFF),
            Color(0x66FFFFFF),
            Color(0x00FFFFFF),
          ],
          stops: [0.0, 0.16, 0.36, 0.50, 0.64, 0.84, 1.0],
        ).createShader(mistRect),
    );
    canvas.restore();

    // 2. Soft vertical halo behind the hairline.
    final haloPaint = Paint()
      ..strokeWidth = 6.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.0)
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          dividerColor.withValues(alpha: 0.72),
          Colors.transparent,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromLTWH(sliderX - 3, 0, 6, size.height));
    canvas.drawLine(
      Offset(sliderX, 0),
      Offset(sliderX, size.height),
      haloPaint,
    );

    // 3. Crisp luminous core divider hairline.
    final corePaint = Paint()
      ..strokeWidth = 1.6
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          dividerColor,
          Colors.white,
          dividerColor,
          Colors.transparent,
        ],
        stops: const [0.0, 0.15, 0.5, 0.85, 1.0],
      ).createShader(Rect.fromLTWH(sliderX - 1, 0, 2, size.height));
    canvas.drawLine(
      Offset(sliderX, 0),
      Offset(sliderX, size.height),
      corePaint,
    );

    // 4. Delicate twinkling sparkle dots drifting gently along the beam.
    if (!showSparkles) return;

    const particleCount = 34;
    for (var i = 0; i < particleCount; i++) {
      // Deterministic pseudo-random seed per particle.
      final seedA = ((i * 73856093) ^ 0x5A17) & 0xFFFF;
      final seedB = ((i * 19349663) ^ 0x3C6EF372) & 0xFFFF;
      final speed = 0.18 + (seedA / 65535.0) * 0.42;
      final phase = ((timeSeconds * speed) + (seedB / 65535.0)) % 1.0;

      final baseY = ((seedA % 997) / 997.0) * size.height * 0.84 +
          size.height * 0.08;
      final driftX = 2.0 + phase * (22.0 + (seedB % 40));
      final driftY = math.sin(timeSeconds * 1.4 + i * 1.7) * 5.0;
      final px = sliderX + driftX;
      final py = baseY + driftY;

      // Smooth fade-in/out over particle life + gentle vertical mist envelope + twinkle.
      final lifeAlpha = math.sin(phase * math.pi);
      final verticalEnvelope =
          math.sin((py / size.height).clamp(0.0, 1.0) * math.pi);
      final twinkle = 0.45 + 0.55 * math.sin(timeSeconds * 4.4 + i * 2.3);
      final alpha = (lifeAlpha * verticalEnvelope * twinkle).clamp(0.0, 1.0);
      if (alpha <= 0.02) continue;

      final radius = 0.65 + ((seedA % 5) / 5.0) * 1.1;
      final color = i % 3 == 0 ? dividerColor : Colors.white;
      if (radius > 1.2) {
        canvas.drawCircle(
          Offset(px, py),
          radius * 2.2,
          Paint()
            ..color = color.withValues(alpha: alpha * 0.25)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.0),
        );
      }
      canvas.drawCircle(
        Offset(px, py),
        radius,
        Paint()..color = color.withValues(alpha: alpha * 0.88),
      );
    }
  }

  @override
  bool shouldRepaint(_CompareBeamSparklesPainter oldDelegate) {
    return oldDelegate.sliderX != sliderX ||
        oldDelegate.dividerColor != dividerColor ||
        oldDelegate.showSparkles != showSparkles ||
        oldDelegate.timeSeconds != timeSeconds;
  }
}
