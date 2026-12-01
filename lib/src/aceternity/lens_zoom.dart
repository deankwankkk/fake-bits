import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Interactive circular magnifying glass lens inspired by Aceternity UI's Lens.
///
/// Wraps any [child] widget and renders a crisp vector-resolution magnified
/// circular lens centered precisely under the pointer (or at [staticPosition])
/// complete with glass rim specular reflection and realistic elevation shadow.
class LensZoom extends StatefulWidget {
  const LensZoom({
    super.key,
    required this.child,
    this.lensSize = 180.0,
    this.zoomFactor = 2.0,
    this.borderColor,
    this.borderWidth = 2.0,
    this.staticPosition,
    this.isStatic = false,
    this.borderRadius = 16.0,
    this.enableLens = true,
  });

  /// Any Flutter widget subtree to inspect under magnification.
  final Widget child;

  /// Diameter of the circular magnifying lens in logical pixels.
  final double lensSize;

  /// Magnification multiplier inside the lens (e.g. `1.5` to `3.5`).
  final double zoomFactor;

  /// Optional lens rim border color override.
  final Color? borderColor;

  /// Lens rim border thickness.
  final double borderWidth;

  /// Optional fixed position (in local logical pixels) when pinning the lens.
  /// Providing a non-null [staticPosition] automatically displays the lens
  /// even without pointer hover.
  final Offset? staticPosition;

  /// When true (and [staticPosition] is null), pins the lens at the center.
  final bool isStatic;

  /// Corner radius clipping the host container.
  final double borderRadius;

  /// Master toggle to enable or disable magnification.
  final bool enableLens;

  @override
  State<LensZoom> createState() => _LensZoomState();
}

class _LensZoomState extends State<LensZoom>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  bool _isHovered = false;
  Offset _targetPos = Offset.zero;
  Offset _currentPos = Offset.zero;
  double _visibility = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    if (_shouldBeVisibleStatic) {
      _visibility = 1.0;
    }
  }

  bool get _shouldBeVisibleStatic =>
      widget.enableLens && (widget.isStatic || widget.staticPosition != null);

  @override
  void didUpdateWidget(LensZoom oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isStatic != widget.isStatic ||
        oldWidget.staticPosition != widget.staticPosition ||
        oldWidget.enableLens != widget.enableLens ||
        oldWidget.lensSize != widget.lensSize ||
        oldWidget.zoomFactor != widget.zoomFactor) {
      _ensureTicking();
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

    final targetVis =
        widget.enableLens && (_isHovered || _shouldBeVisibleStatic) ? 1.0 : 0.0;
    final posAlpha = 1.0 - math.exp(-22.0 * dt);
    final visAlpha = 1.0 - math.exp(-14.0 * dt);

    final nextPos = Offset(
      _currentPos.dx + (_targetPos.dx - _currentPos.dx) * posAlpha,
      _currentPos.dy + (_targetPos.dy - _currentPos.dy) * posAlpha,
    );
    final nextVis = _visibility + (targetVis - _visibility) * visAlpha;

    final settled = (nextPos - _targetPos).distance < 0.2 &&
        (nextVis - targetVis).abs() < 0.002;

    setState(() {
      if (settled) {
        _currentPos = _targetPos;
        _visibility = targetVis;
      } else {
        _currentPos = nextPos;
        _visibility = nextVis;
      }
    });

    if (settled) {
      _ticker.stop();
    }
  }

  void _onPointer(Offset localPosition) {
    if (!widget.enableLens) return;
    if (!_isHovered && !_shouldBeVisibleStatic) {
      _currentPos = localPosition;
    }
    _isHovered = true;
    _targetPos = localPosition;
    _ensureTicking();
  }

  void _onExit() {
    _isHovered = false;
    _ensureTicking();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final rimColor = widget.borderColor ??
        (theme.isDark
            ? Colors.white.withValues(alpha: 0.32)
            : theme.foreground.withValues(alpha: 0.25));
    final radius = BorderRadius.circular(widget.borderRadius);

    return ClipRRect(
      borderRadius: radius,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final hasBoundedSize =
              constraints.maxWidth.isFinite && constraints.maxHeight.isFinite;

          return _LensHost(
            child: widget.child,
            onSizedBuild: (size) {
              final effectiveSize = hasBoundedSize
                  ? Size(constraints.maxWidth, constraints.maxHeight)
                  : size;
              final center = Offset(
                effectiveSize.width / 2,
                effectiveSize.height / 2,
              );

              final activePos = _isHovered
                  ? _currentPos
                  : (widget.staticPosition ?? center);
              final clampedPos = Offset(
                activePos.dx.clamp(0.0, math.max(0.0, effectiveSize.width)),
                activePos.dy.clamp(0.0, math.max(0.0, effectiveSize.height)),
              );

              final lensDiameter = widget.lensSize.clamp(48.0, 420.0);
              final lensRadius = lensDiameter / 2.0;
              final zoom = widget.zoomFactor.clamp(1.0, 6.0);
              final popScale = 0.82 + 0.18 * _visibility;

              // Map child point `clampedPos` to the exact center of the lens.
              final lensMatrix = Matrix4.translationValues(
                lensRadius - clampedPos.dx * zoom,
                lensRadius - clampedPos.dy * zoom,
                0.0,
              )..multiply(Matrix4.diagonal3Values(zoom, zoom, 1.0));

              return MouseRegion(
                cursor: widget.enableLens
                    ? SystemMouseCursors.none
                    : SystemMouseCursors.basic,
                onEnter: (e) => _onPointer(e.localPosition),
                onHover: (e) => _onPointer(e.localPosition),
                onExit: (_) => _onExit(),
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onPanDown: (d) => _onPointer(d.localPosition),
                  onPanUpdate: (d) => _onPointer(d.localPosition),
                  onPanEnd: (_) => _onExit(),
                  onPanCancel: _onExit,
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      widget.child,
                      if (_visibility > 0.01 &&
                          effectiveSize.width > 0 &&
                          effectiveSize.height > 0)
                        Positioned(
                          left: clampedPos.dx - lensRadius,
                          top: clampedPos.dy - lensRadius,
                          width: lensDiameter,
                          height: lensDiameter,
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: _visibility.clamp(0.0, 1.0),
                              child: Transform.scale(
                                scale: popScale,
                                child: Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            Colors.black.withValues(alpha: 0.36),
                                        blurRadius: 24,
                                        spreadRadius: 2,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child: ClipOval(
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        // Magnified vector-crisp copy of child.
                                        OverflowBox(
                                          alignment: Alignment.topLeft,
                                          minWidth: effectiveSize.width,
                                          maxWidth: effectiveSize.width,
                                          minHeight: effectiveSize.height,
                                          maxHeight: effectiveSize.height,
                                          child: Transform(
                                            alignment: Alignment.topLeft,
                                            transform: lensMatrix,
                                            child: SizedBox(
                                              width: effectiveSize.width,
                                              height: effectiveSize.height,
                                              child: widget.child,
                                            ),
                                          ),
                                        ),

                                        // Subtle glass curvature sheen & rim border.
                                        CustomPaint(
                                          painter: _LensRimReflectionPainter(
                                            borderColor: rimColor,
                                            borderWidth: widget.borderWidth,
                                          ),
                                        ),
                                      ],
                                    ),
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
            },
          );
        },
      ),
    );
  }
}

