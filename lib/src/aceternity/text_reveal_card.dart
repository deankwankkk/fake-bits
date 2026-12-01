import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Dark editorial hover-wipe text reveal card inspired by Aceternity UI's
/// Text Reveal Card.
///
/// Displays a muted resting headline ([text]) overlaid with softly twinkling
/// micro-stars. Moving the pointer horizontally (or dragging on touch devices)
/// sweeps a subtly tilted glowing vertical hairline across the stage, wiping
/// away the mask to reveal the bold illuminated [revealText].
class TextRevealCard extends StatefulWidget {
  const TextRevealCard({
    super.key,
    this.text = 'You know the business',
    this.revealText = 'I know the chemistry',
    this.title,
    this.description,
    this.showStars = true,
    this.width,
    this.height,
    this.textStyle,
    this.revealTextStyle,
    this.backgroundColor,
    this.borderColor,
    this.dividerColor,
    this.borderRadius = 16.0,
    this.starCount = 65,
    this.initialProgress = 0.0,
    this.padding = const EdgeInsets.all(28),
  });

  /// Resting muted headline visible before wiping.
  final String text;

  /// Bold illuminated headline revealed as the pointer sweeps across the card.
  final String revealText;

  /// Optional editorial card heading rendered above the reveal stage.
  final String? title;

  /// Optional supporting description rendered below [title].
  final String? description;

  /// Whether gently twinkling micro-stars float over the reveal stage.
  final bool showStars;

  /// Optional explicit card width.
  final double? width;

  /// Optional explicit card height.
  final double? height;

  /// Optional style override for resting [text].
  final TextStyle? textStyle;

  /// Optional style override for revealed [revealText].
  final TextStyle? revealTextStyle;

  /// Card surface fill override (defaults to Aceternity's `#1D1C20`).
  final Color? backgroundColor;

  /// Hairline card border color override.
  final Color? borderColor;

  /// Color of the sweeping luminous vertical hairline.
  final Color? dividerColor;

  /// Outer corner radius of the card.
  final double borderRadius;

  /// Number of twinkling micro-stars when [showStars] is enabled.
  final int starCount;

  /// Resting reveal ratio in `[0.0, 1.0]` when the pointer is outside the card.
  final double initialProgress;

  /// Inner padding of the card.
  final EdgeInsetsGeometry padding;

  @override
  State<TextRevealCard> createState() => _TextRevealCardState();
}

