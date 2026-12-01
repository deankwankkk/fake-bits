import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Sci-fi rotating 4-corner reticle crosshair cursor that smoothly tracks the
/// pointer with spring damping and locks/expands with a pulse ring on click,
/// inspired by React Bits Target Cursor.
///
/// Automatically fades out and stops its [Ticker] when the pointer leaves.
class TargetCursor extends StatefulWidget {
  const TargetCursor({
    super.key,
    this.child,
    this.color,
    this.lockColor,
    this.size = 38.0,
    this.expandedSize = 58.0,
    this.cornerLength = 10.0,
    this.strokeWidth = 2.0,
    this.spinDuration = const Duration(seconds: 4),
    this.spinEnabled = true,
    this.showCenterDot = true,
    this.hideSystemCursor = false,
    this.stiffness = 280.0,
    this.damping = 24.0,
  });

  /// Optional subtree wrapped beneath the sci-fi reticle cursor.
  final Widget? child;

  /// Default reticle corner color. Defaults to `BitsTheme.of(context).primary`.
  final Color? color;

  /// Color shift applied while locked/pressed. Defaults to `BitsTheme.of(context).accent`.
  final Color? lockColor;

  /// Resting reticle diameter in logical pixels.
  final double size;

  /// Reticle diameter when locking/expanding on press.
  final double expandedSize;

  /// Length of each L-shaped corner bracket arm.
  final double cornerLength;

  /// Stroke width of the reticle brackets.
  final double strokeWidth;

  /// Duration of one full 360-degree idle spin.
  final Duration spinDuration;

  /// Whether the reticle continuously rotates when unlocked.
  final bool spinEnabled;

  /// Whether to render a crisp center aiming dot and micro cross-ticks.
  final bool showCenterDot;

  /// Whether to hide the native cursor while hovering inside this region.
  final bool hideSystemCursor;

  /// Spring stiffness for pointer tracking.
  final double stiffness;

  /// Spring damping for pointer tracking.
  final double damping;

  @override
  State<TargetCursor> createState() => _TargetCursorState();
}

class _LockPulse {
  _LockPulse({required this.origin, required this.progress});

  final Offset origin;
  double progress;
}

