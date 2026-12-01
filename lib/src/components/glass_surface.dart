import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// True frosted liquid-glass surface with [BackdropFilter] blur, inner specular
/// highlight rim, chromatic border sheen, and configurable frost & distortion
/// intensity.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius,
    this.blur = 14.0,
    this.frostIntensity = 0.14,
    this.chromaticIntensity = 0.42,
    this.distortionIntensity = 0.35,
    this.tintColor,
    this.borderWidth = 1.2,
    this.elevationShadow = true,
  });

  /// Content rendered inside the liquid glass surface.
  final Widget child;

  /// Optional explicit width.
  final double? width;

  /// Optional explicit height.
  final double? height;

  /// Inner padding around [child].
  final EdgeInsetsGeometry padding;

  /// Corner radius of the glass container.
  final BorderRadius? borderRadius;

  /// Gaussian backdrop blur sigma (`0..40`).
  final double blur;

  /// Opacity of the frosted translucent surface fill (`0.0..1.0`).
  final double frostIntensity;

  /// Strength of the prismatic cyan/violet/rose chromatic border sheen (`0..1`).
  final double chromaticIntensity;

  /// Strength of the internal liquid specular distortion streaks (`0..1`).
  final double distortionIntensity;

  /// Optional custom tint color blended into the frost layer.
  final Color? tintColor;

  /// Width of the prismatic glass rim stroke.
  final double borderWidth;

  /// Whether to cast a soft floating shadow beneath the glass.
  final bool elevationShadow;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final radius = borderRadius ?? theme.borderRadiusLg;
    final sigma = blur.clamp(0.0, 40.0);
    final frost = frostIntensity.clamp(0.0, 0.85);
    final chromatic = chromaticIntensity.clamp(0.0, 1.0);
    final distortion = distortionIntensity.clamp(0.0, 1.0);

    final baseTint = tintColor ??
        (theme.isDark ? Colors.white : const Color(0xFFF8F9FF));

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: elevationShadow
            ? [
                BoxShadow(
                  color: Colors.black
                      .withValues(alpha: theme.isDark ? 0.38 : 0.10),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: CustomPaint(
            foregroundPainter: _LiquidGlassRimPainter(
              borderRadius: radius,
              borderWidth: borderWidth,
              chromaticIntensity: chromatic,
              distortionIntensity: distortion,
              isDark: theme.isDark,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    baseTint.withValues(
                      alpha: (frost * (theme.isDark ? 1.35 : 3.2)).clamp(0.0, 0.85),
                    ),
                    baseTint.withValues(
                      alpha: (frost * (theme.isDark ? 0.55 : 1.8)).clamp(0.0, 0.7),
                    ),
                    baseTint.withValues(
                      alpha: (frost * (theme.isDark ? 0.95 : 2.4)).clamp(0.0, 0.8),
                    ),
                  ],
                  stops: const [0.0, 0.52, 1.0],
                ),
              ),
              child: Padding(
                padding: padding,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiquidGlassRimPainter extends CustomPainter {
  _LiquidGlassRimPainter({
    required this.borderRadius,
    required this.borderWidth,
    required this.chromaticIntensity,
    required this.distortionIntensity,
    required this.isDark,
  });

  final BorderRadius borderRadius;
  final double borderWidth;
  final double chromaticIntensity;
  final double distortionIntensity;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect);

    // 1. Subtle curved liquid-glass specular sheen inside the surface.
    if (distortionIntensity > 0.01) {
      canvas.save();
      canvas.clipRRect(rrect);

      final sheenRect = Rect.fromLTWH(
        -size.width * 0.15,
        -size.height * 0.35,
        size.width * 1.1,
        size.height * 0.72,
      );
      final sheenPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(
              alpha: (isDark ? 0.20 : 0.48) * distortionIntensity,
            ),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(sheenRect);
      canvas.drawOval(sheenRect, sheenPaint);

      // Subtle bottom inner bounce refraction.
      final bounceRect = Rect.fromLTWH(
        size.width * 0.15,
        size.height * 0.72,
        size.width * 0.85,
        size.height * 0.45,
      );
      final bouncePaint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF38BDF8)
                .withValues(alpha: 0.12 * distortionIntensity),
            Colors.transparent,
          ],
        ).createShader(bounceRect);
      canvas.drawOval(bounceRect, bouncePaint);
      canvas.restore();
    }

    // 2. Inner bright specular highlight bevel along top-left & shadow along bottom-right.
    final innerRRect = borderRadius.toRRect(rect.deflate(borderWidth * 1.1));
    final innerBevelPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: isDark ? 0.34 : 0.75),
          Colors.white.withValues(alpha: 0.04),
          Colors.white.withValues(alpha: isDark ? 0.14 : 0.32),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);
    canvas.drawRRect(innerRRect, innerBevelPaint);

    // 3. Chromatic dispersion outer rim border.
    final outerRRect = borderRadius.toRRect(rect.deflate(borderWidth * 0.5));
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth
      ..shader = SweepGradient(
        center: Alignment.center,
        colors: [
          Colors.white.withValues(alpha: isDark ? 0.36 : 0.7),
          const Color(0xFF38BDF8).withValues(alpha: 0.6 * chromaticIntensity),
          const Color(0xFFA855F7).withValues(alpha: 0.55 * chromaticIntensity),
          Colors.white.withValues(alpha: isDark ? 0.16 : 0.35),
          const Color(0xFFF472B6).withValues(alpha: 0.5 * chromaticIntensity),
          Colors.white.withValues(alpha: isDark ? 0.36 : 0.7),
        ],
        stops: const [0.0, 0.22, 0.44, 0.62, 0.84, 1.0],
      ).createShader(rect);
    canvas.drawRRect(outerRRect, rimPaint);
  }

  @override
  bool shouldRepaint(_LiquidGlassRimPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.borderWidth != borderWidth ||
      oldDelegate.chromaticIntensity != chromaticIntensity ||
      oldDelegate.distortionIntensity != distortionIntensity ||
      oldDelegate.isDark != isDark;
}
