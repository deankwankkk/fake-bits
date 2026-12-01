import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Iridescent metallic foil 3D glare card inspired by Aceternity UI's
/// Glare Card (Linear).
///
/// Combines damped 3D hover tilt, a subtle diagonal micro-mesh foil texture,
/// specular white pointer glare, and a cursor-reactive rainbow iridescent
/// metallic sheen.
class GlareCard extends StatefulWidget {
  const GlareCard({
    super.key,
    required this.child,
    this.width = 320.0,
    this.height = 400.0,
    this.borderRadius = 24.0,
    this.glareOpacity = 0.65,
    this.tiltAngle = 16.0,
    this.foilColors,
    this.backgroundColor,
    this.padding = const EdgeInsets.all(24.0),
    this.onTap,
  });

  /// Content rendered inside the dark rounded foil card.
  final Widget child;

  /// Card width in logical pixels (nullable to expand to parent constraints).
  final double? width;

  /// Card height in logical pixels (nullable to expand to parent constraints).
  final double? height;

  /// Outer corner radius.
  final double borderRadius;

  /// Master intensity (`0.0..1.0`) of the specular glare & iridescent foil
  /// reflection on hover.
  final double glareOpacity;

  /// Maximum 3D tilt angle in degrees along X and Y axes.
  final double tiltAngle;

  /// Custom spectrum stops for the iridescent rainbow foil reflection.
  final List<Color>? foilColors;

  /// Card base fill color. Defaults to Linear's deep obsidian slate `#0F172A`.
  final Color? backgroundColor;

  /// Inner padding around [child].
  final EdgeInsetsGeometry padding;

  /// Optional tap callback.
  final VoidCallback? onTap;

  @override
  State<GlareCard> createState() => _GlareCardState();
}

class _GlareCardState extends State<GlareCard>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  Offset _targetNormalized = Offset.zero; // -1..1
  Offset _currentNormalized = Offset.zero;
  double _targetHover = 0.0;
  double _currentHover = 0.0;

  static const List<Color> _defaultFoilColors = [
    Color(0xFF00E5FF),
    Color(0xFF6366F1),
    Color(0xFFA855F7),
    Color(0xFFEC4899),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
    Color(0xFF38BDF8),
  ];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void didUpdateWidget(GlareCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.glareOpacity != widget.glareOpacity ||
        oldWidget.tiltAngle != widget.tiltAngle ||
        oldWidget.foilColors != widget.foilColors ||
        oldWidget.borderRadius != widget.borderRadius ||
        oldWidget.width != widget.width ||
        oldWidget.height != widget.height ||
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

    final alpha = 1.0 - math.exp(-13.0 * dt);
    final nextPos = Offset(
      _currentNormalized.dx +
          (_targetNormalized.dx - _currentNormalized.dx) * alpha,
      _currentNormalized.dy +
          (_targetNormalized.dy - _currentNormalized.dy) * alpha,
    );
    final nextHover = _currentHover + (_targetHover - _currentHover) * alpha;

    final settled = (nextPos - _targetNormalized).distance < 0.0005 &&
        (nextHover - _targetHover).abs() < 0.0005;

    setState(() {
      if (settled) {
        _currentNormalized = _targetNormalized;
        _currentHover = _targetHover;
      } else {
        _currentNormalized = nextPos;
        _currentHover = nextHover;
      }
    });

    if (settled) {
      _ticker.stop();
    }
  }

  void _updatePointer(Offset localPos, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final nx = ((localPos.dx / size.width) * 2.0 - 1.0).clamp(-1.0, 1.0);
    final ny = ((localPos.dy / size.height) * 2.0 - 1.0).clamp(-1.0, 1.0);
    _targetNormalized = Offset(nx, ny);
    _targetHover = 1.0;
    _ensureTicking();
  }

  void _handleExit() {
    _targetNormalized = Offset.zero;
    _targetHover = 0.0;
    _ensureTicking();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final hover = disableAnimations ? 0.0 : _currentHover;
    final norm = disableAnimations ? Offset.zero : _currentNormalized;

    final maxRad = widget.tiltAngle * math.pi / 180.0;
    final rotateX = -norm.dy * maxRad * hover;
    final rotateY = norm.dx * maxRad * hover;

    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.00125)
      ..rotateX(rotateX)
      ..rotateY(rotateY);

    final baseColor = widget.backgroundColor ?? const Color(0xFF0F172A);
    final foil = (widget.foilColors != null && widget.foilColors!.length >= 2)
        ? widget.foilColors!
        : _defaultFoilColors;
    final clampedGlare = widget.glareOpacity.clamp(0.0, 1.0);

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(
            constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : (widget.width ?? 320.0),
            constraints.maxHeight.isFinite
                ? constraints.maxHeight
                : (widget.height ?? 400.0),
          );

          return MouseRegion(
            cursor: widget.onTap != null
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onEnter: (e) => _updatePointer(e.localPosition, size),
            onHover: (e) => _updatePointer(e.localPosition, size),
            onExit: (_) => _handleExit(),
            child: GestureDetector(
              onTap: widget.onTap,
              child: Transform(
                alignment: Alignment.center,
                transform: matrix,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    color: baseColor,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: 0.34 + hover * 0.22,
                        ),
                        blurRadius: 22.0 + hover * 18.0,
                        spreadRadius: -4.0,
                        offset: Offset(
                          -norm.dx * 10.0 * hover,
                          12.0 + -norm.dy * 8.0 * hover,
                        ),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Base subtle dark obsidian depth vignette
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              center: const Alignment(0.0, -0.35),
                              radius: 1.15,
                              colors: [
                                Color.lerp(baseColor, Colors.white, 0.06)!,
                                baseColor,
                                Color.lerp(baseColor, Colors.black, 0.35)!,
                              ],
                              stops: const [0.0, 0.55, 1.0],
                            ),
                          ),
                        ),

                        // Card content
                        Padding(
                          padding: widget.padding,
                          child: widget.child,
                        ),

                        // Diagonal micro-mesh + iridescent rainbow foil + white specular glare
                        IgnorePointer(
                          child: CustomPaint(
                            painter: _GlareFoilPainter(
                              normalized: norm,
                              hover: hover,
                              glareOpacity: clampedGlare,
                              foilColors: foil,
                              borderRadius: widget.borderRadius,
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
      ),
    );
  }
}

