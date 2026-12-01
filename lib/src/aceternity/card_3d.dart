import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Shared 3D hover & perspective state broadcast by [Card3DContainer] to
/// descendant [Card3DBody] and [Card3DItem] widgets.
class _Card3DScope extends InheritedWidget {
  const _Card3DScope({
    required this.isHovered,
    required this.hoverProgress,
    required this.normalizedOffset,
    required this.rotateX,
    required this.rotateY,
    required this.perspectiveEntry,
    required this.sensitivity,
    required super.child,
  });

  final bool isHovered;
  final double hoverProgress;
  final Offset normalizedOffset;
  final double rotateX;
  final double rotateY;
  final double perspectiveEntry;
  final double sensitivity;

  static _Card3DScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_Card3DScope>();
  }

  @override
  bool updateShouldNotify(_Card3DScope oldWidget) {
    return isHovered != oldWidget.isHovered ||
        hoverProgress != oldWidget.hoverProgress ||
        normalizedOffset != oldWidget.normalizedOffset ||
        rotateX != oldWidget.rotateX ||
        rotateY != oldWidget.rotateY ||
        perspectiveEntry != oldWidget.perspectiveEntry ||
        sensitivity != oldWidget.sensitivity;
  }
}

/// Interactive 3D perspective card container inspired by Aceternity UI's
/// 3D Card Effect.
///
/// Tracks pointer position over its bounds and smoothly tilts a child
/// [Card3DBody] while independently elevating nested [Card3DItem] layers along
/// the Z axis.
class Card3DContainer extends StatefulWidget {
  const Card3DContainer({
    super.key,
    required this.child,
    this.perspective = 1000.0,
    this.sensitivity = 18.0,
    this.padding = EdgeInsets.zero,
    this.alignment = Alignment.center,
    this.smoothing = 12.0,
  });

  /// Typically a [Card3DBody] containing layered [Card3DItem] widgets.
  final Widget child;

  /// Perspective depth in logical pixels (e.g. `1000.0`). Values `<= 1.0` are
  /// interpreted directly as the Matrix4 `(3, 2)` perspective entry.
  final double perspective;

  /// Maximum tilt rotation angle in degrees at the card edges.
  final double sensitivity;

  /// Outer padding around the interactive 3D stage.
  final EdgeInsetsGeometry padding;

  /// Alignment of [child] inside the container.
  final AlignmentGeometry alignment;

  /// Exponential damping speed for pointer smoothing (higher = snappier).
  final double smoothing;

  @override
  State<Card3DContainer> createState() => _Card3DContainerState();
}