class _TargetCursorState extends State<TargetCursor>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  Offset? _target;
  Offset _position = Offset.zero;
  Offset _velocity = Offset.zero;

  bool _pointerActive = false;
  bool _locked = false;
  double _visibility = 0.0;
  double _lockProgress = 0.0; // 0 = unlocked, 1 = locked
  double _angle = 0.0;
  final List<_LockPulse> _pulses = [];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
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

  void _onEnterOrMove(Offset pos, {bool snap = false}) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final wasHidden = !_pointerActive && _visibility <= 0.01;
    _target = pos;
    _pointerActive = true;

    if (reduceMotion) {
      _position = pos;
      _velocity = Offset.zero;
      _visibility = 1.0;
      setState(() {});
      return;
    }

    if (snap || wasHidden) {
      _position = pos;
      _velocity = Offset.zero;
    }
    _ensureTicking();
  }

  void _onPressDown(Offset pos) {
    _locked = true;
    _onEnterOrMove(pos);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!reduceMotion) {
      _pulses.add(_LockPulse(origin: pos, progress: 0.0));
      _ensureTicking();
    } else {
      _lockProgress = 1.0;
      setState(() {});
    }
  }

  void _onPressUp({required bool isMouse}) {
    _locked = false;
    if (!isMouse) {
      _pointerActive = false;
    }
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _lockProgress = 0.0;
      if (!isMouse) _visibility = 0.0;
      setState(() {});
      return;
    }
    _ensureTicking();
  }

  void _onExit() {
    _pointerActive = false;
    _locked = false;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _visibility = 0.0;
      _lockProgress = 0.0;
      setState(() {});
      return;
    }
    if (_visibility > 0.0 || _pulses.isNotEmpty) {
      _ensureTicking();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 1 / 60.0
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.045);
    _lastElapsed = elapsed;

    // Fade visibility.
    final targetVis = _pointerActive ? 1.0 : 0.0;
    _visibility += (targetVis - _visibility) * (1.0 - math.exp(-12.0 * dt));
    if ((_visibility - targetVis).abs() < 0.004) {
      _visibility = targetVis;
    }

    // Lock / expand spring progress.
    final targetLock = _locked ? 1.0 : 0.0;
    _lockProgress += (targetLock - _lockProgress) * (1.0 - math.exp(-18.0 * dt));
    if ((_lockProgress - targetLock).abs() < 0.004) {
      _lockProgress = targetLock;
    }

    // Spring-damped cursor tracking.
    bool springMoving = false;
    if (_target != null) {
      final disp = _target! - _position;
      final accel = disp * widget.stiffness - _velocity * widget.damping;
      _velocity += accel * dt;
      _position += _velocity * dt;
      springMoving = disp.distanceSquared > 0.1 || _velocity.distanceSquared > 1.0;
    }

    // Spin when active & unlocked, or snap-align to nearest 90° when locked.
    if (_locked) {
      final nearestQuarter = (_angle / (math.pi / 2)).round() * (math.pi / 2);
      _angle += (nearestQuarter - _angle) * (1.0 - math.exp(-18.0 * dt));
    } else if (widget.spinEnabled && _visibility > 0.01) {
      final spinSec = math.max(0.25, widget.spinDuration.inMicroseconds / 1e6);
      _angle = (_angle + (math.pi * 2 / spinSec) * dt) % (math.pi * 2);
    }

    // Advance lock pulses.
    for (int i = _pulses.length - 1; i >= 0; i--) {
      _pulses[i].progress += dt * 2.4;
      if (_pulses[i].progress >= 1.0) {
        _pulses.removeAt(i);
      }
    }

    final shouldContinue = _pointerActive
        ? (widget.spinEnabled ||
            springMoving ||
            _pulses.isNotEmpty ||
            (_visibility - targetVis).abs() > 0.004 ||
            (_lockProgress - targetLock).abs() > 0.004)
        : (_visibility > 0.004 || _pulses.isNotEmpty);

    if (!shouldContinue) {
      _ticker.stop();
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final baseColor = widget.color ?? theme.primary;
    final lockColor = widget.lockColor ?? theme.accent;

    return MouseRegion(
      cursor: widget.hideSystemCursor
          ? SystemMouseCursors.none
          : MouseCursor.defer,
      onEnter: (e) => _onEnterOrMove(e.localPosition, snap: true),
      onHover: (e) => _onEnterOrMove(e.localPosition),
      onExit: (_) => _onExit(),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => _onPressDown(e.localPosition),
        onPointerMove: (e) => _onEnterOrMove(e.localPosition),
        onPointerUp: (e) =>
            _onPressUp(isMouse: e.kind == PointerDeviceKind.mouse),
        onPointerCancel: (_) => _onExit(),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child ?? const SizedBox.expand(),
            if (_visibility > 0.002 || _pulses.isNotEmpty)
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: ClipRect(
                      child: CustomPaint(
                        painter: _TargetCursorPainter(
                          position: _position,
                          angle: _angle,
                          visibility: _visibility,
                          lockProgress: _lockProgress,
                          size: widget.size,
                          expandedSize: widget.expandedSize,
                          cornerLength: widget.cornerLength,
                          strokeWidth: widget.strokeWidth,
                          showCenterDot: widget.showCenterDot,
                          baseColor: baseColor,
                          lockColor: lockColor,
                          pulses: _pulses,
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
  }
}

class _TargetCursorPainter extends CustomPainter {
  const _TargetCursorPainter({
    required this.position,
    required this.angle,
    required this.visibility,
    required this.lockProgress,
    required this.size,
    required this.expandedSize,
    required this.cornerLength,
    required this.strokeWidth,
    required this.showCenterDot,
    required this.baseColor,
    required this.lockColor,
    required this.pulses,
  });

  final Offset position;
  final double angle;
  final double visibility;
  final double lockProgress;
  final double size;
  final double expandedSize;
  final double cornerLength;
  final double strokeWidth;
  final bool showCenterDot;
  final Color baseColor;
  final Color lockColor;
  final List<_LockPulse> pulses;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    // 1. Expanding click-lock shockwave rings.
    for (final pulse in pulses) {
      final t = Curves.easeOutCubic.transform(pulse.progress.clamp(0.0, 1.0));
      final r = (size * 0.45) + (expandedSize * 0.85) * t;
      final alpha = ((1.0 - pulse.progress) * 0.65).clamp(0.0, 1.0);
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * (1.0 - t * 0.5)
        ..color = lockColor.withValues(alpha: alpha);
      canvas.drawCircle(pulse.origin, r, ringPaint);
    }

    if (visibility <= 0.002) return;

    final activeColor = Color.lerp(baseColor, lockColor, lockProgress)!;
    final currentSize = size + (expandedSize - size) * lockProgress;
    final half = currentSize * 0.5;
    final arm = cornerLength * (1.0 + lockProgress * 0.25);

    canvas.save();
    canvas.translate(position.dx, position.dy);

    // Subtle targeting glow.
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * 2.6
      ..strokeCap = StrokeCap.square
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0)
      ..color = activeColor.withValues(alpha: (visibility * 0.42).clamp(0.0, 1.0));

    final cornerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.square
      ..color = activeColor.withValues(alpha: visibility.clamp(0.0, 1.0));

    // Rotating 4-corner brackets.
    canvas.save();
    canvas.rotate(angle);

    final corners = [
      // Top-left
      [Offset(-half, -half + arm), Offset(-half, -half), Offset(-half + arm, -half)],
      // Top-right
      [Offset(half - arm, -half), Offset(half, -half), Offset(half, -half + arm)],
      // Bottom-right
      [Offset(half, half - arm), Offset(half, half), Offset(half - arm, half)],
      // Bottom-left
      [Offset(-half + arm, half), Offset(-half, half), Offset(-half, half - arm)],
    ];

    for (final pts in corners) {
      final path = Path()
        ..moveTo(pts[0].dx, pts[0].dy)
        ..lineTo(pts[1].dx, pts[1].dy)
        ..lineTo(pts[2].dx, pts[2].dy);
      canvas.drawPath(path, glowPaint);
      canvas.drawPath(path, cornerPaint);
    }

    // Subtle inner dashed targeting ring when locked.
    if (lockProgress > 0.05) {
      final innerPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = activeColor.withValues(
          alpha: (visibility * lockProgress * 0.45).clamp(0.0, 1.0),
        );
      canvas.drawCircle(Offset.zero, half * 0.62, innerPaint);
    }

    canvas.restore();

    // Non-rotating precision center dot & micro ticks.
    if (showCenterDot) {
      final dotPaint = Paint()
        ..color = activeColor.withValues(alpha: visibility.clamp(0.0, 1.0));
      canvas.drawCircle(Offset.zero, 2.4 + lockProgress * 0.9, dotPaint);

      final tickPaint = Paint()
        ..strokeWidth = 1.1
        ..color = activeColor.withValues(alpha: (visibility * 0.55).clamp(0.0, 1.0));
      const inner = 5.5;
      const outer = 9.0;
      canvas.drawLine(const Offset(-outer, 0), const Offset(-inner, 0), tickPaint);
      canvas.drawLine(const Offset(inner, 0), const Offset(outer, 0), tickPaint);
      canvas.drawLine(const Offset(0, -outer), const Offset(0, -inner), tickPaint);
      canvas.drawLine(const Offset(0, inner), const Offset(0, outer), tickPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_TargetCursorPainter oldDelegate) => true;
}
