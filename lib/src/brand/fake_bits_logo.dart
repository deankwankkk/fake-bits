import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/bits_theme.dart';

/// Rendering variants for [FakeBitsLogo].
enum FakeBitsLogoVariant {
  /// Architectural rounded squircle badge with contrasting mark + emerald-cyan
  /// kinetic accent bit (default for navbars, app icons, and hero headers).
  framed,

  /// Bare geometric mark without outer container badge.
  bare,

  /// Pure monochrome mark (no color accent; adapts to theme foreground).
  monochrome,
}

/// Official interactive vector brand mark for **Fake Bits**.
///
/// Built on a canonical 100×100 Swiss modular grid:
/// - Sculptural `F` monogram composed of precision rounded "bits"
/// - Detached kinetic top-right accent bit (emerald → cyan gradient) that
///   rotates 90° with spring micro-motion on hover/click
/// - Subtle hairline phantom echo bit representing Fake Bits' ghost/canvas
///   primitives.
class FakeBitsLogo extends StatefulWidget {
  const FakeBitsLogo({
    super.key,
    this.size = 28.0,
    this.variant = FakeBitsLogoVariant.framed,
    this.interactive = true,
    this.backgroundColor,
    this.foregroundColor,
    this.accentStartColor = const Color(0xFF10B981),
    this.accentEndColor = const Color(0xFF06B6D4),
    this.semanticLabel = 'Fake Bits logo',
  });

  /// Square dimension in logical pixels.
  final double size;

  /// Visual variant (`framed`, `bare`, or `monochrome`).
  final FakeBitsLogoVariant variant;

  /// Whether hovering triggers the signature kinetic bit-shift micro-motion.
  final bool interactive;

  /// Optional container background override (only used in `framed` variant).
  final Color? backgroundColor;

  /// Optional primary mark ink override.
  final Color? foregroundColor;

  /// Start color of the detached kinetic bit gradient.
  final Color accentStartColor;

  /// End color of the detached kinetic bit gradient.
  final Color accentEndColor;

  /// Accessibility label.
  final String semanticLabel;

  @override
  State<FakeBitsLogo> createState() => _FakeBitsLogoState();
}

class _FakeBitsLogoState extends State<FakeBitsLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  bool get _disabled =>
      !widget.interactive ||
      (MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  void _onEnter() {
    if (_disabled) return;
    _anim.forward();
  }

  void _onExit() {
    if (_disabled) return;
    _anim.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final Color bg;
    final Color fg;
    if (widget.variant == FakeBitsLogoVariant.framed) {
      bg = widget.backgroundColor ??
          (isDark ? const Color(0xFF141418) : const Color(0xFF0D0E12));
      fg = widget.foregroundColor ?? const Color(0xFFFAFAFA);
    } else {
      bg = const Color(0x00000000);
      fg = widget.foregroundColor ?? theme.foreground;
    }

    Widget mark = RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _anim,
          builder: (context, _) {
            return CustomPaint(
              size: Size.square(widget.size),
              painter: _FakeBitsLogoPainter(
                progress: Curves.easeOutBack.transform(_anim.value),
                rawProgress: _anim.value,
                variant: widget.variant,
                isDark: isDark,
                backgroundColor: bg,
                foregroundColor: fg,
                accentStartColor: widget.accentStartColor,
                accentEndColor: widget.accentEndColor,
              ),
            );
          },
        ),
      ),
    );

    if (widget.interactive) {
      mark = MouseRegion(
        onEnter: (_) => _onEnter(),
        onExit: (_) => _onExit(),
        child: mark,
      );
    }

    return Semantics(
      label: widget.semanticLabel,
      image: true,
      child: mark,
    );
  }
}

/// Horizontal brand lockup combining [FakeBitsLogo] with Fake Bits editorial
/// wordmark typography.
class FakeBitsWordmark extends StatelessWidget {
  const FakeBitsWordmark({
    super.key,
    this.logoSize = 26.0,
    this.fontSize = 15.0,
    this.gap = 9.0,
    this.variant = FakeBitsLogoVariant.framed,
    this.interactive = true,
    this.showTagline = false,
  });

