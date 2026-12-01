import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Shared futuristic Neural Prism color tokens and custom painters for the
/// Fake Bits AI component suite.
///
/// Adapts automatically to Light & Dark modes and all 5 [BitsColorPreset]s
/// while preserving an unmistakable luminous AI aesthetic.
@immutable
class AiNeuralColors {
  const AiNeuralColors({
    required this.cyan,
    required this.violet,
    required this.emerald,
    required this.glow,
    required this.surfaceTint,
  });

  final Color cyan;
  final Color violet;
  final Color emerald;
  final Color glow;
  final Color surfaceTint;

  List<Color> get spectrum => [cyan, violet, emerald, cyan];

  static AiNeuralColors of(BitsThemeData theme) {
    final dark = theme.isDark;
    return switch (theme.preset) {
      BitsColorPreset.industrial => AiNeuralColors(
          cyan: const Color(0xFFFF6B2B),
          violet: const Color(0xFFF59E0B),
          emerald: const Color(0xFF38BDF8),
          glow: const Color(0xFFFF4D00),
          surfaceTint: dark
              ? const Color(0xFF1A1412)
              : const Color(0xFFFAF4EF),
        ),
      BitsColorPreset.swissPaper => AiNeuralColors(
          cyan: const Color(0xFFF59E0B),
          violet: const Color(0xFFEC4899),
          emerald: const Color(0xFF10B981),
          glow: const Color(0xFFD97706),
          surfaceTint: dark
              ? const Color(0xFF1E1A16)
              : const Color(0xFFFAF6EE),
        ),
      BitsColorPreset.linear => AiNeuralColors(
          cyan: const Color(0xFF38BDF8),
          violet: const Color(0xFFA855F7),
          emerald: const Color(0xFF6366F1),
          glow: const Color(0xFF818CF8),
          surfaceTint: dark
              ? const Color(0xFF121322)
              : const Color(0xFFF4F3FC),
        ),
      BitsColorPreset.appleGlass => AiNeuralColors(
          cyan: const Color(0xFF38BDF8),
          violet: const Color(0xFF818CF8),
          emerald: const Color(0xFFF472B6),
          glow: const Color(0xFF0EA5E9),
          surfaceTint: dark
              ? const Color(0xFF111827)
              : const Color(0xFFF0F6FE),
        ),
      BitsColorPreset.vercel => AiNeuralColors(
          cyan: const Color(0xFF06B6D4),
          violet: const Color(0xFF8B5CF6),
          emerald: const Color(0xFF10B981),
          glow: const Color(0xFF10B981),
          surfaceTint: dark
              ? const Color(0xFF0C1218)
              : const Color(0xFFF2FBF9),
        ),
    };
  }
}

/// Animated rotating conic-gradient neural energy border for AI surfaces
/// (used on focused/streaming `AiPromptComposer`, active `AiThinkingBlock`,
/// running `AiToolCallCard`, etc.).
class AiNeuralBorderPainter extends CustomPainter {
  const AiNeuralBorderPainter({
    required this.progress,
    required this.colors,
    required this.radius,
    required this.strokeWidth,
    required this.intensity,
  });

  final double progress;
  final List<Color> colors;
  final BorderRadius radius;
  final double strokeWidth;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    if (intensity <= 0.01 || size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = radius.toRRect(rect).deflate(strokeWidth * 0.5);
    final angle = progress * math.pi * 2.0;

    final sweep = SweepGradient(
      colors: [
        for (final c in colors) c.withValues(alpha: (c.a * intensity).clamp(0.0, 1.0)),
      ],
      transform: GradientRotation(angle),
    );

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = sweep.createShader(rect)
      ..isAntiAlias = true;

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant AiNeuralBorderPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.intensity != intensity ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.radius != radius;
}

/// Living holographic AI orb with morphing multi-harmonic plasma lobes &
/// inner specular sparkle — gives `AiVoiceWaveform`, `AiChatBubble`, and
/// `AiThinkingBlock` an unmistakable Gemini/ChatGPT-Voice living core.
class AiPrismOrb extends StatefulWidget {
  const AiPrismOrb({
    super.key,
    this.size = 36,
    this.active = false,
    this.speaking = false,
    this.showSparkle = true,
  });

  final double size;
  final bool active;
  final bool speaking;
  final bool showSparkle;

