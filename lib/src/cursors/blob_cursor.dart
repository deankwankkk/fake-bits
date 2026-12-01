import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Shape variant for [BlobCursor] trailing blobs.
enum BlobShape {
  /// Soft circular blobs.
  circle,

  /// Rounded-square blobs that subtly tilt with velocity.
  square,
}

/// Trailing spring-linked organic glowing gooey blobs that follow the cursor,
/// inspired by React Bits Blob Cursor.
///
/// Supports both mouse hover and touch drag, renders soft gooey bridges
/// between consecutive blobs, fades out cleanly when the pointer leaves, and
/// stops its [Ticker] automatically once idle.
class BlobCursor extends StatefulWidget {
  const BlobCursor({
    super.key,
    this.child,
    this.shape = BlobShape.circle,
    this.trailCount = 3,
    this.sizes,
    this.innerSizes,
    this.color,
    this.colors,
    this.innerColor,
    this.shadowColor,
    this.opacity = 0.82,
    this.stiffness = 190.0,
    this.damping = 21.0,
    this.gooeyBlurSigma = 12.0,
    this.showInnerDot = true,
    this.hideSystemCursor = false,
  }) : assert(trailCount > 0, 'trailCount must be greater than 0');

  /// Optional subtree wrapped by the cursor area.
  final Widget? child;

  /// Geometric silhouette for each trailing blob.
  final BlobShape shape;

  /// Number of spring-linked blobs in the trail.
  final int trailCount;

  /// Optional explicit diameters for each blob from front to back.
  final List<double>? sizes;

  /// Optional explicit inner-dot diameters for each blob.
  final List<double>? innerSizes;

  /// Primary blob fill color. Defaults to `BitsTheme.of(context).primary`.
  final Color? color;

  /// Optional per-blob color overrides.
  final List<Color>? colors;

  /// Inner glowing core dot color. Defaults to translucent white.
  final Color? innerColor;

  /// Outer glow color. Defaults to the resolved blob color.
  final Color? shadowColor;

  /// Overall maximum opacity of the blob trail when active.
  final double opacity;

  /// Spring stiffness for the lead blob (trailing blobs soften progressively).
  final double stiffness;

  /// Spring damping for the lead blob.
  final double damping;

  /// Blur sigma used for the organic gooey outer aura.
  final double gooeyBlurSigma;

  /// Whether to render a crisp inner core dot inside each blob.
  final bool showInnerDot;

  /// Whether to hide the native mouse cursor while hovering this region.
  final bool hideSystemCursor;

  @override
  State<BlobCursor> createState() => _BlobCursorState();
}

class _BlobNode {
  _BlobNode(this.position);

  Offset position;
  Offset velocity = Offset.zero;
}

