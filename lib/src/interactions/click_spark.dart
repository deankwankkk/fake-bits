import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Wraps any subtree and emits crisp radial spark bursts at every tap/click point,
/// inspired by React Bits Click Spark. Zero ticker overhead when idle.
class ClickSpark extends StatefulWidget {
  const ClickSpark({
    super.key,
    required this.child,
    this.sparkColor = Colors.white,
    this.sparkSize = 10.0,
    this.sparkRadius = 24.0,
    this.sparkCount = 8,
    this.strokeWidth = 2.0,
    this.duration = const Duration(milliseconds: 420),
  });

  final Widget child;
  final Color sparkColor;
  final double sparkSize;
  final double sparkRadius;
  final int sparkCount;
  final double strokeWidth;
  final Duration duration;

  @override
  State<ClickSpark> createState() => _ClickSparkState();
}

class _SparkBurst {
  _SparkBurst({required this.origin, required this.startTime});
  final Offset origin;
  final Duration startTime;
}

class _ClickSparkState extends State<ClickSpark>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final List<_SparkBurst> _bursts = [];
  Duration _now = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      _now = elapsed;
      _bursts.removeWhere((b) => elapsed - b.startTime >= widget.duration);
      if (_bursts.isEmpty) {
        _ticker.stop();
      }
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _spawn(Offset position) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) return;

    if (!_ticker.isActive) {
      _now = Duration.zero;
      _ticker.start();
    }
    _bursts.add(_SparkBurst(origin: position, startTime: _now));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) => _spawn(event.localPosition),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          if (_bursts.isNotEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _ClickSparkPainter(
                    bursts: _bursts,
                    now: _now,
                    duration: widget.duration,
                    color: widget.sparkColor,
                    sparkSize: widget.sparkSize,
                    sparkRadius: widget.sparkRadius,
                    sparkCount: widget.sparkCount,
                    strokeWidth: widget.strokeWidth,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ClickSparkPainter extends CustomPainter {
  const _ClickSparkPainter({
    required this.bursts,
    required this.now,
    required this.duration,
    required this.color,
    required this.sparkSize,
    required this.sparkRadius,
    required this.sparkCount,
    required this.strokeWidth,
  });

  final List<_SparkBurst> bursts;
  final Duration now;
  final Duration duration;
  final Color color;
  final double sparkSize;
  final double sparkRadius;
  final int sparkCount;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    for (final burst in bursts) {
      final raw =
          ((now - burst.startTime).inMicroseconds / duration.inMicroseconds)
              .clamp(0.0, 1.0);
      final eased = Curves.easeOutCubic.transform(raw);
      final distance = eased * sparkRadius;
      final length = sparkSize * (1.0 - eased);
      paint.color = color.withValues(alpha: (1.0 - raw).clamp(0.0, 1.0));

      for (int i = 0; i < sparkCount; i++) {
        final angle = (2 * math.pi * i) / sparkCount;
        final dx = math.cos(angle);
        final dy = math.sin(angle);
        final p1 = burst.origin + Offset(dx * distance, dy * distance);
        final p2 = burst.origin +
            Offset(dx * (distance + length), dy * (distance + length));
        canvas.drawLine(p1, p2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_ClickSparkPainter oldDelegate) => true;
}
