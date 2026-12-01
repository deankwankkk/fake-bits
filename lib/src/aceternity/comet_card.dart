import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Deep 3D perspective tilt card with glossy diagonal glass glare and cursor-
/// tracking perimeter shimmer, inspired by Aceternity UI's Comet Card
/// (Perplexity Comet).
class CometCard extends StatefulWidget {
  const CometCard({
    super.key,
    required this.child,
    this.rotateDepth = 17.5,
    this.translateDepth = 20.0,
    this.glareOpacity = 0.4,
    this.borderRadius = 18.0,
    this.width,
    this.height,
    this.backgroundColor,
    this.onTap,
  });

  /// Inner card content.
  final Widget child;

  /// Maximum 3D tilt angle in degrees along X and Y axes (default `17.5`).
  final double rotateDepth;

  /// Maximum lateral 3D translation in logical pixels toward the pointer
  /// (default `20.0`).
  final double translateDepth;

  /// Peak opacity (`0.0..1.0`) of the cursor-following glossy diagonal glass
  /// glare sweep (default `0.4`).
  final double glareOpacity;

  /// Corner radius of the card (default `18.0`).
  final double borderRadius;

  /// Optional fixed width.
  final double? width;

  /// Optional fixed height.
  final double? height;

  /// Optional card background color override. Defaults to theme surface.
  final Color? backgroundColor;

  /// Optional tap handler.
  final VoidCallback? onTap;

  @override
  State<CometCard> createState() => _CometCardState();
}

