import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Playful parallax-wobble card inspired by Aceternity UI's Wobble Card.
///
/// Tracks pointer offset from center: the outer card translates gently toward
/// the pointer while its clipped inner content counter-translates and scales
/// subtly, finished with a procedural film-grain noise overlay.
class WobbleCard extends StatefulWidget {
  const WobbleCard({
    super.key,
    required this.child,
    this.backgroundColor,
    this.borderRadius = 20.0,
    this.translateStrength = 14.0,
    this.wobbleStrength = 16.0,
    this.scaleOnHover = 1.03,
    this.showNoise = true,
    this.noiseOpacity = 0.09,
    this.padding = const EdgeInsets.all(28.0),
    this.width,
    this.height,
    this.onTap,
  });

  final Widget child;

  /// Card surface color. Defaults to an indigo accent surface in dark mode or
  /// the theme's elevated surface.
  final Color? backgroundColor;

  /// Outer and inner corner radius.
  final double borderRadius;

  /// Maximum outer card translation in logical pixels toward the pointer.
  final double translateStrength;

  /// Maximum inner content counter-translation in logical pixels.
  final double wobbleStrength;

  /// Scale factor applied to the inner content while hovered.
  final double scaleOnHover;

  /// Whether to draw the signature subtle grain noise texture overlay.
  final bool showNoise;

  /// Opacity of the grain noise overlay.
  final double noiseOpacity;

  /// Inner padding around [child].
  final EdgeInsetsGeometry padding;

  final double? width;
  final double? height;
  final VoidCallback? onTap;

  @override
  State<WobbleCard> createState() => _WobbleCardState();
}