class _BlobCursorState extends State<BlobCursor>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final List<_BlobNode> _nodes = [];
  Duration _lastElapsed = Duration.zero;
  Offset? _target;
  bool _pointerActive = false;
  double _visibility = 0.0;

  @override
  void initState() {
    super.initState();
    _syncNodes();
    _ticker = createTicker(_onTick);
  }

  @override
  void didUpdateWidget(BlobCursor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trailCount != widget.trailCount) {
      _syncNodes();
    }
  }

  void _syncNodes() {
    final anchor =
        _target ?? (_nodes.isNotEmpty ? _nodes.first.position : Offset.zero);
    while (_nodes.length < widget.trailCount) {
      _nodes.add(_BlobNode(anchor));
    }
    if (_nodes.length > widget.trailCount) {
      _nodes.removeRange(widget.trailCount, _nodes.length);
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

  void _updateTarget(Offset position, {bool snapIfHidden = false}) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final wasHidden = !_pointerActive && _visibility <= 0.01;
    _target = position;
    _pointerActive = true;

    if (reduceMotion) {
      for (final node in _nodes) {
        node.position = position;
        node.velocity = Offset.zero;
      }
      _visibility = 1.0;
      setState(() {});
      return;
    }

    if (snapIfHidden || wasHidden) {
      for (final node in _nodes) {
        node.position = position;
        node.velocity = Offset.zero;
      }
    }
    _ensureTicking();
  }

  void _handleExit() {
    _pointerActive = false;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _visibility = 0.0;
      setState(() {});
      return;
    }
    if (_visibility > 0.0) {
      _ensureTicking();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 1 / 60.0
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.04);
    _lastElapsed = elapsed;

    final targetVis = _pointerActive ? 1.0 : 0.0;
    final visSpeed = _pointerActive ? 10.0 : 5.5;
    _visibility += (targetVis - _visibility) * (1.0 - math.exp(-visSpeed * dt));
    if ((_visibility - targetVis).abs() < 0.004) {
      _visibility = targetVis;
    }

    bool anyMoving = (_visibility - targetVis).abs() > 0.004;
    final anchor = _target;

    if (anchor != null) {
      for (int i = 0; i < _nodes.length; i++) {
        final node = _nodes[i];
        final goal = i == 0 ? anchor : _nodes[i - 1].position;
        final factor = math.pow(0.68, i).toDouble();
        final k = (widget.stiffness * factor).clamp(24.0, 600.0);
        final c = (widget.damping * math.pow(0.84, i)).clamp(6.0, 80.0);

        final disp = goal - node.position;
        final accel = disp * k - node.velocity * c;
        node.velocity += accel * dt;
        node.position += node.velocity * dt;

        if (disp.distanceSquared > 0.25 ||
            node.velocity.distanceSquared > 1.0) {
          anyMoving = true;
        }
      }
    }

    if (!_pointerActive && _visibility <= 0.004 && !anyMoving) {
      _visibility = 0.0;
      _ticker.stop();
    } else if (_pointerActive && !anyMoving && _visibility >= 0.996) {
      _visibility = 1.0;
      _ticker.stop();
    }

    if (mounted) setState(() {});
  }

  List<double> _resolveSizes() {
    if (widget.sizes != null && widget.sizes!.isNotEmpty) {
      return List<double>.generate(
        widget.trailCount,
        (i) => widget.sizes![math.min(i, widget.sizes!.length - 1)],
      );
    }
    return List<double>.generate(
      widget.trailCount,
      (i) => 42.0 + i * 22.0,
    );
  }

  List<double> _resolveInnerSizes(List<double> outerSizes) {
    if (widget.innerSizes != null && widget.innerSizes!.isNotEmpty) {
      return List<double>.generate(
        widget.trailCount,
        (i) => widget.innerSizes![math.min(i, widget.innerSizes!.length - 1)],
      );
    }
    return List<double>.generate(
      widget.trailCount,
      (i) => outerSizes[i] * 0.26,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final baseColor = widget.color ?? theme.primary;
    final outerSizes = _resolveSizes();
    final innerSizes = _resolveInnerSizes(outerSizes);
    final resolvedColors = List<Color>.generate(widget.trailCount, (i) {
      if (widget.colors != null && widget.colors!.isNotEmpty) {
        return widget.colors![i % widget.colors!.length];
      }
      if (i == 0) return baseColor;
      final t = i / math.max(1, widget.trailCount - 1);
      return Color.lerp(baseColor, theme.accent, t * 0.45) ?? baseColor;
    });

    return MouseRegion(
      cursor: widget.hideSystemCursor
          ? SystemMouseCursors.none
          : MouseCursor.defer,
      onEnter: (e) => _updateTarget(e.localPosition, snapIfHidden: true),
      onHover: (e) => _updateTarget(e.localPosition),
      onExit: (_) => _handleExit(),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => _updateTarget(e.localPosition),
        onPointerMove: (e) => _updateTarget(e.localPosition),
        onPointerUp: (e) {
          if (e.kind != PointerDeviceKind.mouse) {
            _handleExit();
          }
        },
        onPointerCancel: (_) => _handleExit(),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child ?? const SizedBox.expand(),
            if (_visibility > 0.002)
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: ClipRect(
                      child: CustomPaint(
                        painter: _BlobCursorPainter(
                          nodes: _nodes,
                          shape: widget.shape,
                          sizes: outerSizes,
                          innerSizes: innerSizes,
                          colors: resolvedColors,
                          innerColor: widget.innerColor ??
                              Colors.white.withValues(alpha: 0.85),
                          shadowColor: widget.shadowColor ?? baseColor,
                          opacity: widget.opacity * _visibility,
                          gooeyBlurSigma: widget.gooeyBlurSigma,
                          showInnerDot: widget.showInnerDot,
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

class _BlobCursorPainter extends CustomPainter {
  const _BlobCursorPainter({
    required this.nodes,
    required this.shape,
    required this.sizes,
    required this.innerSizes,
    required this.colors,
    required this.innerColor,
    required this.shadowColor,
    required this.opacity,
    required this.gooeyBlurSigma,
    required this.showInnerDot,
  });

  final List<_BlobNode> nodes;
  final BlobShape shape;
  final List<double> sizes;
  final List<double> innerSizes;
  final List<Color> colors;
  final Color innerColor;
  final Color shadowColor;
  final double opacity;
  final double gooeyBlurSigma;
  final bool showInnerDot;

  @override
  void paint(Canvas canvas, Size size) {
    if (nodes.isEmpty || opacity <= 0.002) return;

    // 1. Soft organic gooey aura + stretched bridges between linked blobs.
    if (gooeyBlurSigma > 0) {
      final glowPaint = Paint()
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, gooeyBlurSigma);

      for (int i = nodes.length - 1; i >= 0; i--) {
        final pos = nodes[i].position;
        final radius = sizes[i] * 0.54;
        final layerFade = 1.0 - (i / (nodes.length + 1.2)) * 0.45;
        glowPaint.color =
            shadowColor.withValues(alpha: (opacity * 0.42 * layerFade).clamp(0.0, 1.0));
        _drawBlobShape(
          canvas,
          pos,
          radius,
          nodes[i].velocity,
          glowPaint,
        );

        // Gooey meniscus bridge when adjacent blobs separate slightly.
        if (i > 0) {
          final prev = nodes[i - 1].position;
          final dist = (prev - pos).distance;
          final maxLink = (sizes[i] + sizes[i - 1]) * 0.72;
          if (dist > 2.0 && dist < maxLink) {
            final bridgeStrength = 1.0 - (dist / maxLink);
            final bridgePaint = Paint()
              ..color = colors[i].withValues(
                alpha: (opacity * 0.55 * bridgeStrength).clamp(0.0, 1.0),
              )
              ..strokeWidth = math.min(sizes[i], sizes[i - 1]) * 0.52 * bridgeStrength
              ..strokeCap = StrokeCap.round
              ..maskFilter = MaskFilter.blur(
                BlurStyle.normal,
                gooeyBlurSigma * 0.65,
              );
            canvas.drawLine(pos, prev, bridgePaint);
          }
        }
      }
    }

    // 2. Main crisp organic blobs painted back-to-front.
    for (int i = nodes.length - 1; i >= 0; i--) {
      final pos = nodes[i].position;
      final radius = sizes[i] * 0.5;
      final layerFade = 1.0 - (i / (nodes.length + 0.8)) * 0.32;
      final blobAlpha = (opacity * layerFade).clamp(0.0, 1.0);
      final blobColor = colors[i];

      final bodyPaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.25),
          radius: 1.05,
          colors: [
            Color.lerp(blobColor, Colors.white, 0.25)!
                .withValues(alpha: blobAlpha),
            blobColor.withValues(alpha: blobAlpha),
            blobColor.withValues(alpha: (blobAlpha * 0.82).clamp(0.0, 1.0)),
          ],
          stops: const [0.0, 0.65, 1.0],
        ).createShader(Rect.fromCircle(center: pos, radius: radius));

      _drawBlobShape(canvas, pos, radius, nodes[i].velocity, bodyPaint);

      if (showInnerDot && innerSizes[i] > 0) {
        final dotRadius = innerSizes[i] * 0.5;
        final dotPaint = Paint()
          ..color = innerColor.withValues(
            alpha: (innerColor.a * opacity * layerFade).clamp(0.0, 1.0),
          );
        _drawBlobShape(canvas, pos, dotRadius, nodes[i].velocity, dotPaint);
      }
    }
  }

  void _drawBlobShape(
    Canvas canvas,
    Offset center,
    double radius,
    Offset velocity,
    Paint paint,
  ) {
    final speed = velocity.distance;
    final stretch = (speed / 1600.0).clamp(0.0, 0.28);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (stretch > 0.01) {
      final angle = math.atan2(velocity.dy, velocity.dx);
      canvas.rotate(angle);
      canvas.scale(1.0 + stretch, 1.0 - stretch * 0.45);
    }

    if (shape == BlobShape.circle) {
      canvas.drawCircle(Offset.zero, radius, paint);
    } else {
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: radius * 2,
        height: radius * 2,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(radius * 0.36)),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BlobCursorPainter oldDelegate) => true;
}
