import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Linear-style illuminated section header with dual symmetrical conic light
/// cones and a crisp glowing horizontal lamp bar, faithful to Aceternity UI's
/// Lamp Effect.
class LampContainer extends StatefulWidget {
  const LampContainer({
    super.key,
    this.child,
    this.lampColor = const Color(0xFF06B6D4),
    this.backgroundColor = const Color(0xFF020617),
    this.beamSpread = 1.0,
    this.glowIntensity = 1.0,
    this.animationDuration = const Duration(milliseconds: 900),
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
    this.animateChild = true,
  });

  /// Content displayed inside the illuminated cone below the lamp bar.
  final Widget? child;

  /// Primary accent color of the glowing lamp bar and dual conic light beams.
  final Color lampColor;

  /// Deep backdrop color behind and masking the lamp effect.
  final Color backgroundColor;

  /// Multiplier for horizontal bar width and conic spread (`0.4`–`1.6`).
  final double beamSpread;

  /// Multiplier for glow halo and conic light brightness (`0.0`–`2.2`).
  final double glowIntensity;

  /// Duration of the mount/replay widening animation.
  final Duration animationDuration;

  /// Inner padding around [child].
  final EdgeInsetsGeometry padding;

  /// Whether [child] gently rises upward and fades into the illuminated cone.
  final bool animateChild;

  @override
  State<LampContainer> createState() => _LampContainerState();
}

class _LampContainerState extends State<LampContainer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant LampContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animationDuration != widget.animationDuration) {
      _controller.duration = widget.animationDuration;
      if (!_controller.isAnimating && _controller.value >= 1.0) {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return ColoredBox(
      color: widget.backgroundColor,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final rawT = reduceMotion ? 1.0 : _controller.value;
            final t = Curves.easeInOutCubic.transform(rawT);

            return Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _LampPainter(
                      progress: t,
                      lampColor: widget.lampColor,
                      backgroundColor: widget.backgroundColor,
                      beamSpread: widget.beamSpread.clamp(0.25, 2.0),
                      glowIntensity: widget.glowIntensity.clamp(0.0, 2.5),
                    ),
                  ),
                ),
                if (child != null)
                  Align(
                    alignment: const Alignment(0.0, 0.24),
                    child: Padding(
                      padding: widget.padding,
                      child: widget.animateChild
                          ? Opacity(
                              opacity: (0.3 + 0.7 * t).clamp(0.0, 1.0),
                              child: Transform.translate(
                                offset: Offset(0.0, (1.0 - t) * 44.0),
                                child: child,
                              ),
                            )
                          : child,
                    ),
                  ),
              ],
            );
          },
          child: widget.child,
        ),
      ),
    );
  }
}

class _LampPainter extends CustomPainter {
  const _LampPainter({
    required this.progress,
    required this.lampColor,
    required this.backgroundColor,
    required this.beamSpread,
    required this.glowIntensity,
  });

  final double progress;
  final Color lampColor;
  final Color backgroundColor;
  final double beamSpread;
  final double glowIntensity;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final cx = size.width * 0.5;
    final lampY = (size.height * 0.30).clamp(48.0, size.height * 0.45);
    final maxHalfW =
        (size.width * 0.30 * beamSpread).clamp(48.0, size.width * 0.48);
    final halfW = ui.lerpDouble(maxHalfW * 0.46, maxHalfW, progress)!;
    final alphaT = ui.lerpDouble(0.45, 1.0, progress)!;
    final intensity = (alphaT * glowIntensity).clamp(0.0, 2.2);
    final brightLamp = Color.lerp(lampColor, Colors.white, 0.38) ?? lampColor;
    final coreWhite = Color.lerp(lampColor, Colors.white, 0.76) ?? Colors.white;

    final coneHeight = (size.height - lampY).clamp(80.0, size.height);

