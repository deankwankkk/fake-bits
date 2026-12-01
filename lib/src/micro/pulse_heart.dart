import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// A tactile favorite heart button that triggers a juicy jelly scale pop, an
/// expanding concentric ring wave, 8 radiating colored micro-spark dots, and
/// an animated rolling counter.
class PulseHeart extends StatefulWidget {
  const PulseHeart({
    super.key,
    required this.liked,
    this.count = 0,
    this.onChanged,
    this.size = 28,
    this.activeColor = const Color(0xFFEF4444),
    this.showCount = true,
  });

  /// Whether the heart is currently liked.
  final bool liked;

  /// Numeric count shown beside the heart.
  final int count;

  /// Called when the user toggles the favorite state.
  final ValueChanged<bool>? onChanged;

  /// Icon diameter of the heart glyph.
  final double size;

  /// Active liked color (defaults to crisp crimson `#EF4444`).
  final Color activeColor;

  /// Whether to render the animated rolling counter next to the heart.
  final bool showCount;

  @override
  State<PulseHeart> createState() => _PulseHeartState();
}

class _PulseHeartState extends State<PulseHeart> with TickerProviderStateMixin {
  late final AnimationController _burstController;
  late final AnimationController _unlikeController;

  bool _isHovered = false;
  bool _isPressed = false;
  int _prevCount = 0;

  @override
  void initState() {
    super.initState();
    _prevCount = widget.count;
    _burstController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    _unlikeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
  }

