import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Animated tactile film-grain / TV static overlay (`CustomPainter`) with
/// configurable opacity, refresh cadence, and grain density, inspired by
/// React Bits Noise.
///
/// Uses fast xorshift32 noise bucketed into batched `drawRawPoints` calls for
/// minimal CPU overhead, throttles updates to [refreshInterval], and freezes
/// on a single subtle static grain frame when reduced motion is enabled.
class NoiseOverlay extends StatefulWidget {
  const NoiseOverlay({
    super.key,
    this.child,
    this.opacity = 0.08,
    this.refreshInterval = const Duration(milliseconds: 80),
    this.grainSize = 2.0,
    this.density = 0.32,
    this.monochrome = true,
    this.color,
    this.blendMode = BlendMode.srcOver,
    this.animate = true,
  })  : assert(opacity >= 0.0 && opacity <= 1.0),
        assert(grainSize >= 1.0),
        assert(density > 0.0 && density <= 1.0);

  /// Optional subtree rendered underneath the tactile film-grain overlay.
  final Widget? child;

  /// Overall opacity of the film-grain layer (`0.0..1.0`).
  final double opacity;

  /// Time between consecutive grain frames (defaults to ~12.5 fps cinema grain).
  final Duration refreshInterval;

  /// Size of each grain particle in logical pixels.
  final double grainSize;

  /// Fraction of sampled grid points populated with visible grain (`0.05..1.0`).
  final double density;

  /// When `true`, renders monochrome luminance grain; when `false`, adds subtle
  /// RGB chromatic static speckles.
  final bool monochrome;

  /// Optional tint color for monochrome grain particles.
  final Color? color;

  /// Blend mode used to composite the noise layer.
  final BlendMode blendMode;

  /// Whether the grain continuously animates at [refreshInterval].
  final bool animate;

  @override
  State<NoiseOverlay> createState() => _NoiseOverlayState();
}

class _NoiseOverlayState extends State<NoiseOverlay>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastStep = Duration.zero;
  int _seed = 0x51A7E123;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(NoiseOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTicker();
  }

  void _syncTicker() {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final shouldRun = widget.animate && !reduceMotion && widget.opacity > 0.0;
    if (shouldRun && !_ticker.isActive) {
      _lastStep = Duration.zero;
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    if (elapsed - _lastStep >= widget.refreshInterval) {
      _lastStep = elapsed;
      _seed = (_seed * 1664525 + 1013904223) & 0x7FFFFFFF;
      if (_seed == 0) _seed = 0x13579BDF;
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final overlay = Positioned.fill(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: ClipRect(
            child: CustomPaint(
              painter: _NoisePainter(
                seed: _seed,
                opacity: widget.opacity,
                grainSize: widget.grainSize,
                density: widget.density,
                monochrome: widget.monochrome,
                tintColor: widget.color,
                blendMode: widget.blendMode,
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.child == null) {
      return Stack(
        fit: StackFit.expand,
        children: [overlay],
      );
    }

    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child!,
        overlay,
      ],
    );
  }
}

class _NoisePainter extends CustomPainter {
  const _NoisePainter({
    required this.seed,
    required this.opacity,
    required this.grainSize,
    required this.density,
    required this.monochrome,
    required this.tintColor,
    required this.blendMode,
  });

  final int seed;
  final double opacity;
  final double grainSize;
  final double density;
  final bool monochrome;
  final Color? tintColor;
  final BlendMode blendMode;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0.001 || size.isEmpty) return;

    // Cap sample budget so huge viewports stay locked at smooth frame rates.
    final area = size.width * size.height;
    final cellArea = grainSize * grainSize;
    final rawSamples = ((area / math.max(1.0, cellArea)) * density * 0.28).round();
    final sampleCount = rawSamples.clamp(120, 6800);

    // 4 luminance/color buckets for batched drawRawPoints rendering.
    const bucketCount = 4;
    final perBucketMax = (sampleCount ~/ bucketCount) + 64;
    final buffers = List<Float32List>.generate(
      bucketCount,
      (_) => Float32List(perBucketMax * 2),
    );
    final counts = List<int>.filled(bucketCount, 0);

    int state = seed ^ (size.width.toInt() << 12) ^ size.height.toInt();
    if (state == 0) state = 0x6C8E9CF5;

    final w = size.width;
    final h = size.height;

    for (int i = 0; i < sampleCount; i++) {
      // Fast xorshift32 PRNG.
      state ^= (state << 13) & 0xFFFFFFFF;
      state ^= (state >> 17) & 0xFFFFFFFF;
      state ^= (state << 5) & 0xFFFFFFFF;
      final rx = (state & 0xFFFF) / 65535.0;
      final ry = ((state >> 16) & 0x7FFF) / 32767.0;
      final bucket = (state >> 29) & 0x3;

      final idx = counts[bucket];
      if (idx < perBucketMax) {
        final buf = buffers[bucket];
        buf[idx * 2] = rx * w;
        buf[idx * 2 + 1] = ry * h;
        counts[bucket] = idx + 1;
      }
    }

    final bucketColors = monochrome
        ? <Color>[
            (tintColor ?? Colors.white).withValues(alpha: opacity),
            (tintColor ?? Colors.white).withValues(alpha: opacity * 0.55),
            Colors.black.withValues(alpha: opacity * 0.85),
            Colors.black.withValues(alpha: opacity * 0.45),
          ]
        : <Color>[
            const Color(0xFFFF4D6D).withValues(alpha: opacity * 0.9),
            const Color(0xFF38BDF8).withValues(alpha: opacity * 0.9),
            const Color(0xFF4ADE80).withValues(alpha: opacity * 0.85),
            Colors.white.withValues(alpha: opacity),
          ];

    final paint = Paint()
      ..strokeWidth = grainSize
      ..strokeCap = StrokeCap.square
      ..blendMode = blendMode;

    for (int b = 0; b < bucketCount; b++) {
      final count = counts[b];
      if (count == 0) continue;
      paint.color = bucketColors[b];
      canvas.drawRawPoints(
        ui.PointMode.points,
        Float32List.sublistView(buffers[b], 0, count * 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_NoisePainter oldDelegate) =>
      oldDelegate.seed != seed ||
      oldDelegate.opacity != opacity ||
      oldDelegate.grainSize != grainSize ||
      oldDelegate.density != density ||
      oldDelegate.monochrome != monochrome ||
      oldDelegate.tintColor != tintColor ||
      oldDelegate.blendMode != blendMode;
}