class _TextRevealCardState extends State<TextRevealCard>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  double _timeSeconds = 0.0;

  double _targetProgress = 0.0;
  double _currentProgress = 0.0;
  bool _isInteracting = false;

  late List<_MicroStar> _stars;

  @override
  void initState() {
    super.initState();
    _targetProgress = widget.initialProgress.clamp(0.0, 1.0);
    _currentProgress = _targetProgress;
    _stars = _generateStars(widget.starCount);
    _ticker = createTicker(_onTick);
    if (widget.showStars) {
      _ticker.start();
    }
  }

  List<_MicroStar> _generateStars(int count) {
    final rng = math.Random(4207);
    final safeCount = count.clamp(0, 200);
    return List<_MicroStar>.generate(safeCount, (_) {
      return _MicroStar(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        radius: 0.75 + rng.nextDouble() * 1.15,
        phase: rng.nextDouble() * math.pi * 2,
        speed: 0.55 + rng.nextDouble() * 1.1,
        driftX: (rng.nextDouble() - 0.5) * 0.018,
        driftY: (rng.nextDouble() - 0.5) * 0.024,
        maxOpacity: 0.35 + rng.nextDouble() * 0.55,
      );
    });
  }

  @override
  void didUpdateWidget(TextRevealCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.starCount != widget.starCount) {
      _stars = _generateStars(widget.starCount);
    }
    if (oldWidget.initialProgress != widget.initialProgress &&
        !_isInteracting) {
      _targetProgress = widget.initialProgress.clamp(0.0, 1.0);
      _ensureTicking();
    }
    if (oldWidget.showStars != widget.showStars) {
      if (widget.showStars) {
        _ensureTicking();
      }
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

    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    if (!disableAnimations && widget.showStars) {
      _timeSeconds += dt;
    }

    final rate = _isInteracting ? 24.0 : 8.5;
    final factor = disableAnimations ? 1.0 : (1.0 - math.exp(-rate * dt));
    _currentProgress += (_targetProgress - _currentProgress) * factor;

    final settled = (_targetProgress - _currentProgress).abs() < 0.0008;
    if (settled) {
      _currentProgress = _targetProgress;
    }

    if (settled && (!widget.showStars || disableAnimations)) {
      _ticker.stop();
    }

    if (mounted) {
      setState(() {});
    }
  }

  void _updateFromLocalX(double localX, double width) {
    if (width <= 0) return;
    _isInteracting = true;
    _targetProgress = (localX / width).clamp(0.0, 1.0);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _currentProgress = _targetProgress;
      setState(() {});
    } else {
      _ensureTicking();
    }
  }

  void _resetInteraction() {
    _isInteracting = false;
    _targetProgress = widget.initialProgress.clamp(0.0, 1.0);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _currentProgress = _targetProgress;
      setState(() {});
    } else {
      _ensureTicking();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    // Iconic Aceternity dark editorial card surface.
    final resolvedBg = widget.backgroundColor ?? const Color(0xFF1D1C20);
    final resolvedBorder = widget.borderColor ??
        (theme.isDark
            ? Colors.white.withValues(alpha: 0.09)
            : Colors.black.withValues(alpha: 0.14));
    final resolvedDivider = widget.dividerColor ?? const Color(0xFFE4E4E7);

    final baseHeadlineStyle = const TextStyle(
      fontSize: 34,
      fontWeight: FontWeight.w700,
      height: 1.18,
      letterSpacing: -0.7,
    );

    final mutedStyle = baseHeadlineStyle
        .copyWith(color: const Color(0xFF3A3942))
        .merge(widget.textStyle);

    final brightStyle = baseHeadlineStyle
        .copyWith(
          color: Colors.white,
          shadows: const [
            Shadow(
              color: Color(0x99000000),
              offset: Offset(4, 4),
              blurRadius: 15,
            ),
          ],
        )
        .merge(widget.revealTextStyle);

    final hasHeader = (widget.title != null && widget.title!.isNotEmpty) ||
        (widget.description != null && widget.description!.isNotEmpty);

    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: resolvedBg,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(color: resolvedBorder, width: 1.0),
        boxShadow: theme.isDark
            ? const [
                BoxShadow(
                  color: Color(0x55000000),
                  blurRadius: 28,
                  offset: Offset(0, 12),
                ),
              ]
            : const [
                BoxShadow(
                  color: Color(0x1F000000),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: Padding(
          padding: widget.padding,
          child: Column(
            mainAxisSize:
                widget.height == null ? MainAxisSize.min : MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasHeader) ...[
                if (widget.title != null && widget.title!.isNotEmpty)
                  Text(
                    widget.title!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                if (widget.description != null &&
                    widget.description!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    widget.description!,
                    style: const TextStyle(
                      color: Color(0xFFA9A9A9),
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
              ],
              Expanded(
                flex: widget.height == null ? 0 : 1,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final stageWidth = constraints.maxWidth.isFinite
                        ? constraints.maxWidth
                        : 480.0;
                    final stageHeight = constraints.maxHeight.isFinite
                        ? math.max(120.0, constraints.maxHeight)
                        : 148.0;

                    return MouseRegion(
                      cursor: SystemMouseCursors.resizeLeftRight,
                      onEnter: (e) =>
                          _updateFromLocalX(e.localPosition.dx, stageWidth),
                      onHover: (e) =>
                          _updateFromLocalX(e.localPosition.dx, stageWidth),
                      onExit: (_) => _resetInteraction(),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragStart: (d) =>
                            _updateFromLocalX(d.localPosition.dx, stageWidth),
                        onHorizontalDragUpdate: (d) =>
                            _updateFromLocalX(d.localPosition.dx, stageWidth),
                        onHorizontalDragEnd: (_) => _resetInteraction(),
                        onHorizontalDragCancel: _resetInteraction,
                        onTapDown: (d) =>
                            _updateFromLocalX(d.localPosition.dx, stageWidth),
                        child: SizedBox(
                          width: stageWidth,
                          height: stageHeight,
                          child: Stack(
                            alignment: Alignment.centerLeft,
                            clipBehavior: Clip.hardEdge,
                            children: [
                              // Resting muted text layer
                              Positioned.fill(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: ShaderMask(
                                    shaderCallback: (bounds) =>
                                        const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFF45444E),
                                        Color(0xFF2D2C34),
                                      ],
                                    ).createShader(bounds),
                                    blendMode: BlendMode.srcIn,
                                    child: Text(
                                      widget.text,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: mutedStyle,
                                    ),
                                  ),
                                ),
                              ),

                              // Revealed illuminated layer (opaque backdrop wipes resting text)
                              Positioned.fill(
                                child: ClipRect(
                                  clipper: _HorizontalWipeClipper(
                                    progress: _currentProgress,
                                  ),
                                  child: ColoredBox(
                                    color: resolvedBg,
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: ShaderMask(
                                        shaderCallback: (bounds) =>
                                            const LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Color(0xFFFFFFFF),
                                            Color(0xFFD4D4D8),
                                          ],
                                        ).createShader(bounds),
                                        blendMode: BlendMode.srcIn,
                                        child: Text(
                                          widget.revealText,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: brightStyle,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              // Gently twinkling micro-stars overlay
                              if (widget.showStars)
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: RepaintBoundary(
                                      child: CustomPaint(
                                        painter: _MicroStarsPainter(
                                          stars: _stars,
                                          time: disableAnimations
                                              ? 0.0
                                              : _timeSeconds,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                              // Sweeping luminous vertical hairline
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: CustomPaint(
                                    painter: _RevealHairlinePainter(
                                      progress: _currentProgress,
                                      color: resolvedDivider,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HorizontalWipeClipper extends CustomClipper<Rect> {
  const _HorizontalWipeClipper({required this.progress});

  final double progress;

  @override
  Rect getClip(Size size) {
    return Rect.fromLTWH(0, 0, size.width * progress.clamp(0.0, 1.0), size.height);
  }

  @override
  bool shouldReclip(_HorizontalWipeClipper oldClipper) {
    return oldClipper.progress != progress;
  }
}

class _MicroStar {
  const _MicroStar({
    required this.x,
    required this.y,
    required this.radius,
    required this.phase,
    required this.speed,
    required this.driftX,
    required this.driftY,
    required this.maxOpacity,
  });

  final double x;
  final double y;
  final double radius;
  final double phase;
  final double speed;
  final double driftX;
  final double driftY;
  final double maxOpacity;
}

class _MicroStarsPainter extends CustomPainter {
  const _MicroStarsPainter({
    required this.stars,
    required this.time,
  });

  final List<_MicroStar> stars;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    for (final star in stars) {
      final wave = 0.5 + 0.5 * math.sin(time * star.speed + star.phase);
      final alpha = (wave * wave * star.maxOpacity).clamp(0.0, 1.0);
      if (alpha < 0.02) continue;

      final px = ((star.x + math.sin(time * 0.45 + star.phase) * star.driftX)
              .clamp(0.0, 1.0)) *
          size.width;
      final py = ((star.y + math.cos(time * 0.4 + star.phase) * star.driftY)
              .clamp(0.0, 1.0)) *
          size.height;

      paint.color = Colors.white.withValues(alpha: alpha);
      canvas.drawCircle(Offset(px, py), star.radius, paint);
    }
  }

  @override
  bool shouldRepaint(_MicroStarsPainter oldDelegate) {
    return oldDelegate.time != time || oldDelegate.stars != stars;
  }
}

class _RevealHairlinePainter extends CustomPainter {
  const _RevealHairlinePainter({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.002 || progress >= 0.998) return;

    // Fade hairline smoothly near edges.
    final edgeFade = math.min(
      (progress / 0.04).clamp(0.0, 1.0),
      ((1.0 - progress) / 0.04).clamp(0.0, 1.0),
    );
    if (edgeFade <= 0.01) return;

    final x = size.width * progress;
    final tiltRadians = (progress - 0.5) * 0.1;

    canvas.save();
    canvas.translate(x, size.height * 0.5);
    canvas.rotate(tiltRadians);

    final halfH = size.height * 0.52;
    final rect = Rect.fromLTWH(-12, -halfH, 24, halfH * 2);

    // Soft outer glow halo
    final glowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.0),
          color.withValues(alpha: 0.32 * edgeFade),
          color.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawRect(Rect.fromLTWH(-4, -halfH, 8, halfH * 2), glowPaint);

    // Crisp luminous vertical hairline core
    final corePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.0),
          color.withValues(alpha: 0.92 * edgeFade),
          color.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);
    canvas.drawRect(Rect.fromLTWH(-1.1, -halfH, 2.2, halfH * 2), corePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_RevealHairlinePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