class _Card3DContainerState extends State<Card3DContainer>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  bool _isHovered = false;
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
  void didUpdateWidget(Card3DContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.perspective != widget.perspective ||
        oldWidget.sensitivity != widget.sensitivity ||
        oldWidget.smoothing != widget.smoothing) {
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

    final rate = widget.smoothing.clamp(2.0, 40.0);
    final alpha = 1.0 - math.exp(-rate * dt);

    final nextOffset = Offset(
      _currentOffset.dx + (_targetOffset.dx - _currentOffset.dx) * alpha,
      _currentOffset.dy + (_targetOffset.dy - _currentOffset.dy) * alpha,
    );
    final nextHover =
        _currentHover + (_targetHover - _currentHover) * alpha;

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
    _isHovered = true;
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
    _isHovered = false;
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

  double get _perspectiveEntry {
    if (widget.perspective <= 0) return 0.001;
    return widget.perspective > 1.0
        ? (1.0 / widget.perspective)
        : widget.perspective;
  }

  @override
  Widget build(BuildContext context) {
    final maxRad = widget.sensitivity * math.pi / 180.0;
    final rotateX = -_currentOffset.dy * maxRad;
    final rotateY = _currentOffset.dx * maxRad;

    return Padding(
      padding: widget.padding,
      child: Align(
        alignment: widget.alignment,
        child: Builder(
          builder: (innerContext) {
            Size currentSize() {
              final renderObject = innerContext.findRenderObject();
              return renderObject is RenderBox ? renderObject.size : Size.zero;
            }

            return MouseRegion(
              onEnter: (e) => _updatePointer(e.localPosition, currentSize()),
              onHover: (e) => _updatePointer(e.localPosition, currentSize()),
              onExit: (_) => _resetPointer(),
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanDown: (d) =>
                    _updatePointer(d.localPosition, currentSize()),
                onPanUpdate: (d) =>
                    _updatePointer(d.localPosition, currentSize()),
                onPanEnd: (_) => _resetPointer(),
                onPanCancel: _resetPointer,
                child: _Card3DScope(
                  isHovered: _isHovered,
                  hoverProgress: _currentHover,
                  normalizedOffset: _currentOffset,
                  rotateX: rotateX,
                  rotateY: rotateY,
                  perspectiveEntry: _perspectiveEntry,
                  sensitivity: widget.sensitivity,
                  child: widget.child,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The tilting 3D surface inside a [Card3DContainer].
class Card3DBody extends StatelessWidget {
  const Card3DBody({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.padding = const EdgeInsets.all(24),
    this.borderRadius = 20.0,
    this.backgroundColor,
    this.borderColor,
    this.decoration,
    this.showGlare = true,
  });

  final Widget child;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final BoxDecoration? decoration;

  /// Whether to render a subtle specular sheen following the cursor on hover.
  final bool showGlare;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final scope = _Card3DScope.maybeOf(context);
    final rotateX = scope?.rotateX ?? 0.0;
    final rotateY = scope?.rotateY ?? 0.0;
    final p = scope?.perspectiveEntry ?? 0.001;
    final hover = scope?.hoverProgress ?? 0.0;
    final offset = scope?.normalizedOffset ?? Offset.zero;

    final matrix = Matrix4.identity()
      ..setEntry(3, 2, p)
      ..rotateX(rotateX)
      ..rotateY(rotateY);

    final radius = BorderRadius.circular(borderRadius);
    final effectiveDecoration = decoration ??
        BoxDecoration(
          color: backgroundColor ?? theme.surface,
          borderRadius: radius,
          border: Border.all(
            color: Color.lerp(
              borderColor ?? theme.border,
              theme.borderStrong,
              hover * 0.7,
            )!,
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: (theme.isDark ? 0.45 : 0.10) + hover * 0.14,
              ),
              blurRadius: 24 + hover * 20,
              offset: Offset(-offset.dx * 12 * hover, 10 + hover * 10),
            ),
          ],
        );

    return Transform(
      alignment: Alignment.center,
      transform: matrix,
      child: Container(
        width: width,
        height: height,
        decoration: effectiveDecoration,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (showGlare && hover > 0.01)
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipRRect(
                    borderRadius: radius,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(offset.dx * 0.85, offset.dy * 0.85),
                          radius: 0.9,
                          colors: [
                            (theme.isDark ? Colors.white : theme.primary)
                                .withValues(
                              alpha: (theme.isDark ? 0.09 : 0.07) * hover,
                            ),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: padding,
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

/// An independently elevated layer inside [Card3DBody].
///
/// Converts [translateZ] into genuine 3D perspective parallax shift, depth
/// scaling, and optional elevation shadow so items visibly float above the
/// card surface as the user hovers.
class Card3DItem extends StatelessWidget {
  const Card3DItem({
    super.key,
    required this.child,
    this.translateX = 0.0,
    this.translateY = 0.0,
    this.translateZ = 0.0,
    this.rotateX = 0.0,
    this.rotateY = 0.0,
    this.rotateZ = 0.0,
    this.elevationShadow = true,
    this.shadowColor,
    this.shadowBorderRadius = 12.0,
  });

  final Widget child;
  final double translateX;
  final double translateY;

  /// Virtual Z lift in logical pixels (e.g. `40.0`, `60.0`, `100.0`).
  final double translateZ;

  /// Additional local X rotation in degrees on hover.
  final double rotateX;

  /// Additional local Y rotation in degrees on hover.
  final double rotateY;

  /// Additional local Z rotation in degrees on hover.
  final double rotateZ;

  /// Whether to cast a soft depth shadow when lifted via [translateZ].
  final bool elevationShadow;

  /// Custom shadow color when [elevationShadow] is enabled.
  final Color? shadowColor;

  /// Corner radius for the subtle elevation shadow.
  final double shadowBorderRadius;

  @override
  Widget build(BuildContext context) {
    final scope = _Card3DScope.maybeOf(context);
    final t = scope?.hoverProgress ?? 0.0;
    final p = scope?.perspectiveEntry ?? 0.001;
    final bodyRotX = scope?.rotateX ?? 0.0;
    final bodyRotY = scope?.rotateY ?? 0.0;

    final activeZ = translateZ * t;
    // Perspective foreshortening: closer to camera => subtly larger scale.
    final denom = (1.0 - activeZ * p).clamp(0.55, 1.5);
    final depthScale = 1.0 / denom;

    // Project Z elevation along the tilted card normal for realistic parallax.
    final parallaxX = -activeZ * math.sin(bodyRotY) * 0.9;
    final parallaxY = activeZ * math.sin(bodyRotX) * 0.9;

    final tx = translateX * t + parallaxX;
    final ty = translateY * t + parallaxY;

    final degToRad = math.pi / 180.0;
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, p)
      ..multiply(Matrix4.translationValues(tx, ty, 0.0))
      ..multiply(Matrix4.diagonal3Values(depthScale, depthScale, 1.0));

    if (rotateX != 0.0) matrix.rotateX(rotateX * degToRad * t);
    if (rotateY != 0.0) matrix.rotateY(rotateY * degToRad * t);
    if (rotateZ != 0.0) matrix.rotateZ(rotateZ * degToRad * t);

    Widget content = child;
    if (elevationShadow && activeZ.abs() > 2.0) {
      final depthRatio = (activeZ.abs() / 100.0).clamp(0.0, 1.0);
      final isDark = BitsTheme.of(context).isDark;
      final baseShadow = shadowColor ?? Colors.black;
      content = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(shadowBorderRadius),
          boxShadow: [
            BoxShadow(
              color: baseShadow.withValues(
                alpha: (isDark ? 0.36 : 0.16) * depthRatio * t,
              ),
              blurRadius: 10.0 + activeZ.abs() * 0.28,
              spreadRadius: -2.0,
              offset: Offset(-parallaxX * 0.35, 4.0 + activeZ.abs() * 0.16),
            ),
          ],
        ),
        child: content,
      );
    }

    return Transform(
      alignment: Alignment.center,
      transform: matrix,
      child: content,
    );
  }
}