  @override
  State<AiPrismOrb> createState() => _AiPrismOrbState();
}

class _AiPrismOrbState extends State<AiPrismOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: widget.speaking ? 1800 : (widget.active ? 2600 : 5200),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (!reduce) _ctrl.repeat();
    });
  }

  @override
  void didUpdateWidget(covariant AiPrismOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active ||
        oldWidget.speaking != widget.speaking) {
      _ctrl.duration = Duration(
        milliseconds: widget.speaking ? 1800 : (widget.active ? 2600 : 5200),
      );
      if (_ctrl.isAnimating) _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final ai = AiNeuralColors.of(theme);

    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            return CustomPaint(
              painter: _AiPrismOrbPainter(
                t: _ctrl.value,
                ai: ai,
                isDark: theme.isDark,
                active: widget.active,
                speaking: widget.speaking,
                showSparkle: widget.showSparkle,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AiPrismOrbPainter extends CustomPainter {
  const _AiPrismOrbPainter({
    required this.t,
    required this.ai,
    required this.isDark,
    required this.active,
    required this.speaking,
    required this.showSparkle,
  });

  final double t;
  final AiNeuralColors ai;
  final bool isDark;
  final bool active;
  final bool speaking;
  final bool showSparkle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.44;
    final phase = t * math.pi * 2.0;

    // Outer ambient sonar halo when active/speaking
    if (active || speaking) {
      final pulse = 0.5 + 0.5 * math.sin(phase * 2);
      final haloR = r * (1.22 + 0.16 * pulse);
      canvas.drawCircle(
        center,
        haloR,
        Paint()
          ..shader = RadialGradient(
            colors: [
              ai.cyan.withValues(alpha: isDark ? 0.34 : 0.22),
              ai.violet.withValues(alpha: isDark ? 0.16 : 0.10),
              ai.cyan.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: haloR)),
      );
    }

    // Living organic blob core
    final morphAmp = speaking ? 0.11 : (active ? 0.07 : 0.025);
    final path = Path();
    const segments = 48;
    for (int i = 0; i <= segments; i++) {
      final a = (i / segments) * math.pi * 2.0;
      final wave = math.sin(a * 3 + phase) * morphAmp +
          math.cos(a * 2 - phase * 1.5) * (morphAmp * 0.7);
      final rad = r * (1.0 + wave);
      final p = Offset(
        center.dx + math.cos(a) * rad,
        center.dy + math.sin(a) * rad,
      );
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();

    final rect = Rect.fromCircle(center: center, radius: r * 1.2);
    canvas.drawPath(
      path,
      Paint()
        ..shader = SweepGradient(
          colors: ai.spectrum,
          transform: GradientRotation(phase),
        ).createShader(rect)
        ..isAntiAlias = true,
    );

    // Inner glass radial sheen
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          radius: 0.95,
          colors: [
            Colors.white.withValues(alpha: 0.52),
            Colors.white.withValues(alpha: 0.06),
            Colors.black.withValues(alpha: 0.18),
          ],
        ).createShader(rect)
        ..isAntiAlias = true,
    );

    // Crisp 4-point neural sparkle inside center
    if (showSparkle) {
      final sr = r * (0.44 + 0.06 * math.sin(phase * 2));
      final inner = sr * 0.24;
      final spark = Path()
        ..moveTo(center.dx, center.dy - sr)
        ..quadraticBezierTo(
          center.dx + inner * 0.4,
          center.dy - inner * 0.4,
          center.dx + sr,
          center.dy,
        )
        ..quadraticBezierTo(
          center.dx + inner * 0.4,
          center.dy + inner * 0.4,
          center.dx,
          center.dy + sr,
        )
        ..quadraticBezierTo(
          center.dx - inner * 0.4,
          center.dy + inner * 0.4,
          center.dx - sr,
          center.dy,
        )
        ..quadraticBezierTo(
          center.dx - inner * 0.4,
          center.dy - inner * 0.4,
          center.dx,
          center.dy - sr,
        )
        ..close();

      canvas.drawPath(
        spark,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.96)
          ..isAntiAlias = true,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AiPrismOrbPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.active != active ||
      oldDelegate.speaking != speaking ||
      oldDelegate.isDark != isDark ||
      oldDelegate.ai != ai;
}

/// Thin animated scanning energy strip rendered across the top edge of running
/// AI panels (`AiToolCallCard`, `AiThinkingBlock`, `AiStreamingText`).
class AiScanLinePainter extends CustomPainter {
  const AiScanLinePainter({
    required this.progress,
    required this.colors,
  });

  final double progress;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0) return;
    final beamW = size.width * 0.45;
    final x = -beamW + (size.width + beamW * 2) * progress;
    final rect = Rect.fromLTWH(x, 0, beamW, size.height);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          colors: [
            colors.first.withValues(alpha: 0.0),
            colors.first,
            colors.length > 1 ? colors[1] : colors.first,
            colors.last.withValues(alpha: 0.0),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant AiScanLinePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