  @override
  void didUpdateWidget(PulseHeart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count) {
      _prevCount = oldWidget.count;
    }
    if (!oldWidget.liked && widget.liked) {
      if (!_reduceMotion) {
        _burstController.forward(from: 0.0);
      }
    } else if (oldWidget.liked && !widget.liked) {
      if (!_reduceMotion) {
        _unlikeController.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _burstController.dispose();
    _unlikeController.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  bool get _enabled => widget.onChanged != null;

  double _jellyScale(double t) {
    if (t <= 0.0 || t >= 1.0) return 1.0;
    // Keyframed squash -> big overshoot -> recoil -> subtle settle
    if (t < 0.18) {
      final p = t / 0.18;
      return 1.0 - 0.28 * Curves.easeOut.transform(p);
    } else if (t < 0.44) {
      final p = (t - 0.18) / 0.26;
      return 0.72 + 0.58 * Curves.easeOutBack.transform(p);
    } else if (t < 0.72) {
      final p = (t - 0.44) / 0.28;
      return 1.30 - 0.36 * Curves.easeInOutSine.transform(p);
    } else {
      final p = (t - 0.72) / 0.28;
      return 0.94 + 0.06 * Curves.easeOutCubic.transform(p);
    }
  }

  void _handleTap() {
    if (!_enabled) return;
    final next = !widget.liked;
    if (next && !_reduceMotion) {
      _burstController.forward(from: 0.0);
    } else if (!next && !_reduceMotion) {
      _unlikeController.forward(from: 0.0);
    }
    widget.onChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final active = widget.activeColor;
    final countUp = widget.count >= _prevCount;

    return MouseRegion(
      cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) {
          setState(() => _isPressed = false);
          _handleTap();
        },
        onTapCancel: () => setState(() => _isPressed = false),
        child: Opacity(
          opacity: _enabled ? 1.0 : 0.45,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: Listenable.merge([
                    _burstController,
                    _unlikeController,
                  ]),
                  builder: (context, _) {
                    double scale = _isPressed
                        ? 0.86
                        : (_isHovered ? 1.08 : 1.0);
                    if (_burstController.isAnimating) {
                      scale *= _jellyScale(_burstController.value);
                    } else if (_unlikeController.isAnimating) {
                      scale *= 1.0 -
                          math.sin(_unlikeController.value * math.pi) * 0.14;
                    }

                    return SizedBox(
                      width: widget.size * 1.45,
                      height: widget.size * 1.45,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          // Expanding ring wave & 8 radiating micro-sparks
                          if (_burstController.isAnimating)
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _HeartBurstPainter(
                                  progress: _burstController.value,
                                  activeColor: active,
                                ),
                              ),
                            ),
                          // Crisp custom heart icon
                          Transform.scale(
                            scale: scale,
                            child: SizedBox(
                              width: widget.size,
                              height: widget.size,
                              child: CustomPaint(
                                painter: _HeartGlyphPainter(
                                  filled: widget.liked,
                                  activeColor: active,
                                  strokeColor: _isHovered
                                      ? theme.foreground
                                      : theme.mutedForeground,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                if (widget.showCount) ...[
                  const SizedBox(width: 4),
                  ClipRect(
                    child: AnimatedSwitcher(
                      duration: _reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 240),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) {
                        final isIncoming =
                            child.key == ValueKey<int>(widget.count);
                        final beginOffset = countUp
                            ? (isIncoming
                                ? const Offset(0, 0.75)
                                : const Offset(0, -0.75))
                            : (isIncoming
                                ? const Offset(0, -0.75)
                                : const Offset(0, 0.75));
                        return SlideTransition(
                          position: Tween<Offset>(
                            begin: beginOffset,
                            end: Offset.zero,
                          ).animate(animation),
                          child: FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                        );
                      },
                      child: Text(
                        '${widget.count}',
                        key: ValueKey<int>(widget.count),
                        style: TextStyle(
                          color: widget.liked ? active : theme.foreground,
                          fontSize: (widget.size * 0.54).clamp(12.5, 20.0),
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                          height: 1.1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeartGlyphPainter extends CustomPainter {
  const _HeartGlyphPainter({
    required this.filled,
    required this.activeColor,
    required this.strokeColor,
  });

  final bool filled;
  final Color activeColor;
  final Color strokeColor;

  Path _buildHeartPath(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(w * 0.50, h * 0.86)
      ..cubicTo(w * 0.44, h * 0.81, w * 0.08, h * 0.56, w * 0.08, h * 0.32)
      ..cubicTo(w * 0.08, h * 0.16, w * 0.21, h * 0.08, w * 0.34, h * 0.08)
      ..cubicTo(w * 0.43, h * 0.08, w * 0.48, h * 0.14, w * 0.50, h * 0.20)
      ..cubicTo(w * 0.52, h * 0.14, w * 0.57, h * 0.08, w * 0.66, h * 0.08)
      ..cubicTo(w * 0.79, h * 0.08, w * 0.92, h * 0.16, w * 0.92, h * 0.32)
      ..cubicTo(w * 0.92, h * 0.56, w * 0.56, h * 0.81, w * 0.50, h * 0.86)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildHeartPath(size);
    if (filled) {
      canvas.drawPath(
        path,
        Paint()
          ..color = activeColor
          ..style = PaintingStyle.fill,
      );
    } else {
      canvas.drawPath(
        path,
        Paint()
          ..color = strokeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.7, size.width * 0.072)
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_HeartGlyphPainter oldDelegate) =>
      oldDelegate.filled != filled ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.strokeColor != strokeColor;
}

class _HeartBurstPainter extends CustomPainter {
  const _HeartBurstPainter({
    required this.progress,
    required this.activeColor,
  });

  final double progress;
  final Color activeColor;

  static const List<Color> _sparkPalette = [
    Color(0xFFEF4444),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF38BDF8),
    Color(0xFFA855F7),
    Color(0xFF10B981),
    Color(0xFFFB7185),
    Color(0xFFFACC15),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseR = size.width * 0.42;

    // 1. Expanding concentric ring wave
    if (progress < 0.58) {
      final ringT = Curves.easeOutCubic.transform((progress / 0.58).clamp(0.0, 1.0));
      final r = baseR * (0.35 + ringT * 0.95);
      final strokeW = (3.2 * (1.0 - ringT)).clamp(0.0, 3.2);
      if (strokeW > 0.1) {
        canvas.drawCircle(
          center,
          r,
          Paint()
            ..color = activeColor.withValues(alpha: (1.0 - ringT) * 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW,
        );
      }
    }

    // 2. 8 radiating colored micro-spark dots
    if (progress > 0.10) {
      final sparkT =
          Curves.easeOutCubic.transform(((progress - 0.10) / 0.90).clamp(0.0, 1.0));
      final fade = (1.0 - Curves.easeInQuad.transform(sparkT)).clamp(0.0, 1.0);
      if (fade <= 0.01) return;

      for (var i = 0; i < 8; i++) {
        final angle = (i * math.pi * 2 / 8) - math.pi / 2 + 0.18;
        final color = i.isEven ? activeColor : _sparkPalette[i];

        // Primary spark dot
        final dist1 = baseR * (0.55 + sparkT * 1.15);
        final dotR1 = (size.width * 0.068 * (1.0 - sparkT * 0.72)).clamp(0.5, 4.0);
        final pos1 = center + Offset(math.cos(angle), math.sin(angle)) * dist1;
        canvas.drawCircle(
          pos1,
          dotR1,
          Paint()..color = color.withValues(alpha: fade),
        );

        // Secondary trailing micro-spark dot
        final angle2 = angle + 0.22;
        final dist2 = baseR * (0.42 + sparkT * 0.92);
        final dotR2 = (size.width * 0.044 * (1.0 - sparkT * 0.78)).clamp(0.4, 2.8);
        final pos2 = center + Offset(math.cos(angle2), math.sin(angle2)) * dist2;
        canvas.drawCircle(
          pos2,
          dotR2,
          Paint()
            ..color = _sparkPalette[(i + 3) % _sparkPalette.length]
                .withValues(alpha: fade * 0.85),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_HeartBurstPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.activeColor != activeColor;
}
