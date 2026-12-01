import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Sweeping volumetric diagonal hero spotlight effect supporting both
/// Aceternity UI's classic single-beam Spotlight and Spotlight New's symmetric
/// gently swaying dual-beam configuration.
class AceternitySpotlight extends StatefulWidget {
  const AceternitySpotlight({
    super.key,
    this.fillColor = Colors.white,
    this.secondaryColor = const Color(0xFF38BDF8),
    this.dualBeam = false,
    this.intensity = 0.28,
    this.backgroundColor = const Color(0xFF09090B),
    this.child,
  });

  /// Primary volumetric spotlight cone color (defaults to pure crisp white).
  final Color fillColor;

  /// Secondary atmospheric accent color blended into outer scatter and dual-beam
  /// Spotlight New side shafts (defaults to sky-cyan `#38BDF8`).
  final Color secondaryColor;

  /// When `false`, renders Aceternity UI's iconic single sweeping diagonal hero
  /// spotlight from the upper-left. When `true`, renders Spotlight New's
  /// symmetric left + right gently swaying volumetric beams.
  final bool dualBeam;

  /// Overall beam brightness multiplier (`0.0`–`1.0`, defaults to `0.28`).
  final double intensity;

  /// Hero container backdrop color behind the volumetric spotlight cones.
  final Color backgroundColor;

  /// Optional foreground hero content illuminated by the spotlight.
  final Widget? child;

  @override
  State<AceternitySpotlight> createState() => _AceternitySpotlightState();
}

class _AceternitySpotlightState extends State<AceternitySpotlight>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _clockNotifier = ValueNotifier<double>(0.0);

  double _entranceElapsed = 0.0;
  Duration? _lastTick;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextReduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (nextReduce != _reduceMotion) {
      _reduceMotion = nextReduce;
      if (_reduceMotion) {
        _entranceElapsed = 3.0;
        _clockNotifier.value = 0.0;
      }
    }
  }

  @override
  void didUpdateWidget(covariant AceternitySpotlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Replay the smooth sweep-in entrance when toggling single vs dual mode
    if (oldWidget.dualBeam != widget.dualBeam && !_reduceMotion) {
      _entranceElapsed = 0.0;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clockNotifier.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    if (_reduceMotion) {
      _lastTick = elapsed;
      return;
    }

    final previous = _lastTick;
    _lastTick = elapsed;
    if (previous == null) return;

    final dt = ((elapsed - previous).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _entranceElapsed += dt;
    _clockNotifier.value += dt;
  }

  @override
  Widget build(BuildContext context) {
    final isDarkBackdrop =
        ThemeData.estimateBrightnessForColor(widget.backgroundColor) ==
        Brightness.dark;

    return ColoredBox(
      color: widget.backgroundColor,
      child: ClipRect(
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _AceternitySpotlightPainter(
                    clockNotifier: _clockNotifier,
                    getEntranceElapsed: () => _entranceElapsed,
                    reduceMotion: _reduceMotion,
                    fillColor: widget.fillColor,
                    secondaryColor: widget.secondaryColor,
                    dualBeam: widget.dualBeam,
                    intensity: widget.intensity.clamp(0.0, 1.5),
                    isDarkBackdrop: isDarkBackdrop,
                  ),
                ),
              ),
            ),
            if (widget.child != null) widget.child!,
          ],
        ),
      ),
    );
  }
}

class _AceternitySpotlightPainter extends CustomPainter {
  _AceternitySpotlightPainter({
    required this.clockNotifier,
    required this.getEntranceElapsed,
    required this.reduceMotion,
    required this.fillColor,
    required this.secondaryColor,
    required this.dualBeam,
    required this.intensity,
    required this.isDarkBackdrop,
  }) : super(repaint: clockNotifier);