class _CometCardState extends State<CometCard>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  Offset _targetNorm = Offset.zero; // -1..1
  Offset _currentNorm = Offset.zero;
  double _targetHover = 0.0;
  double _currentHover = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void didUpdateWidget(CometCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rotateDepth != widget.rotateDepth ||
        oldWidget.translateDepth != widget.translateDepth ||
        oldWidget.glareOpacity != widget.glareOpacity ||
        oldWidget.borderRadius != widget.borderRadius ||
        oldWidget.backgroundColor != widget.backgroundColor) {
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

    // Silky Perplexity Comet spring-like exponential damping
    final alpha = 1.0 - math.exp(-10.5 * dt);
    final nextNorm = Offset(
      _currentNorm.dx + (_targetNorm.dx - _currentNorm.dx) * alpha,
      _currentNorm.dy + (_targetNorm.dy - _currentNorm.dy) * alpha,
    );
    final nextHover = _currentHover + (_targetHover - _currentHover) * alpha;

    final settled = (nextNorm - _targetNorm).distance < 0.0005 &&
        (nextHover - _targetHover).abs() < 0.0005;

    setState(() {
      if (settled) {
        _currentNorm = _targetNorm;
        _currentHover = _targetHover;
      } else {
        _currentNorm = nextNorm;
        _currentHover = nextHover;
      }
    });

    if (settled) {
      _ticker.stop();
    }
  }

  void _handlePointer(Offset localPosition, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final nx = ((localPosition.dx / size.width) * 2.0 - 1.0).clamp(-1.0, 1.0);
    final ny = ((localPosition.dy / size.height) * 2.0 - 1.0).clamp(-1.0, 1.0);
    _targetNorm = Offset(nx, ny);
    _targetHover = 1.0;
    _ensureTicking();
  }

  void _handleExit() {
    _targetNorm = Offset.zero;
    _targetHover = 0.0;
    _ensureTicking();
  }

  @override
  Widget build(BuildContext context) {
    final bits = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final hover = disableAnimations ? 0.0 : _currentHover;
    final norm = disableAnimations ? Offset.zero : _currentNorm;

    final rotXRad = (-norm.dy * widget.rotateDepth * hover) * math.pi / 180.0;
    final rotYRad = (norm.dx * widget.rotateDepth * hover) * math.pi / 180.0;
    final tx = norm.dx * widget.translateDepth * hover;
    final ty = norm.dy * widget.translateDepth * hover;
    final scale = 1.0 + 0.035 * hover;

    final transform = Matrix4.identity()
      ..setEntry(3, 2, 0.00115)
      ..translateByDouble(tx, ty, 0.0, 1.0)
      ..rotateX(rotXRad)
      ..rotateY(rotYRad)
      ..scaleByDouble(scale, scale, 1.0, 1.0);

    final bg = widget.backgroundColor ??
        (bits.isDark ? const Color(0xFF141519) : bits.surface);
    final clampedGlare = widget.glareOpacity.clamp(0.0, 1.0);

    Widget content = LayoutBuilder(
      builder: (context, constraints) {
        final fallbackW = widget.width ?? 300.0;
        final fallbackH = widget.height ?? 360.0;
        final size = Size(
          constraints.maxWidth.isFinite ? constraints.maxWidth : fallbackW,
          constraints.maxHeight.isFinite ? constraints.maxHeight : fallbackH,
        );

        return MouseRegion(
          cursor: widget.onTap != null
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onEnter: (e) => _handlePointer(e.localPosition, size),
          onHover: (e) => _handlePointer(e.localPosition, size),
          onExit: (_) => _handleExit(),
          child: GestureDetector(
            onTap: widget.onTap,
            child: Transform(
              alignment: Alignment.center,
              transform: transform,
              child: Container(
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  boxShadow: [
                    // Deep directional elevation shadow opposite tilt
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: (bits.isDark ? 0.48 : 0.16) + hover * 0.18,
                      ),
                      blurRadius: 24.0 + hover * 26.0,
                      spreadRadius: -6.0,
                      offset: Offset(
                        -norm.dx * 16.0 * hover,
                        16.0 - norm.dy * 12.0 * hover,
                      ),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: bits.isDark ? 0.25 : 0.07,
                      ),
                      blurRadius: 8.0,
                      offset: const Offset(0, 4.0),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  child: Stack(
                    fit: StackFit.passthrough,
                    children: [
                      widget.child,

                      // Glossy diagonal glass glare sweep + elevated border shimmer
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _CometGlareAndBorderPainter(
                              normalized: norm,
                              hover: hover,
                              glareOpacity: clampedGlare,
                              borderRadius: widget.borderRadius,
                              isDark: bits.isDark,
                              accentColor: bits.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    if (widget.width != null || widget.height != null) {
      content = SizedBox(
        width: widget.width,
        height: widget.height,
        child: content,
      );
    }

    return content;
  }
}

class _CometGlareAndBorderPainter extends CustomPainter {
  const _CometGlareAndBorderPainter({
    required this.normalized,
    required this.hover,
    required this.glareOpacity,
    required this.borderRadius,
    required this.isDark,
    required this.accentColor,
  });

  final Offset normalized;
  final double hover;
  final double glareOpacity;
  final double borderRadius;
  final bool isDark;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final maxDim = math.max(size.width, size.height);

    if (hover > 0.001 && glareOpacity > 0.001) {
      // 1. Cursor-following glossy radial glass spotlight
      final glareCenter = Offset(
        ((normalized.dx + 1.0) * 0.5) * size.width,
        ((normalized.dy + 1.0) * 0.5) * size.height,
      );
      final spotRadius = maxDim * 0.72;
      canvas.drawCircle(
        glareCenter,
        spotRadius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white.withValues(alpha: 0.72 * glareOpacity * hover),
              Colors.white.withValues(alpha: 0.24 * glareOpacity * hover),
              Colors.transparent,
            ],
            stops: const [0.0, 0.34, 1.0],
          ).createShader(
            Rect.fromCircle(center: glareCenter, radius: spotRadius),
          ),
      );

      // 2. Diagonal glass sheen ribbon sweeping across the surface
      final sweepShift = (normalized.dx * 0.55 + normalized.dy * 0.35);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment(-1.2 + sweepShift, -1.2 + sweepShift * 0.6),
            end: Alignment(0.8 + sweepShift, 1.0 + sweepShift * 0.6),
            colors: [
              Colors.transparent,
              Colors.white.withValues(alpha: 0.26 * glareOpacity * hover),
              Colors.white.withValues(alpha: 0.06 * glareOpacity * hover),
              Colors.transparent,
            ],
            stops: const [0.22, 0.46, 0.56, 0.78],
          ).createShader(rect),
      );
    }

    // 3. Elevated border shimmer tracking pointer angle
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.75),
      Radius.circular(math.max(0.0, borderRadius - 0.75)),
    );
    final pointerAngle = math.atan2(normalized.dy, normalized.dx);
    final baseRimAlpha = isDark ? 0.11 : 0.14;
    final activeRimAlpha = (isDark ? 0.52 : 0.42) * hover;

    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = SweepGradient(
          center: Alignment.center,
          transform: GradientRotation(pointerAngle - 0.45),
          colors: [
            Colors.white.withValues(alpha: baseRimAlpha + activeRimAlpha),
            accentColor.withValues(alpha: 0.10 + 0.32 * hover),
            Colors.white.withValues(alpha: baseRimAlpha),
            Colors.white.withValues(alpha: baseRimAlpha),
            Colors.white.withValues(alpha: baseRimAlpha + activeRimAlpha),
          ],
          stops: const [0.0, 0.16, 0.42, 0.82, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_CometGlareAndBorderPainter oldDelegate) {
    return oldDelegate.normalized != normalized ||
        oldDelegate.hover != hover ||
        oldDelegate.glareOpacity != glareOpacity ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.isDark != isDark ||
        oldDelegate.accentColor != accentColor;
  }
}
