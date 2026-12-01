import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Volumetric 3D-like rotating light beams and undulating metallic ribbons
/// rendered smoothly on Canvas, inspired by React Bits Beams.
class BeamsBackground extends StatefulWidget {
  const BeamsBackground({
    super.key,
    this.child,
    this.beamCount = 12,
    this.lightColor = const Color(0xFFFFFFFF),
    this.accentColor = const Color(0xFF8B5CF6),
    this.beamWidth = 34.0,
    this.speed = 1.0,
    this.rotationDegrees = 28.0,
    this.backgroundColor,
  });

  final Widget? child;
  final int beamCount;
  final Color lightColor;
  final Color accentColor;
  final double beamWidth;
  final double speed;
  final double rotationDegrees;
  final Color? backgroundColor;

  @override
  State<BeamsBackground> createState() => _BeamsBackgroundState();
}

class _BeamsBackgroundState extends State<BeamsBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _time = 0.0;
  Duration? _lastTick;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final dt = _lastTick == null
          ? 1 / 60.0
          : ((elapsed - _lastTick!).inMicroseconds / 1e6).clamp(0.0, 0.05);
      _lastTick = elapsed;
      _time += dt * widget.speed;
      if (mounted) setState(() {});
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final bg = widget.backgroundColor ?? theme.background;

    return ColoredBox(
      color: bg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _BeamsPainter(
                time: reduceMotion ? 1.4 : _time,
                beamCount: widget.beamCount.clamp(2, 32),
                lightColor: widget.lightColor,
                accentColor: widget.accentColor,
                beamWidth: widget.beamWidth,
                rotationRadians: widget.rotationDegrees * math.pi / 180.0,
                backgroundColor: bg,
              ),
            ),
          ),
          if (widget.child != null) widget.child!,
        ],
      ),
    );
  }
}

class _BeamsPainter extends CustomPainter {
  const _BeamsPainter({
    required this.time,
    required this.beamCount,
    required this.lightColor,
    required this.accentColor,
    required this.beamWidth,
    required this.rotationRadians,
    required this.backgroundColor,
  });

  final double time;
  final int beamCount;
  final Color lightColor;
  final Color accentColor;
  final double beamWidth;
  final double rotationRadians;
  final Color backgroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final rect = Offset.zero & size;
    final diag = math.sqrt(size.width * size.width + size.height * size.height);
    final spanX = diag * 1.15;
    final spanY = diag * 1.25;

    canvas.save();
    canvas.clipRect(rect);
    canvas.translate(size.width * 0.5, size.height * 0.5);
    canvas.rotate(rotationRadians);

    // Subtle atmospheric backlight wash
    final backWash = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, -0.15),
        radius: 0.85,
        colors: [
          accentColor.withValues(alpha: 0.22),
          accentColor.withValues(alpha: 0.05),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCenter(center: Offset.zero, width: spanX, height: spanY));
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: spanX, height: spanY),
      backWash,
    );

    final spacing = spanX / (beamCount + 1);
    const segments = 28;
    final segH = spanY / segments;

    for (int i = 0; i < beamCount; i++) {
      final norm = (i + 0.5) / beamCount - 0.5;
      final baseX = -spanX * 0.5 + spacing * (i + 1);
      final phase = i * 0.72 + time * (0.85 + (i % 3) * 0.14);

      // Build twisted 3D-like volumetric ribbon polygon
      final leftPts = <Offset>[];
      final rightPts = <Offset>[];

      double avgFacing = 0.0;
      for (int s = 0; s <= segments; s++) {
        final t = s / segments;
        final y = -spanY * 0.5 + s * segH;

        final sway = math.sin(t * 4.2 + phase) * beamWidth * 0.65 +
            math.cos(t * 2.1 - time * 0.65 + i * 0.9) * beamWidth * 0.35;
        final twist = math.sin(t * 3.1 + phase * 0.85);
        final halfW = beamWidth * (0.28 + 0.52 * (0.5 + 0.5 * twist));

        final cx = baseX + sway;
        leftPts.add(Offset(cx - halfW, y));
        rightPts.add(Offset(cx + halfW, y));
        avgFacing += 0.5 + 0.5 * math.cos(t * 2.4 + phase);
      }
      avgFacing /= (segments + 1);

      final path = Path()..moveTo(leftPts.first.dx, leftPts.first.dy);
      for (int s = 1; s <= segments; s++) {
        path.lineTo(leftPts[s].dx, leftPts[s].dy);
      }
      for (int s = segments; s >= 0; s--) {
        path.lineTo(rightPts[s].dx, rightPts[s].dy);
      }
      path.close();

      final centerWeight = (1.0 - (norm.abs() * 1.45)).clamp(0.2, 1.0);
      final specular = (0.22 + 0.52 * avgFacing) * centerWeight;
      final bandRect = Rect.fromLTRB(
        baseX - beamWidth * 1.6,
        -spanY * 0.5,
        baseX + beamWidth * 1.6,
        spanY * 0.5,
      );

      // Soft outer volumetric glow
      final glowPaint = Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18)
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            accentColor.withValues(alpha: (specular * 0.42).clamp(0.0, 0.55)),
            lightColor.withValues(alpha: (specular * 0.32).clamp(0.0, 0.45)),
            Colors.transparent,
          ],
          stops: const [0.0, 0.32, 0.68, 1.0],
        ).createShader(bandRect);
      canvas.drawPath(path, glowPaint);

      // Metallic specular core beam
      final corePaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            accentColor.withValues(alpha: 0.04),
            accentColor.withValues(alpha: (specular * 0.38).clamp(0.0, 0.6)),
            lightColor.withValues(alpha: (specular * 0.78).clamp(0.0, 0.88)),
            accentColor.withValues(alpha: (specular * 0.32).clamp(0.0, 0.55)),
            Colors.transparent,
          ],
          stops: const [0.0, 0.25, 0.5, 0.78, 1.0],
        ).createShader(bandRect);
      canvas.drawPath(path, corePaint);
    }

    canvas.restore();

    // Smooth radial vignette framing
    final vignette = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.95,
        colors: [
          Colors.transparent,
          backgroundColor.withValues(alpha: 0.45),
          backgroundColor.withValues(alpha: 0.92),
        ],
        stops: const [0.38, 0.78, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, vignette);
  }

  @override
  bool shouldRepaint(_BeamsPainter oldDelegate) {
    return oldDelegate.time != time ||
        oldDelegate.beamCount != beamCount ||
        oldDelegate.lightColor != lightColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.beamWidth != beamWidth ||
        oldDelegate.rotationRadians != rotationRadians ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}