class _WobbleCardState extends State<WobbleCard>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  Offset _targetOffset = Offset.zero;
  Offset _currentOffset = Offset.zero;
  double _targetHover = 0.0;
  double _currentHover = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void didUpdateWidget(WobbleCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.translateStrength != widget.translateStrength ||
        oldWidget.wobbleStrength != widget.wobbleStrength ||
        oldWidget.scaleOnHover != widget.scaleOnHover ||
        oldWidget.showNoise != widget.showNoise ||
        oldWidget.backgroundColor != widget.backgroundColor) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _ensureTicking() {
    if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 1 / 60
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastElapsed = elapsed;

    final alpha = 1.0 - math.exp(-11.0 * dt);
    final nextOffset = Offset(
      _currentOffset.dx + (_targetOffset.dx - _currentOffset.dx) * alpha,
      _currentOffset.dy + (_targetOffset.dy - _currentOffset.dy) * alpha,
    );
    final nextHover = _currentHover + (_targetHover - _currentHover) * alpha;

    final settled = (nextOffset - _targetOffset).distance < 0.0005 &&
        (nextHover - _targetHover).abs() < 0.0005;

    setState(() {
      if (settled) {
        _currentOffset = _targetOffset;
        _currentHover = _targetHover;
      } else {
        _currentOffset = nextOffset;
        _currentHover = nextHover;
      }
    });

    if (settled) {
      _ticker.stop();
    }
  }

  void _updatePointer(Offset localPosition, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final dx = ((localPosition.dx / size.width) * 2.0 - 1.0).clamp(-1.0, 1.0);
    final dy = ((localPosition.dy / size.height) * 2.0 - 1.0).clamp(-1.0, 1.0);

    _targetHover = 1.0;
    _targetOffset = disableAnimations ? Offset.zero : Offset(dx, dy);
    if (disableAnimations) {
      setState(() {
        _currentHover = 1.0;
        _currentOffset = Offset.zero;
      });
    } else {
      _ensureTicking();
    }
  }

  void _resetPointer() {
    _targetHover = 0.0;
    _targetOffset = Offset.zero;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      setState(() {
        _currentHover = 0.0;
        _currentOffset = Offset.zero;
      });
    } else {
      _ensureTicking();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final bg = widget.backgroundColor ??
        (theme.isDark ? const Color(0xFF3730A3) : const Color(0xFF4F46E5));
    final radius = BorderRadius.circular(widget.borderRadius);

    final outerDx = _currentOffset.dx * widget.translateStrength;
    final outerDy = _currentOffset.dy * widget.translateStrength;
    final innerDx = -_currentOffset.dx * widget.wobbleStrength;
    final innerDy = -_currentOffset.dy * widget.wobbleStrength;
    final innerScale = 1.0 + (widget.scaleOnHover - 1.0) * _currentHover;

    return Builder(
      builder: (innerContext) {
        Size currentSize() {
          final renderObject = innerContext.findRenderObject();
          return renderObject is RenderBox ? renderObject.size : Size.zero;
        }

        return MouseRegion(
          cursor: widget.onTap != null
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onEnter: (e) => _updatePointer(e.localPosition, currentSize()),
          onHover: (e) => _updatePointer(e.localPosition, currentSize()),
          onExit: (_) => _resetPointer(),
          child: GestureDetector(
            onTap: widget.onTap,
            onPanDown: (d) => _updatePointer(d.localPosition, currentSize()),
            onPanUpdate: (d) => _updatePointer(d.localPosition, currentSize()),
            onPanEnd: (_) => _resetPointer(),
            onPanCancel: _resetPointer,
            child: Transform.translate(
              offset: Offset(outerDx, outerDy),
              child: Container(
                width: widget.width,
                height: widget.height,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: radius,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: bg.withValues(
                        alpha: 0.25 + _currentHover * 0.15,
                      ),
                      blurRadius: 24 + _currentHover * 14,
                      offset: Offset(0, 10 + _currentHover * 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: Stack(
                    children: [
                      // Soft top-center ambient highlight matching Aceternity.
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: Alignment(
                                  _currentOffset.dx * 0.4,
                                  -0.8 + _currentOffset.dy * 0.3,
                                ),
                                radius: 1.15,
                                colors: [
                                  Colors.white.withValues(alpha: 0.16),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Counter-translating & scaling inner content.
                      Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.translationValues(
                          innerDx,
                          innerDy,
                          0.0,
                        )..multiply(
                            Matrix4.diagonal3Values(
                              innerScale,
                              innerScale,
                              1.0,
                            ),
                          ),
                        child: Padding(
                          padding: widget.padding,
                          child: widget.child,
                        ),
                      ),

                      // Subtle procedural grain noise overlay.
                      if (widget.showNoise && widget.noiseOpacity > 0)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: RepaintBoundary(
                              child: CustomPaint(
                                painter: _WobbleNoisePainter(
                                  opacity: widget.noiseOpacity,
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
        );
      },
    );
  }
}

class _WobbleNoisePainter extends CustomPainter {
  const _WobbleNoisePainter({required this.opacity});

  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final lightPaint = Paint()
      ..color = Colors.white.withValues(alpha: opacity)
      ..style = PaintingStyle.fill;
    final darkPaint = Paint()
      ..color = Colors.black.withValues(alpha: opacity * 0.75)
      ..style = PaintingStyle.fill;

    const step = 6.0;
    final cols = (size.width / step).ceil();
    final rows = (size.height / step).ceil();

    // Deterministic fast hash grain — zero allocations, consistent per pixel.
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        var h = (x * 374761393 + y * 668265263) ^ 0x5BF03635;
        h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
        final v = (h & 0xFF) / 255.0;
        if (v > 0.72) {
          final jitterX = ((h >> 8) & 0x3) * 1.2;
          final jitterY = ((h >> 10) & 0x3) * 1.2;
          canvas.drawRect(
            Rect.fromLTWH(x * step + jitterX, y * step + jitterY, 1.4, 1.4),
            lightPaint,
          );
        } else if (v < 0.24) {
          final jitterX = ((h >> 8) & 0x3) * 1.2;
          final jitterY = ((h >> 10) & 0x3) * 1.2;
          canvas.drawRect(
            Rect.fromLTWH(x * step + jitterX, y * step + jitterY, 1.4, 1.4),
            darkPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_WobbleNoisePainter oldDelegate) =>
      oldDelegate.opacity != opacity;
}