  final ValueNotifier<double> clockNotifier;
  final double Function() getEntranceElapsed;
  final bool reduceMotion;
  final Color fillColor;
  final Color secondaryColor;
  final bool dualBeam;
  final double intensity;
  final bool isDarkBackdrop;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || intensity <= 0.001) return;

    final time = clockNotifier.value;
    final entranceRaw = reduceMotion
        ? 1.0
        : (getEntranceElapsed() / (dualBeam ? 1.25 : 1.75)).clamp(0.0, 1.0);
    final entrance = Curves.easeOutCubic.transform(entranceRaw);

    final blend = isDarkBackdrop ? BlendMode.screen : BlendMode.srcOver;

    if (dualBeam) {
      _paintSpotlightNewDual(canvas, size, time, entrance, blend);
    } else {
      _paintClassicSpotlight(canvas, size, time, entrance, blend);
    }
  }

  /// Classic Aceternity UI `/components/spotlight`:
  /// Iconic elongated volumetric diagonal light cone entering from top-left
  /// (`translate(-72%, -62%) scale(0.5)` -> `translate(-50%, -40%) scale(1)`).
  void _paintClassicSpotlight(
    Canvas canvas,
    Size size,
    double time,
    double entrance,
    BlendMode blend,
  ) {
    final w = size.width;
    final h = size.height;
    final diag = math.sqrt(w * w + h * h);

    // Subtle breathing shimmer after entrance settles
    final shimmer = reduceMotion ? 1.0 : 0.95 + 0.05 * math.sin(time * 0.9);
    final alpha = (intensity * entrance * shimmer).clamp(0.0, 1.0);

    // Entrance trajectory sweeping diagonally down-right and expanding
    final slideX = ui.lerpDouble(-w * 0.16, 0.0, entrance)!;
    final slideY = ui.lerpDouble(-h * 0.18, 0.0, entrance)!;
    final scale = ui.lerpDouble(0.56, 1.0, entrance)!;

    // Anchor just outside upper-left corner, rotated ~36° down-right
    final origin = Offset(w * 0.12 + slideX, -h * 0.08 + slideY);
    const angle = 0.64; // ~36.7 degrees diagonal sweep

    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(angle);
    canvas.scale(scale, scale);

    // 1. Wide atmospheric secondary scatter halo
    _drawEllipticalBeam(
      canvas: canvas,
      center: Offset(diag * 0.42, 0.0),
      rx: diag * 0.64,
      ry: diag * 0.24,
      color: secondaryColor,
      peakAlpha: alpha * 0.44,
      blend: blend,
      blurSigma: diag * 0.06,
    );

    // 2. Primary crisp volumetric Aceternity spotlight cone
    _drawEllipticalBeam(
      canvas: canvas,
      center: Offset(diag * 0.36, 0.0),
      rx: diag * 0.56,
      ry: diag * 0.145,
      color: fillColor,
      peakAlpha: alpha * 0.95,
      blend: blend,
      blurSigma: diag * 0.04,
    );

    // 3. Hot focused inner shaft near the lamp aperture
    _drawEllipticalBeam(
      canvas: canvas,
      center: Offset(diag * 0.20, 0.0),
      rx: diag * 0.34,
      ry: diag * 0.055,
      color: fillColor,
      peakAlpha: (alpha * 1.15).clamp(0.0, 0.95),
      blend: blend,
      blurSigma: diag * 0.02,
    );

    canvas.restore();
  }

  /// Aceternity UI `/components/spotlight-new`:
  /// Symmetric left & right volumetric hero beam assemblies with continuous
  /// counter-phase horizontal swaying (`duration = 7s`, `xOffset = ±100px`).
  void _paintSpotlightNewDual(
    Canvas canvas,
    Size size,
    double time,
    double entrance,
    BlendMode blend,
  ) {
    final w = size.width;
    final h = size.height;
    final diag = math.sqrt(w * w + h * h);

    // Serene 7-second sinusoidal sway matching Spotlight New's reverse loop
    final swayUnit = reduceMotion
        ? 0.0
        : math.sin(time * (math.pi * 2.0 / 7.0));
    final maxSway = math.min(w * 0.11, 96.0);
    final swayX = swayUnit * maxSway;

    final alpha = (intensity * entrance).clamp(0.0, 1.0);
    final scaleY = ui.lerpDouble(0.75, 1.0, entrance)!;

    // Paint symmetric left beam (+1) and right beam (-1)
    for (final side in const [-1.0, 1.0]) {
      final isLeft = side < 0;
      final anchorX = isLeft ? w * 0.06 + swayX : w * 0.94 - swayX;
      final anchorY = -h * 0.10;
      // Left beam sweeps down-right (+43°); right beam mirrors down-left (+137°)
      final beamAngle = isLeft ? 0.78 : math.pi - 0.78;

      canvas.save();
      canvas.translate(anchorX, anchorY);
      canvas.rotate(beamAngle);
      canvas.scale(1.0, scaleY);

      // Broad outer secondary cyan/sky volumetric wash
      _drawEllipticalBeam(
        canvas: canvas,
        center: Offset(diag * 0.44, 0.0),
        rx: diag * 0.62,
        ry: diag * 0.21,
        color: secondaryColor,
        peakAlpha: alpha * 0.52,
        blend: blend,
        blurSigma: diag * 0.055,
      );

      // Secondary offset accent ray (Spotlight New's signature layered shafts)
      _drawEllipticalBeam(
        canvas: canvas,
        center: Offset(diag * 0.40, side * diag * 0.055),
        rx: diag * 0.52,
        ry: diag * 0.085,
        color: secondaryColor,
        peakAlpha: alpha * 0.65,
        blend: blend,
        blurSigma: diag * 0.028,
      );

      // Primary bright white/tinted main volumetric shaft
      _drawEllipticalBeam(
        canvas: canvas,
        center: Offset(diag * 0.36, -side * diag * 0.025),
        rx: diag * 0.50,
        ry: diag * 0.105,
        color: fillColor,
        peakAlpha: alpha * 0.88,
        blend: blend,
        blurSigma: diag * 0.032,
      );

      // Tight specular top core shaft
      _drawEllipticalBeam(
        canvas: canvas,
        center: Offset(diag * 0.22, -side * diag * 0.02),
        rx: diag * 0.30,
        ry: diag * 0.042,
        color: fillColor,
        peakAlpha: (alpha * 1.05).clamp(0.0, 0.92),
        blend: blend,
        blurSigma: diag * 0.015,
      );

      canvas.restore();
    }

    // Subtle soft zenith glow bridging the top edge where both beams converge
    final zenithRadius = math.max(w * 0.48, h * 0.42);
    final zenithPaint = Paint()
      ..blendMode = blend
      ..shader = ui.Gradient.radial(
        Offset(w * 0.5, -h * 0.08),
        zenithRadius,
        [
          Color.lerp(fillColor, secondaryColor, 0.55)!.withValues(
            alpha: alpha * 0.36,
          ),
          secondaryColor.withValues(alpha: alpha * 0.12),
          secondaryColor.withValues(alpha: 0.0),
        ],
        const [0.0, 0.48, 1.0],
      );
    canvas.drawRect(Offset.zero & size, zenithPaint);
  }

  /// Draws an elongated volumetric elliptical light cone using a transformed
  /// radial gradient (zero harsh boundaries on Web/WASM and native Impeller).
  void _drawEllipticalBeam({
    required Canvas canvas,
    required Offset center,
    required double rx,
    required double ry,
    required Color color,
    required double peakAlpha,
    required BlendMode blend,
    required double blurSigma,
  }) {
    if (rx <= 1.0 || ry <= 1.0 || peakAlpha <= 0.001) return;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1.0, ry / rx);

    final paint = Paint()
      ..blendMode = blend
      ..shader = ui.Gradient.radial(
        Offset(-rx * 0.12, 0.0),
        rx,
        [
          color.withValues(alpha: peakAlpha.clamp(0.0, 1.0)),
          color.withValues(alpha: (peakAlpha * 0.52).clamp(0.0, 1.0)),
          color.withValues(alpha: (peakAlpha * 0.14).clamp(0.0, 1.0)),
          color.withValues(alpha: 0.0),
        ],
        const [0.0, 0.36, 0.72, 1.0],
      );

    if (blurSigma > 0.5) {
      paint.maskFilter = MaskFilter.blur(
        BlurStyle.normal,
        blurSigma.clamp(0.5, 48.0),
      );
    }

    canvas.drawCircle(Offset.zero, rx, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AceternitySpotlightPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.dualBeam != dualBeam ||
        oldDelegate.intensity != intensity ||
        oldDelegate.isDarkBackdrop != isDarkBackdrop ||
        oldDelegate.reduceMotion != reduceMotion;
  }
}