  final double logoSize;
  final double fontSize;
  final double gap;
  final FakeBitsLogoVariant variant;
  final bool interactive;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FakeBitsLogo(
          size: logoSize,
          variant: variant,
          interactive: interactive,
        ),
        SizedBox(width: gap),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  'Fake',
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.45,
                    height: 1.05,
                    color: theme.foreground,
                  ),
                ),
                const SizedBox(width: 3),
                Text(
                  'Bits',
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.35,
                    height: 1.05,
                    color: theme.mutedForeground,
                  ),
                ),
              ],
            ),
            if (showTagline) ...[
              const SizedBox(height: 2),
              Text(
                'UI · MOTION · SHADERS',
                style: TextStyle(
                  fontSize: (fontSize * 0.56).clamp(8.5, 11.0),
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                  color: theme.mutedForeground,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _FakeBitsLogoPainter extends CustomPainter {
  const _FakeBitsLogoPainter({
    required this.progress,
    required this.rawProgress,
    required this.variant,
    required this.isDark,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.accentStartColor,
    required this.accentEndColor,
  });

  final double progress;
  final double rawProgress;
  final FakeBitsLogoVariant variant;
  final bool isDark;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color accentStartColor;
  final Color accentEndColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    canvas.save();
    canvas.scale(size.width / 100.0, size.height / 100.0);

    final isFramed = variant == FakeBitsLogoVariant.framed;
    final isMono = variant == FakeBitsLogoVariant.monochrome;

    // 1. Optional squircle badge container with studio obsidian gradient & top sheen
    if (isFramed) {
      final badgeRect = RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 100, 100),
        const Radius.circular(24),
      );
      final bgPaint = Paint()
        ..isAntiAlias = true
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(backgroundColor, const Color(0xFF232530), 0.25)!,
            backgroundColor,
          ],
        ).createShader(const Rect.fromLTWH(0, 0, 100, 100));
      canvas.drawRRect(badgeRect, bgPaint);

      // Subtle architectural rim hairline
      final rimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..isAntiAlias = true
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFFFFFFF).withValues(alpha: isDark ? 0.22 : 0.16),
            const Color(0xFFFFFFFF).withValues(alpha: 0.04),
          ],
        ).createShader(const Rect.fromLTWH(0, 0, 100, 100));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(1.1, 1.1, 97.8, 97.8),
          const Radius.circular(23),
        ),
        rimPaint,
      );
    }

    // Scale inner glyph slightly up in bare/monochrome mode to maximize optical fill
    if (!isFramed) {
      canvas.translate(50, 50);
      canvas.scale(1.22);
      canvas.translate(-50, -50);
    }

    final fgPaint = Paint()
      ..color = foregroundColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // 2. Top Structural Bar (Row 0, Col 0–1)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(20, 21, 38, 15.5),
        const Radius.circular(4.4),
      ),
      fgPaint,
    );

    // 3. Middle Bar (Row 1, Col 0–1, slides subtly +3px on hover)
    final midShift = 3.2 * progress;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(20 + midShift * 0.35, 42.5, 34 + midShift * 0.65, 15.5),
        const Radius.circular(4.4),
      ),
      fgPaint,
    );

    // 4. Bottom Anchor Stem Bit (Row 2, Col 0)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(20, 64, 15.5, 15.5),
        const Radius.circular(4.4),
      ),
      fgPaint,
    );

    // 5. Subtle Hairline "Phantom / Fake" Echo Bit (Row 2, Col 1)
    // Only visible enough to enrich medium/large sizes without cluttering 16px
    if (size.width >= 24) {
      final ghostAlpha = 0.24 + 0.30 * rawProgress;
      final ghostStroke = Paint()
        ..color = (isMono ? foregroundColor : accentStartColor)
            .withValues(alpha: ghostAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..isAntiAlias = true;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(42.5, 65.2, 13.1, 13.1),
          const Radius.circular(3.6),
        ),
        ghostStroke,
      );
    }

    // 6. Signature Detached Kinetic Accent Bit (Row 0, Col 2 — lifted slightly)
    final accentRect = const Rect.fromLTWH(64.5, 18.5, 16.5, 16.5);
    final pivot = accentRect.center;
    final lift = Offset(1.4 * progress, -1.6 * progress);

    canvas.save();
    canvas.translate(pivot.dx + lift.dx, pivot.dy + lift.dy);
    canvas.rotate(progress * (math.pi / 2));
    canvas.translate(-pivot.dx, -pivot.dy);

    final accentPaint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    if (isMono) {
      accentPaint.color = foregroundColor.withValues(alpha: 0.72);
    } else {
      accentPaint.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accentEndColor, accentStartColor],
      ).createShader(accentRect);
    }

    // Soft ambient glow behind the kinetic accent bit in framed mode
    if (isFramed && !isMono && size.width >= 40) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          accentRect.inflate(1.5),
          const Radius.circular(5.5),
        ),
        Paint()
          ..color = accentStartColor.withValues(alpha: 0.22 + 0.14 * rawProgress)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
      );
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(accentRect, const Radius.circular(4.6)),
      accentPaint,
    );
    canvas.restore();

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FakeBitsLogoPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.rawProgress != rawProgress ||
        oldDelegate.variant != variant ||
        oldDelegate.isDark != isDark ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.foregroundColor != foregroundColor ||
        oldDelegate.accentStartColor != accentStartColor ||
        oldDelegate.accentEndColor != accentEndColor;
  }
}
