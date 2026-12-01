import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Architectural web of sweeping cubic-Bezier curved vector paths with
/// luminous multi-stop gradient light pulses gliding continuously along each
/// curve, faithful to Aceternity UI's Background Beams.
class AceternityBackgroundBeams extends StatefulWidget {
  const AceternityBackgroundBeams({
    super.key,
    this.child,
    this.beamCount = 28,
    this.speed = 1.0,
    this.beamColors = const [
      Color(0xFF18CCFC),
      Color(0xFF6344F5),
      Color(0xFFAE48FF),
    ],
    this.trackOpacity = 0.14,
    this.strokeWidth = 1.0,
    this.backgroundColor,
  });

  /// Optional foreground content layered above the beams canvas.
  final Widget? child;

  /// Number of sweeping cubic-Bezier paths in the architectural ribbon web.
  final int beamCount;

  /// Speed multiplier for animated gradient light pulses along the curves.
  final double speed;

  /// Multi-stop gradient colors used for the traveling luminous pulses.
  /// Defaults to Aceternity UI's signature `#18CCFC` -> `#6344F5` -> `#AE48FF`.
  final List<Color> beamColors;

  /// Opacity of the static architectural hairline tracks (`0.0`–`1.0`).
  final double trackOpacity;

  /// Base stroke width for both static tracks and traveling beam pulses.
  final double strokeWidth;

  /// Optional solid backdrop color. Defaults to `Color(0xFF0A0A0C)` in dark
  /// mode or `BitsTheme.of(context).background` in light mode.
  final Color? backgroundColor;

  @override
  State<AceternityBackgroundBeams> createState() =>
      _AceternityBackgroundBeamsState();
}

class _BeamPulseSpec {
  const _BeamPulseSpec({
    required this.durationSeconds,
    required this.delaySeconds,
    required this.pulseFraction,
    required this.brightness,
    required this.secondaryOffset,
    required this.hasSecondaryPulse,
  });

  final double durationSeconds;
  final double delaySeconds;
  final double pulseFraction;
  final double brightness;
  final double secondaryOffset;
  final bool hasSecondaryPulse;
}

class _CachedBeamGeometry {
  Size size = Size.zero;
  int beamCount = -1;
  final List<Path> paths = [];
  final List<ui.PathMetric> metrics = [];
  Path combinedTrackPath = Path();

  void ensureBuilt(Size targetSize, int targetCount) {
    if (size == targetSize && beamCount == targetCount) return;
    size = targetSize;
    beamCount = targetCount;
    paths.clear();
    metrics.clear();

    final combined = Path();
    if (targetSize.isEmpty || targetCount <= 0) {
      combinedTrackPath = combined;
      return;
    }

    // Replicates Aceternity UI's sweeping diagonal cubic-Bezier SVG web
    // (original viewBox 696x316 with nested sweeping diagonal ribbons flowing
    // from upper-left to lower-right, scaled seamlessly to cover any aspect).
    final w = targetSize.width;
    final h = targetSize.height;

    // Normalize coordinates so ribbons sweep edge-to-edge across wide hero
    // banners, square cards, and portrait screens alike.
    final denom = math.max(1, targetCount - 1);

    for (var i = 0; i < targetCount; i++) {
      // Normalized index across the ribbon fan: -0.5 .. +0.5
      final u = i / denom;
      final centered = u - 0.5;

      // Subtle architectural wave undulation across the parallel fan
      final fanSpread = centered * 1.18;
      final archBias = math.sin(u * math.pi) * 0.08;

      // Start well outside top-left / top edge
      final sx = w * (-0.36 + fanSpread * 0.72);
      final sy = h * (-0.42 - fanSpread * 0.34);

      // First cubic control points: sweeping arc bowing down-left then right
      final c1x = w * (-0.28 + fanSpread * 0.68);
      final c1y = h * (0.28 - fanSpread * 0.22 + archBias);

      final c2x = w * (0.04 + fanSpread * 0.62);
      final c2y = h * (0.58 - fanSpread * 0.16);

      // Midpoint inflection along the sweeping diagonal spine
      final mx = w * (0.34 + fanSpread * 0.56);
      final my = h * (0.48 - fanSpread * 0.12 - archBias * 0.5);

      // Second cubic control points: graceful reverse S-sweep toward bottom-right
      final c3x = w * (0.62 + fanSpread * 0.50);
      final c3y = h * (0.38 - fanSpread * 0.10);

      final c4x = w * (0.76 + fanSpread * 0.46);
      final c4y = h * (0.94 - fanSpread * 0.18 + archBias);

      // Exit cleanly past bottom-right
      final ex = w * (1.28 + fanSpread * 0.44);
      final ey = h * (1.36 - fanSpread * 0.24);

      final path = Path()
        ..moveTo(sx, sy)
        ..cubicTo(c1x, c1y, c2x, c2y, mx, my)
        ..cubicTo(c3x, c3y, c4x, c4y, ex, ey);

      paths.add(path);
      combined.addPath(path, Offset.zero);

      final iterator = path.computeMetrics().iterator;
      if (iterator.moveNext()) {
        metrics.add(iterator.current);
      }
    }

    combinedTrackPath = combined;
  }
}

