import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Cryptographic hover-reveal card inspired by Aceternity UI's Evervault Card.
///
/// Displays a hairline-bordered card with optional corner `+` crosshairs and a
/// centered frosted badge. Hovering illuminates a radial gradient mask over a
/// dense alphanumeric cipher field that regenerates smoothly as the pointer
/// moves.
class EvervaultCard extends StatefulWidget {
  const EvervaultCard({
    super.key,
    this.text = 'hover',
    this.child,
    this.width = 320.0,
    this.height = 320.0,
    this.maskRadius = 220.0,
    this.gradientColors = const [
      Color(0xFF10B981),
      Color(0xFF3B82F6),
      Color(0xFF6366F1),
    ],
    this.showCrosshairs = true,
    this.borderRadius = 20.0,
    this.badgeSize = 148.0,
    this.backgroundColor,
    this.borderColor,
    this.textStyle,
    this.padding = const EdgeInsets.all(16.0),
  });

  /// Centered label shown inside the circular frosted badge.
  final String text;

  /// Optional custom center widget replacing the default circular frosted badge.
  final Widget? child;

  /// Optional fixed card width. If null, expands to available width.
  final double? width;

  /// Optional fixed card height. If null, defaults to [width] or `320.0`.
  final double? height;

  /// Radius of the cursor-centered radial reveal mask.
  final double maskRadius;

  /// Gradient colors illuminating the cipher field beneath the mask.
  final List<Color> gradientColors;

  /// Whether to render the iconic `+` corner crosshair markers.
  final bool showCrosshairs;

  /// Inner card corner radius.
  final double borderRadius;

  /// Diameter of the centered circular frosted badge.
  final double badgeSize;

  /// Optional background color override.
  final Color? backgroundColor;

  /// Optional hairline border color override.
  final Color? borderColor;

  /// Optional text style for [text].
  final TextStyle? textStyle;

  /// Padding between outer crosshair frame and inner cipher surface.
  final EdgeInsetsGeometry padding;

  @override
  State<EvervaultCard> createState() => _EvervaultCardState();
}

class _EvervaultCardState extends State<EvervaultCard>
    with SingleTickerProviderStateMixin {
  static const _alphabet =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';

  late final AnimationController _hoverController;
  final math.Random _random = math.Random();
  late String _cipherText;

  Offset _pointer = Offset.zero;
  Offset _lastRegenPointer = Offset.zero;
  bool _hasPointer = false;
  bool _isHovering = false;

  @override
  void initState() {
    super.initState();
    _cipherText = _generateCipher(1800);
    _hoverController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
  }

  @override
  void didUpdateWidget(EvervaultCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.maskRadius != widget.maskRadius ||
        oldWidget.gradientColors != widget.gradientColors ||
        oldWidget.showCrosshairs != widget.showCrosshairs) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _hoverController.dispose();
    super.dispose();
  }

  String _generateCipher(int length) {
    final buffer = StringBuffer();
    for (var i = 0; i < length; i++) {
      buffer.write(_alphabet[_random.nextInt(_alphabet.length)]);
    }
    return buffer.toString();
  }

  void _onPointerMove(Offset localPosition) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final movedEnough =
        (localPosition - _lastRegenPointer).distance >= 8.0 || !_hasPointer;

    setState(() {
      _pointer = localPosition;
      _hasPointer = true;
      _isHovering = true;
      if (movedEnough && !disableAnimations) {
        _lastRegenPointer = localPosition;
        _cipherText = _generateCipher(1800);
      }
    });

    if (_hoverController.status != AnimationStatus.forward &&
        _hoverController.value < 1.0) {
      if (disableAnimations) {
        _hoverController.value = 1.0;
      } else {
        _hoverController.forward();
      }
    }
  }

  void _onPointerExit() {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_isHovering) {
      setState(() => _isHovering = false);
    }
    if (disableAnimations) {
      _hoverController.value = 0.0;
    } else {
      _hoverController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final effectiveBg = backgroundColorOrTheme(theme);
    final effectiveBorder = widget.borderColor ?? theme.border;
    final colors = widget.gradientColors.length >= 2
        ? widget.gradientColors
        : const [Color(0xFF10B981), Color(0xFF3B82F6), Color(0xFF6366F1)];

    return SizedBox(
      width: widget.width,
      height: widget.height ?? widget.width ?? 320.0,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: effectiveBg,
                border: Border.all(color: effectiveBorder, width: 1.0),
              ),
              child: Padding(
                padding: widget.padding,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final size = constraints.biggest;
                    final center = Offset(size.width / 2, size.height / 2);
                    final activePointer = _hasPointer ? _pointer : center;

                    return MouseRegion(
                      cursor: SystemMouseCursors.basic,
                      onEnter: (e) => _onPointerMove(e.localPosition),
                      onHover: (e) => _onPointerMove(e.localPosition),
                      onExit: (_) => _onPointerExit(),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanDown: (d) => _onPointerMove(d.localPosition),
                        onPanUpdate: (d) => _onPointerMove(d.localPosition),
                        onPanEnd: (_) => _onPointerExit(),
                        onPanCancel: _onPointerExit,
                        child: ClipRRect(
                          borderRadius:
                              BorderRadius.circular(widget.borderRadius),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              AnimatedBuilder(
                                animation: _hoverController,
                                builder: (context, _) {
                                  final t = (!_isHovering &&
                                          _hoverController.value <= 0.001)
                                      ? 0.0
                                      : Curves.easeOutCubic
                                          .transform(_hoverController.value);
                                  if (t <= 0.001) {
                                    return const SizedBox.shrink();
                                  }
                                  return Opacity(
                                    opacity: t.clamp(0.0, 1.0),
                                    child: CustomPaint(
                                      painter: _EvervaultCipherPainter(
                                        cipherText: _cipherText,
                                        pointer: activePointer,
                                        maskRadius: widget.maskRadius,
                                        revealOpacity: 1.0,
                                        gradientColors: colors,
                                        isDark: theme.isDark,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              Center(
                                child: widget.child ??
                                    _EvervaultCenterBadge(
                                      text: widget.text,
                                      size: widget.badgeSize,
                                      surfaceColor: effectiveBg,
                                      textStyle: widget.textStyle,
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
            ),
          ),
          if (widget.showCrosshairs) ...[
            Positioned(
              top: -7,
              left: -7,
              child: _CrosshairIcon(color: theme.foreground),
            ),
            Positioned(
              top: -7,
              right: -7,
              child: _CrosshairIcon(color: theme.foreground),
            ),
            Positioned(
              bottom: -7,
              left: -7,
              child: _CrosshairIcon(color: theme.foreground),
            ),
            Positioned(
              bottom: -7,
              right: -7,
              child: _CrosshairIcon(color: theme.foreground),
            ),
          ],
        ],
      ),
    );
  }

  Color backgroundColorOrTheme(BitsThemeData theme) {
    return widget.backgroundColor ?? theme.surface;
  }
}

class _EvervaultCenterBadge extends StatelessWidget {
  const _EvervaultCenterBadge({
    required this.text,
    required this.size,
    required this.surfaceColor,
    this.textStyle,
  });

  final String text;
  final double size;
  final Color surfaceColor;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final haloDiameter = size * 1.28;

    return Container(
      width: haloDiameter,
      height: haloDiameter,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            surfaceColor.withValues(alpha: 0.92),
            surfaceColor.withValues(alpha: 0.92),
            surfaceColor.withValues(alpha: 0.62),
            surfaceColor.withValues(alpha: 0.22),
            surfaceColor.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.45, 0.68, 0.86, 1.0],
        ),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: textStyle ??
            TextStyle(
              color: theme.foreground,
              fontSize: 32,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
            ),
      ),
    );
  }
}