    // 1. Wide, continuous atmospheric radial dome fading smoothly to 0.0
    //    well before any edge so zero hard boundary can ever appear.
    final domeRx = math.max(halfW * 2.25, size.width * 0.34);
    final domeRy = math.max(coneHeight * 0.88, 120.0);
    canvas.save();
    canvas.translate(cx, lampY + coneHeight * 0.05);
    canvas.scale(1.0, domeRy / domeRx);
    canvas.drawRect(
      Rect.fromCircle(center: Offset.zero, radius: domeRx),
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          domeRx,
          [
            lampColor.withValues(alpha: (0.42 * intensity).clamp(0.0, 1.0)),
            lampColor.withValues(alpha: (0.28 * intensity).clamp(0.0, 1.0)),
            lampColor.withValues(alpha: (0.13 * intensity).clamp(0.0, 1.0)),
            lampColor.withValues(alpha: (0.04 * intensity).clamp(0.0, 1.0)),
            backgroundColor.withValues(alpha: 0.0),
          ],
          const [0.0, 0.28, 0.56, 0.80, 1.0],
        ),
    );
    canvas.restore();

    // 2. Symmetrical dual-lobe Gaussian-blurred soft light cones radiating
    //    outward beneath the lamp bar with zero diagonal hard edges.
    final lobeWidth = halfW * 1.65;
    final lobeHeight = (coneHeight * 0.68).clamp(88.0, 260.0);
    final lobeOffsetY = lampY + lobeHeight * 0.34;
    final lobeOffsetX = halfW * 0.44;
    const lobeAngle = 0.24;

    void paintSoftLobe(double sign) {
      canvas.save();
      canvas.translate(cx + sign * lobeOffsetX, lobeOffsetY);
      canvas.rotate(sign * lobeAngle);
      final lobeRect = Rect.fromCenter(
        center: Offset.zero,
        width: lobeWidth,
        height: lobeHeight,
      );
      canvas.drawOval(
        lobeRect,
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 48.0)
          ..shader = ui.Gradient.radial(
            Offset(0.0, -lobeHeight * 0.22),
            math.max(lobeWidth, lobeHeight) * 0.62,
            [
              lampColor.withValues(alpha: (0.58 * intensity).clamp(0.0, 1.0)),
              lampColor.withValues(alpha: (0.24 * intensity).clamp(0.0, 1.0)),
              lampColor.withValues(alpha: (0.06 * intensity).clamp(0.0, 1.0)),
              backgroundColor.withValues(alpha: 0.0),
            ],
            const [0.0, 0.40, 0.75, 1.0],
          ),
      );
      canvas.restore();
    }

    paintSoftLobe(-1.0);
    paintSoftLobe(1.0);

    // 3. Soft volumetric ambient glow pool + tighter hot core beneath the bar.
    final wideGlowRect = Rect.fromCenter(
      center: Offset(cx, lampY + 12.0),
      width: halfW * 2.15,
      height: (coneHeight * 0.40).clamp(64.0, 176.0),
    );
    canvas.drawOval(
      wideGlowRect,
      Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 48.0)
        ..shader = ui.Gradient.radial(
          Offset(cx, lampY + 4.0),
          halfW * 1.15,
          [
            brightLamp.withValues(alpha: (0.52 * intensity).clamp(0.0, 1.0)),
            lampColor.withValues(alpha: (0.24 * intensity).clamp(0.0, 1.0)),
            backgroundColor.withValues(alpha: 0.0),
          ],
          const [0.0, 0.50, 1.0],
        ),
    );

    final coreGlowRect = Rect.fromCenter(
      center: Offset(cx, lampY + 4.0),
      width: halfW * 1.38,
      height: (coneHeight * 0.18).clamp(32.0, 86.0),
    );
    canvas.drawOval(
      coreGlowRect,
      Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22.0)
        ..shader = ui.Gradient.radial(
          Offset(cx, lampY + 2.0),
          halfW * 0.78,
          [
            coreWhite.withValues(alpha: (0.50 * intensity).clamp(0.0, 1.0)),
            brightLamp.withValues(alpha: (0.34 * intensity).clamp(0.0, 1.0)),
            backgroundColor.withValues(alpha: 0.0),
          ],
          const [0.0, 0.45, 1.0],
        ),
    );

    // 4. Gentle bottom fade into exact backgroundColor so lower content sits
    //    in deep atmospheric falloff on any container height.
    final bottomMaskTop = lampY + coneHeight * 0.56;
    final bottomMaskRect = Rect.fromLTWH(
      0,
      bottomMaskTop,
      size.width,
      size.height - bottomMaskTop,
    );
    canvas.drawRect(
      bottomMaskRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            backgroundColor.withValues(alpha: 0.0),
            backgroundColor.withValues(alpha: 0.65),
            backgroundColor,
          ],
          stops: const [0.0, 0.62, 1.0],
        ).createShader(bottomMaskRect),
    );

    // 5. Seamless solid backgroundColor top cap ending flush right at lampY
    //    so zero glow bleeds above and zero dark shadow seam exists.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, lampY),
      Paint()..color = backgroundColor,
    );

    // 6. Crisp glowing horizontal lamp tube sitting flush on lampY
    //    (soft luminous halo + razor-crisp 2px bright core).
    final barStart = Offset(cx - halfW, lampY);
    final barEnd = Offset(cx + halfW, lampY);
    final barRect = Rect.fromLTRB(barStart.dx, lampY - 8, barEnd.dx, lampY + 8);

    // Soft downward-weighted glow halo clipped strictly to >= lampY - 1 so
    // the ceiling remains seamlessly clean while the bar gleams vividly.
    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(0, lampY - 1.5, size.width, size.height - (lampY - 1.5)),
    );
    final barBloomPaint = Paint()
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0)
      ..shader = LinearGradient(
        colors: [
          lampColor.withValues(alpha: 0.0),
          brightLamp.withValues(
            alpha: (0.90 * intensity).clamp(0.0, 1.0),
          ),
          lampColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(barRect);
    canvas.drawLine(barStart, barEnd, barBloomPaint);
    canvas.restore();

    final barCorePaint = Paint()
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [
          brightLamp.withValues(alpha: 0.0),
          brightLamp.withValues(alpha: (0.95 * alphaT).clamp(0.0, 1.0)),
          coreWhite.withValues(alpha: (1.0 * alphaT).clamp(0.0, 1.0)),
          brightLamp.withValues(alpha: (0.95 * alphaT).clamp(0.0, 1.0)),
          brightLamp.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.14, 0.5, 0.86, 1.0],
      ).createShader(barRect);
    canvas.drawLine(barStart, barEnd, barCorePaint);
  }

  @override
  bool shouldRepaint(_LampPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.lampColor != lampColor ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.beamSpread != beamSpread ||
        oldDelegate.glowIntensity != glowIntensity;
  }
}