class _AceternityBackgroundBeamsState extends State<AceternityBackgroundBeams>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _timeNotifier = ValueNotifier<double>(0.0);
  final _CachedBeamGeometry _geometryCache = _CachedBeamGeometry();
  final List<_BeamPulseSpec> _pulseSpecs = [];
  Duration? _lastTick;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _syncPulseSpecs(widget.beamCount.clamp(1, 80));
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextReduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (nextReduce != _reduceMotion) {
      _reduceMotion = nextReduce;
      if (_reduceMotion) {
        _timeNotifier.value = 6.4;
      }
    }
  }

  @override
  void didUpdateWidget(covariant AceternityBackgroundBeams oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextCount = widget.beamCount.clamp(1, 80);
    if (nextCount != _pulseSpecs.length) {
      _syncPulseSpecs(nextCount);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _timeNotifier.dispose();
    super.dispose();
  }

  void _syncPulseSpecs(int count) {
    // Deterministic seeded RNG so adding/removing beams stays smooth and stable
    final rng = math.Random(242278);
    _pulseSpecs.clear();
    for (var i = 0; i < count; i++) {
      final duration = 5.2 + rng.nextDouble() * 6.8;
      final delay = rng.nextDouble() * 8.5;
      final pulseFraction = 0.11 + rng.nextDouble() * 0.14;
      final brightness = 0.72 + rng.nextDouble() * 0.28;
      final hasSecondary = i % 3 == 0;
      final secondaryOffset = 0.42 + rng.nextDouble() * 0.16;
      _pulseSpecs.add(
        _BeamPulseSpec(
          durationSeconds: duration,
          delaySeconds: delay,
          pulseFraction: pulseFraction,
          brightness: brightness,
          secondaryOffset: secondaryOffset,
          hasSecondaryPulse: hasSecondary,
        ),
      );
    }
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
    final speed = widget.speed.clamp(0.0, 8.0);
    if (speed > 0.0) {
      _timeNotifier.value += dt * speed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final resolvedBg =
        widget.backgroundColor ??
        (theme.isDark ? const Color(0xFF0A0A0C) : theme.background);
    final isDarkBackdrop =
        ThemeData.estimateBrightnessForColor(resolvedBg) == Brightness.dark;

    final effectiveColors = widget.beamColors.isNotEmpty
        ? widget.beamColors
        : const [Color(0xFF18CCFC), Color(0xFF6344F5), Color(0xFFAE48FF)];

    return ColoredBox(
      color: resolvedBg,
      child: ClipRect(
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _BackgroundBeamsPainter(
                    timeNotifier: _timeNotifier,
                    geometryCache: _geometryCache,
                    pulseSpecs: _pulseSpecs,
                    beamCount: widget.beamCount.clamp(1, 80),
                    beamColors: effectiveColors,
                    trackOpacity: widget.trackOpacity.clamp(0.0, 1.0),
                    strokeWidth: widget.strokeWidth.clamp(0.25, 6.0),
                    isDarkBackdrop: isDarkBackdrop,
                    backdropColor: resolvedBg,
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

class _BackgroundBeamsPainter extends CustomPainter {
  _BackgroundBeamsPainter({
    required this.timeNotifier,
    required this.geometryCache,
    required this.pulseSpecs,
    required this.beamCount,
    required this.beamColors,
    required this.trackOpacity,
    required this.strokeWidth,
    required this.isDarkBackdrop,
    required this.backdropColor,
  }) : super(repaint: timeNotifier);

  final ValueNotifier<double> timeNotifier;
  final _CachedBeamGeometry geometryCache;
  final List<_BeamPulseSpec> pulseSpecs;
  final int beamCount;
  final List<Color> beamColors;
  final double trackOpacity;
  final double strokeWidth;
  final bool isDarkBackdrop;
  final Color backdropColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    geometryCache.ensureBuilt(size, beamCount);
    final metrics = geometryCache.metrics;
    if (metrics.isEmpty) return;

    final center = Offset(size.width * 0.5, size.height * 0.5);
    final maxRadius = math.max(size.width, size.height) * 0.72;

    // 1. Static architectural hairline tracks with subtle radial fade-out
    if (trackOpacity > 0.001) {
      final trackBase = isDarkBackdrop
          ? const Color(0xFF94A3B8)
          : const Color(0xFF475569);
      final trackPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 0.75
        ..strokeCap = StrokeCap.round
        ..shader = ui.Gradient.radial(
          center,
          maxRadius,
          [
            trackBase.withValues(alpha: trackOpacity),
            trackBase.withValues(alpha: trackOpacity * 0.55),
            trackBase.withValues(alpha: 0.0),
          ],
          const [0.0, 0.58, 1.0],
        );

      canvas.drawPath(geometryCache.combinedTrackPath, trackPaint);
    }

    // 2. Animated multi-stop gradient light pulses gliding along each PathMetric
    final t = timeNotifier.value;
    final corePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * 1.15
      ..strokeCap = StrokeCap.round;

    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * 3.8
      ..strokeCap = StrokeCap.round
      ..blendMode = isDarkBackdrop ? BlendMode.plus : BlendMode.srcOver;

    final count = math.min(metrics.length, pulseSpecs.length);
    for (var i = 0; i < count; i++) {
      final metric = metrics[i];
      final spec = pulseSpecs[i];
      final length = metric.length;
      if (length <= 1.0) continue;

      final cycle = spec.durationSeconds;
      final phase = ((t + spec.delaySeconds) % cycle) / cycle;

      _drawBeamPulse(
        canvas: canvas,
        metric: metric,
        totalLength: length,
        phase: phase,
        pulseFraction: spec.pulseFraction,
        brightness: spec.brightness,
        corePaint: corePaint,
        glowPaint: glowPaint,
      );

      if (spec.hasSecondaryPulse) {
        final phase2 = (phase + spec.secondaryOffset) % 1.0;
        _drawBeamPulse(
          canvas: canvas,
          metric: metric,
          totalLength: length,
          phase: phase2,
          pulseFraction: spec.pulseFraction * 0.78,
          brightness: spec.brightness * 0.72,
          corePaint: corePaint,
          glowPaint: glowPaint,
        );
      }
    }

    // 3. Soft vignette mask so the curved beams dissolve organically into edges
    final vignettePaint = Paint()
      ..shader = ui.Gradient.radial(
        center,
        math.max(size.width, size.height) * 0.78,
        [
          backdropColor.withValues(alpha: 0.0),
          backdropColor.withValues(alpha: 0.0),
          backdropColor.withValues(alpha: 0.65),
        ],
        const [0.0, 0.68, 1.0],
      );
    canvas.drawRect(Offset.zero & size, vignettePaint);
  }

  void _drawBeamPulse({
    required Canvas canvas,
    required ui.PathMetric metric,
    required double totalLength,
    required double phase,
    required double pulseFraction,
    required double brightness,
    required Paint corePaint,
    required Paint glowPaint,
  }) {
    // Allow pulse to smoothly enter from before 0 and exit past 1
    final travelSpan = 1.0 + pulseFraction;
    final headNorm = phase * travelSpan;
    final tailNorm = headNorm - pulseFraction;

    final clampedStart = tailNorm.clamp(0.0, 1.0) * totalLength;
    final clampedEnd = headNorm.clamp(0.0, 1.0) * totalLength;
    if (clampedEnd - clampedStart < 2.0) return;

    final segment = metric.extractPath(clampedStart, clampedEnd);
    final tailTangent = metric.getTangentForOffset(clampedStart);
    final headTangent = metric.getTangentForOffset(clampedEnd);
    if (tailTangent == null || headTangent == null) return;

    final p0 = tailTangent.position;
    final p1 = headTangent.position;
    if ((p1 - p0).distanceSquared < 1.0) return;

    // Fade softly near entry/exit extremes
    final edgeFade = (math.sin(phase * math.pi)).clamp(0.0, 1.0);
    final alphaScale = (brightness * (0.35 + 0.65 * edgeFade)).clamp(0.0, 1.0);

    final cStart = beamColors.first;
    final cMid = beamColors[beamColors.length ~/ 2];
    final cEnd = beamColors.last;

    // Soft outer electric glow along the exact curve segment
    glowPaint.shader = ui.Gradient.linear(
      p0,
      p1,
      [
        cEnd.withValues(alpha: 0.0),
        cEnd.withValues(alpha: 0.14 * alphaScale),
        cMid.withValues(alpha: 0.22 * alphaScale),
        cStart.withValues(alpha: 0.18 * alphaScale),
        cStart.withValues(alpha: 0.0),
      ],
      const [0.0, 0.24, 0.56, 0.86, 1.0],
    );
    canvas.drawPath(segment, glowPaint);

    // Crisp Aceternity multi-stop gradient filament:
    // transparent -> #AE48FF (tail) -> #6344F5 (mid) -> #18CCFC (head) -> transparent
    corePaint.shader = ui.Gradient.linear(
      p0,
      p1,
      [
        cEnd.withValues(alpha: 0.0),
        cEnd.withValues(alpha: 0.82 * alphaScale),
        cMid.withValues(alpha: 0.96 * alphaScale),
        cStart.withValues(alpha: 1.0 * alphaScale),
        cStart.withValues(alpha: 0.0),
      ],
      const [0.0, 0.22, 0.56, 0.88, 1.0],
    );
    canvas.drawPath(segment, corePaint);
  }

  @override
  bool shouldRepaint(covariant _BackgroundBeamsPainter oldDelegate) {
    return oldDelegate.beamCount != beamCount ||
        oldDelegate.beamColors != beamColors ||
        oldDelegate.trackOpacity != trackOpacity ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.isDarkBackdrop != isDarkBackdrop ||
        oldDelegate.backdropColor != backdropColor;
  }
}