/// Measures unconstrained child dimensions once laid out so [LensZoom] works
/// cleanly whether placed inside bounded or intrinsic-sized layouts.
class _LensHost extends StatefulWidget {
  const _LensHost({
    required this.child,
    required this.onSizedBuild,
  });

  final Widget child;
  final Widget Function(Size size) onSizedBuild;

  @override
  State<_LensHost> createState() => _LensHostState();
}

class _LensHostState extends State<_LensHost> {
  final GlobalKey _key = GlobalKey();
  Size _measuredSize = Size.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void didUpdateWidget(_LensHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  void _measure() {
    if (!mounted) return;
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize && box.size != _measuredSize) {
      setState(() => _measuredSize = box.size);
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: _key,
      child: widget.onSizedBuild(_measuredSize),
    );
  }
}

class _LensRimReflectionPainter extends CustomPainter {
  const _LensRimReflectionPainter({
    required this.borderColor,
    required this.borderWidth,
  });

  final Color borderColor;
  final double borderWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2;
    final rect = Offset.zero & size;

    // Subtle glass inner vignette & top-left specular crescent.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          radius: 1.0,
          colors: [
            Colors.white.withValues(alpha: 0.16),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.18),
          ],
          stops: const [0.0, 0.58, 1.0],
        ).createShader(rect),
    );

    // Crisp specular arc along the top-left lens rim.
    final arcPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - borderWidth - 2.0),
      -math.pi * 0.85,
      math.pi * 0.42,
      false,
      arcPaint,
    );

    // Outer metallic/glass rim stroke.
    canvas.drawCircle(
      center,
      radius - borderWidth / 2,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  bool shouldRepaint(_LensRimReflectionPainter oldDelegate) {
    return oldDelegate.borderColor != borderColor ||
        oldDelegate.borderWidth != borderWidth;
  }
}