class _CrosshairIcon extends StatelessWidget {
  const _CrosshairIcon({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        width: 14,
        height: 14,
        child: CustomPaint(
          painter: _CrosshairPainter(color: color.withValues(alpha: 0.65)),
        ),
      ),
    );
  }
}

class _CrosshairPainter extends CustomPainter {
  const _CrosshairPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round;

    final cx = size.width / 2;
    final cy = size.height / 2;
    canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), paint);
    canvas.drawLine(Offset(0, cy), Offset(size.width, cy), paint);
  }

  @override
  bool shouldRepaint(_CrosshairPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _EvervaultCipherPainter extends CustomPainter {
  const _EvervaultCipherPainter({
    required this.cipherText,
    required this.pointer,
    required this.maskRadius,
    required this.revealOpacity,
    required this.gradientColors,
    required this.isDark,
  });

  final String cipherText;
  final Offset pointer;
  final double maskRadius;
  final double revealOpacity;
  final List<Color> gradientColors;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (revealOpacity <= 0.005 || size.isEmpty) return;

    final rect = Offset.zero & size;
    final radius = maskRadius.clamp(40.0, math.max(size.width, size.height) * 2);

    // Layer with radial gradient mask centered on the cursor.
    canvas.saveLayer(rect, Paint());

    // 1. Vibrant gradient backdrop.
    final gradientPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: gradientColors
            .map((c) => c.withValues(alpha: 0.92 * revealOpacity))
            .toList(growable: false),
      ).createShader(rect);
    canvas.drawRect(rect, gradientPaint);

    // 2. Crisp monospace cipher grid overlaid on top.
    final paragraphStyle = ui.ParagraphStyle(
      fontFamily: 'monospace',
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      height: 1.15,
    );
    final textStyle = ui.TextStyle(
      color: Colors.white.withValues(alpha: 0.92 * revealOpacity),
      fontFamily: 'monospace',
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.35,
    );
    final builder = ui.ParagraphBuilder(paragraphStyle)
      ..pushStyle(textStyle)
      ..addText(cipherText);
    final paragraph = builder.build()
      ..layout(ui.ParagraphConstraints(width: size.width + 12));

    canvas.drawParagraph(paragraph, const Offset(-2, -2));

    // 3. Apply radial alpha mask centered at the pointer.
    final maskPaint = Paint()
      ..blendMode = BlendMode.dstIn
      ..shader = ui.Gradient.radial(
        pointer,
        radius,
        [
          Colors.white,
          Colors.white.withValues(alpha: 0.85),
          Colors.white.withValues(alpha: 0.25),
          Colors.transparent,
        ],
        const [0.0, 0.35, 0.72, 1.0],
      );
    canvas.drawRect(rect, maskPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_EvervaultCipherPainter oldDelegate) {
    return oldDelegate.cipherText != cipherText ||
        oldDelegate.pointer != pointer ||
        oldDelegate.maskRadius != maskRadius ||
        oldDelegate.revealOpacity != revealOpacity ||
        oldDelegate.gradientColors != gradientColors ||
        oldDelegate.isDark != isDark;
  }
}