class _GlareFoilPainter extends CustomPainter {
  const _GlareFoilPainter({
    required this.normalized,
    required this.hover,
    required this.glareOpacity,
    required this.foilColors,
    required this.borderRadius,
  });

  final Offset normalized;
  final double hover;
  final double glareOpacity;
  final List<Color> foilColors;
  final double borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final px = ((normalized.dx + 1.0) * 0.5) * size.width;
    final py = ((normalized.dy + 1.0) * 0.5) * size.height;
    final pointer = Offset(px, py);
    final maxDim = math.max(size.width, size.height);

    // 1. Subtle resting + hover-amplified diagonal micro-mesh foil weave
    final meshAlpha = 0.035 + 0.08 * hover * glareOpacity;
    final meshPaint = Paint()
      ..color = Colors.white.withValues(alpha: meshAlpha)
      ..strokeWidth = 0.75;
    const step = 12.0;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height * 0.65, size.height),
        meshPaint,
      );
    }
    // Fine counter-hatch for authentic holographic foil texture
    final crossPaint = Paint()
      ..color = Colors.white.withValues(alpha: meshAlpha * 0.55)
      ..strokeWidth = 0.6;
    for (double x = -size.height; x < size.width + size.height; x += step * 2) {
      canvas.drawLine(
        Offset(x + size.height * 0.65, 0),
        Offset(x, size.height),
        crossPaint,
      );
    }

    if (hover > 0.001 && glareOpacity > 0.001) {
      // 2. Iridescent rainbow metallic foil reflection shifting with cursor angle
      final angle = 0.72 + normalized.dx * 0.65 - normalized.dy * 0.45;
      final dir = Offset(math.cos(angle), math.sin(angle));
      final shift = (normalized.dx * 0.42 + normalized.dy * 0.28) * maxDim;
      final foilStart = rect.center - dir * (maxDim * 0.78) + dir * shift;
      final foilEnd = rect.center + dir * (maxDim * 0.78) + dir * shift;

      final holoOpacity = (0.34 * hover * glareOpacity).clamp(0.0, 0.52);
      final shiftedColors = foilColors
          .map((c) => c.withValues(alpha: holoOpacity))
          .toList(growable: false);

      canvas.saveLayer(rect, Paint());
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment(
              (foilStart.dx / size.width) * 2 - 1,
              (foilStart.dy / size.height) * 2 - 1,
            ),
            end: Alignment(
              (foilEnd.dx / size.width) * 2 - 1,
              (foilEnd.dy / size.height) * 2 - 1,
            ),
            colors: shiftedColors,
          ).createShader(rect),
      );

      // Mask rainbow foil to fall off naturally from cursor & diagonal sheen band
      canvas.drawRect(
        rect,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = RadialGradient(
            center: Alignment(normalized.dx, normalized.dy),
            radius: 0.95,
            colors: [
              Colors.white.withValues(alpha: 0.96),
              Colors.white.withValues(alpha: 0.42),
              Colors.transparent,
            ],
            stops: const [0.0, 0.55, 1.0],
          ).createShader(rect),
      );
      canvas.restore();

      // 3. Crisp specular white pointer glare
      final glareRadius = maxDim * 0.58;
      canvas.drawCircle(
        pointer,
        glareRadius,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(
            colors: [
              Colors.white.withValues(alpha: 0.32 * hover * glareOpacity),
              Colors.white.withValues(alpha: 0.11 * hover * glareOpacity),
              Colors.transparent,
            ],
            stops: const [0.0, 0.36, 1.0],
          ).createShader(
            Rect.fromCircle(center: pointer, radius: glareRadius),
          ),
      );
    }

    // 4. Reactive metallic hairline border catching specular light near cursor
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.75),
      Radius.circular(math.max(0.0, borderRadius - 0.75)),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..shader = RadialGradient(
          center: Alignment(normalized.dx, normalized.dy),
          radius: 1.1,
          colors: [
            Colors.white.withValues(alpha: 0.14 + 0.46 * hover * glareOpacity),
            Colors.white.withValues(alpha: 0.08 + 0.08 * hover),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlareFoilPainter oldDelegate) {
    return oldDelegate.normalized != normalized ||
        oldDelegate.hover != hover ||
        oldDelegate.glareOpacity != glareOpacity ||
        oldDelegate.foilColors != foilColors ||
        oldDelegate.borderRadius != borderRadius;
  }
}
