import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Scroll-driven 3D MacBook Pro lid-unfold showcase inspired by Aceternity UI's
/// Macbook Scroll (Fey.com).
///
/// Renders a precision-crafted MacBook Pro aluminum chassis, keyboard deck,
/// speaker grilles, Force Touch trackpad, and hinged display lid.
///
/// Provide [progress] (`0.0..1.0`) for direct external or Playground scrubbing,
/// or omit [progress] to drive the animation smoothly via an internal
/// scrollable container.
class MacbookScroll extends StatefulWidget {
  const MacbookScroll({
    super.key,
    this.title,
    this.screenChild,
    this.badge,
    this.progress,
    this.showGradient = true,
    this.lidColor,
    this.height = 560.0,
  });

  /// Headline widget displayed above the MacBook. Gently rises and fades as
  /// scroll progresses. When null, a clean default headline is rendered.
  final Widget? title;

  /// Custom widget rendered inside the MacBook screen. When null, a built-in
  /// Fey/Linear-inspired precision analytics dashboard is rendered.
  final Widget? screenChild;

  /// Optional corner badge widget anchored at the bottom-left of the MacBook
  /// palm rest.
  final Widget? badge;

  /// Optional manual animation progress in `[0.0, 1.0]`.
  ///
  /// When non-null, the internal scroll container is bypassed and [progress]
  /// directly drives lid unfolding, screen elevation, and headline parallax.
  final double? progress;

  /// Whether to render the subtle ambient radial glow beneath the MacBook base.
  final bool showGradient;

  /// Override color for the aluminum lid outer rim & base chassis.
  final Color? lidColor;

  /// Viewport height when using the internal scrollable container or when
  /// unconstrained vertically.
  final double height;

  @override
  State<MacbookScroll> createState() => _MacbookScrollState();
}

class _MacbookScrollState extends State<MacbookScroll> {
  ScrollController? _scrollController;
  double _scrollProgress = 0.0;

  @override
  void initState() {
    super.initState();
    if (widget.progress == null) {
      _initScrollController();
    }
  }

  void _initScrollController() {
    _scrollController?.removeListener(_handleScroll);
    _scrollController?.dispose();
    _scrollController = ScrollController()..addListener(_handleScroll);
  }

  void _handleScroll() {
    final controller = _scrollController;
    if (controller == null || !controller.hasClients) return;
    final maxExtent = controller.position.maxScrollExtent;
    final next = maxExtent <= 0.0
        ? 0.0
        : (controller.offset / maxExtent).clamp(0.0, 1.0);
    if ((next - _scrollProgress).abs() > 0.0005) {
      setState(() => _scrollProgress = next);
    }
  }

  @override
  void didUpdateWidget(MacbookScroll oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != null && widget.progress == null) {
      _scrollProgress = 0.0;
      _initScrollController();
    } else if (oldWidget.progress == null && widget.progress != null) {
      _scrollController?.removeListener(_handleScroll);
      _scrollController?.dispose();
      _scrollController = null;
    }
  }

  @override
  void dispose() {
    _scrollController?.removeListener(_handleScroll);
    _scrollController?.dispose();
    super.dispose();
  }

  double _effectiveProgress(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.progress != null) {
      return widget.progress!.clamp(0.0, 1.0);
    }
    if (disableAnimations) return 0.55;
    return _scrollProgress.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final bits = BitsTheme.of(context);
    final t = _effectiveProgress(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : widget.height;
        final viewportWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 760.0;

        final stage = _MacbookStage(
          width: viewportWidth,
          height: viewportHeight,
          progress: t,
          title: widget.title,
          screenChild: widget.screenChild,
          badge: widget.badge,
          showGradient: widget.showGradient,
          lidColor: widget.lidColor,
          bits: bits,
          showScrollHint: widget.progress == null && t < 0.06,
        );

        if (widget.progress != null) {
          return SizedBox(
            width: viewportWidth,
            height: viewportHeight,
            child: ClipRect(child: stage),
          );
        }

        // Scroll-driven mode: sticky visual stage underneath a transparent
        // scrollable track so mouse wheel & touch drag drive `0 -> 1` cleanly.
        return SizedBox(
          width: viewportWidth,
          height: viewportHeight,
          child: ClipRect(
            child: Stack(
              children: [
                Positioned.fill(child: stage),
                Positioned.fill(
                  child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(
                      scrollbars: false,
                    ),
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      child: SizedBox(
                        width: viewportWidth,
                        height: viewportHeight * 2.4,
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
  }
}

class _MacbookStage extends StatelessWidget {
  const _MacbookStage({
    required this.width,
    required this.height,
    required this.progress,
    required this.title,
    required this.screenChild,
    required this.badge,
    required this.showGradient,
    required this.lidColor,
    required this.bits,
    required this.showScrollHint,
  });

  final double width;
  final double height;
  final double progress;
  final Widget? title;
  final Widget? screenChild;
  final Widget? badge;
  final bool showGradient;
  final Color? lidColor;
  final BitsThemeData bits;
  final bool showScrollHint;

  @override
  Widget build(BuildContext context) {
    // Two-stage choreography matching Aceternity UI's MacbookScroll:
    // Stage 1 (0.0 -> 0.42): Lid unfolds from -34 deg to 0 deg, title rises.
    // Stage 2 (0.35 -> 1.0): Screen card detaches smoothly forward & scales up.
    final unfoldT = Curves.easeOutCubic.transform(
      (progress / 0.42).clamp(0.0, 1.0),
    );
    final popT = Curves.easeInOutCubic.transform(
      ((progress - 0.30) / 0.70).clamp(0.0, 1.0),
    );

    final laptopWidth = math.min(width * 0.84, 540.0).clamp(260.0, 540.0);
    final lidHeight = laptopWidth * 0.62;
    final baseHeight = laptopWidth * 0.56;

    // Fit nicely inside the viewport height.
    final totalNaturalHeight = lidHeight + baseHeight + 100.0;
    final fitScale = (height / totalNaturalHeight).clamp(0.55, 1.05);

    // Lid rotateX: starts tilted backward (-34°) and unfolds to flat (0°).
    final lidRotateXDeg = -34.0 * (1.0 - unfoldT);
    final lidRotateXRad = lidRotateXDeg * math.pi / 180.0;

    // Screen card forward float & slight scale toward viewer.
    final screenTranslateY = popT * (baseHeight * 0.62);
    final screenScale = 1.0 + popT * 0.14;

    // Headline parallax lift & fade.
    final titleTranslateY = -progress * 48.0;
    final titleOpacity = (1.0 - progress * 1.45).clamp(0.0, 1.0);

    // Chassis colors adapting cleanly to Light & Dark modes.
    final chassisBase = lidColor ??
        (bits.isDark ? const Color(0xFF27272A) : const Color(0xFFD4D4D8));
    final chassisHighlight = lidColor != null
        ? Color.lerp(lidColor!, Colors.white, 0.22)!
        : (bits.isDark ? const Color(0xFF3F3F46) : const Color(0xFFECEEF2));
    final chassisShadow = lidColor != null
        ? Color.lerp(lidColor!, Colors.black, 0.45)!
        : (bits.isDark ? const Color(0xFF141417) : const Color(0xFFA1A1AA));

    final lidMatrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0014)
      ..rotateX(lidRotateXRad);

    final screenPopMatrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0012)
      ..translateByDouble(0.0, screenTranslateY, 0.0, 1.0)
      ..scaleByDouble(screenScale, screenScale, 1.0, 1.0);

    final titleWidget = title ??
        Text(
          'Precision craft.\nUnfolds as you scroll.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: (28.0 * fitScale).clamp(18.0, 30.0),
            fontWeight: FontWeight.w700,
            height: 1.15,
            letterSpacing: -0.7,
            color: bits.foreground,
          ),
        );

    return Stack(
      alignment: Alignment.center,
      children: [
        if (showGradient)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.0, 0.22),
                    radius: 0.82,
                    colors: [
                      bits.primary.withValues(alpha: bits.isDark ? 0.16 : 0.10),
                      bits.accent.withValues(alpha: bits.isDark ? 0.06 : 0.04),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.48, 1.0],
                  ),
                ),
              ),
            ),
          ),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Headline
            Transform.translate(
              offset: Offset(0, titleTranslateY),
              child: Opacity(
                opacity: titleOpacity,
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    bottom: 18.0 * fitScale,
                  ),
                  child: titleWidget,
                ),
              ),
            ),

            // MacBook Assembly scaled cleanly in both layout and paint
            SizedBox(
              width: laptopWidth * fitScale,
              height: (lidHeight + baseHeight + 14.0) * fitScale,
              child: FittedBox(
                fit: BoxFit.contain,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: laptopWidth,
                  height: lidHeight + baseHeight + 14.0,
                  child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    // 1. Aluminum Keyboard Base (sits underneath the detached screen)
                    Positioned(
                      top: lidHeight - 2.0,
                      child: _MacbookBase(
                        width: laptopWidth,
                        height: baseHeight,
                        chassisBase: chassisBase,
                        chassisHighlight: chassisHighlight,
                        chassisShadow: chassisShadow,
                        isDark: bits.isDark,
                        badge: badge,
                      ),
                    ),

                    // 2. Hinged Lid Frame
                    Positioned(
                      top: 0,
                      child: Transform(
                        alignment: Alignment.bottomCenter,
                        transform: lidMatrix,
                        child: _MacbookLidBezel(
                          width: laptopWidth * 0.94,
                          height: lidHeight,
                          chassisHighlight: chassisHighlight,
                          chassisBase: chassisBase,
                          showEmptyWell: popT > 0.02,
                        ),
                      ),
                    ),

                    // 3. Active Screen Canvas (unfolds with lid, then detaches forward!)
                    Positioned(
                      top: 9.0,
                      child: Transform(
                        alignment: Alignment.bottomCenter,
                        transform: lidMatrix,
                        child: Transform(
                          alignment: Alignment.center,
                          transform: screenPopMatrix,
                          child: Container(
                            width: laptopWidth * 0.94 - 18.0,
                            height: lidHeight - 20.0,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                8.0 + popT * 6.0,
                              ),
                              color: const Color(0xFF0A0B0F),
                              border: Border.all(
                                color: Colors.white.withValues(
                                  alpha: 0.08 + popT * 0.12,
                                ),
                                width: 1.0,
                              ),
                              boxShadow: [
                                if (popT > 0.01)
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: 0.42 * popT,
                                    ),
                                    blurRadius: 28.0 * popT,
                                    spreadRadius: 2.0 * popT,
                                    offset: Offset(0, 14.0 * popT),
                                  ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                screenChild ??
                                    _DefaultMacbookDashboard(bits: bits),
                                // Subtle glass display reflection
                                IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Colors.white.withValues(
                                            alpha: 0.07 * (1.0 - unfoldT * 0.5),
                                          ),
                                          Colors.transparent,
                                          Colors.transparent,
                                        ],
                                        stops: const [0.0, 0.42, 1.0],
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
                  ],
                ),
              ),
            ),
            ),
          ],
        ),

        // Subtle scroll hint when in interactive scroll mode at progress == 0
        if (showScrollHint)
          Positioned(
            bottom: 12,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: bits.surfaceElevated.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: bits.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.mouse_outlined,
                      size: 13,
                      color: bits.mutedForeground,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Scroll to unfold',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: bits.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MacbookLidBezel extends StatelessWidget {
  const _MacbookLidBezel({
    required this.width,
    required this.height,
    required this.chassisHighlight,
    required this.chassisBase,
    required this.showEmptyWell,
  });

  final double width;
  final double height;
  final Color chassisHighlight;
  final Color chassisBase;
  final bool showEmptyWell;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF09090B),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(16.0),
          bottom: Radius.circular(6.0),
        ),
        border: Border.all(
          color: chassisHighlight.withValues(alpha: 0.65),
          width: 2.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          // Dark inset screen recess visible once screen detaches forward
          if (showEmptyWell)
            Positioned.fill(
              child: Container(
                margin: const EdgeInsets.all(8.0),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E0F13),
                  borderRadius: BorderRadius.circular(8.0),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.05),
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.laptop_mac,
                    size: 28,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
              ),
            ),
          // Camera notch bar at top center
          Container(
            width: width * 0.16,
            height: 11.0,
            decoration: const BoxDecoration(
              color: Color(0xFF09090B),
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(6.0),
              ),
            ),
            child: Center(
              child: Container(
                width: 4.5,
                height: 4.5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF1D2A3A),
                  border: Border.all(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.35),
                    width: 0.6,
                  ),
                ),
              ),
            ),
          ),
          // Subtle bottom bezel metallic rim
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 3.5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: chassisBase,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(5.0),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MacbookBase extends StatelessWidget {
  const _MacbookBase({
    required this.width,
    required this.height,
    required this.chassisBase,
    required this.chassisHighlight,
    required this.chassisShadow,
    required this.isDark,
    required this.badge,
  });

  final double width;
  final double height;
  final Color chassisBase;
  final Color chassisHighlight;
  final Color chassisShadow;
  final bool isDark;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    // Slight perspective trapezoid slant on the MacBook deck.
    final deckMatrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0012)
      ..rotateX(0.32);

    return Transform(
      alignment: Alignment.topCenter,
      transform: deckMatrix,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(8.0),
            bottom: Radius.circular(18.0),
          ),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              chassisHighlight,
              chassisBase,
              chassisShadow,
            ],
            stops: const [0.0, 0.25, 1.0],
          ),
          border: Border.all(
            color: chassisHighlight.withValues(alpha: 0.5),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.24),
              blurRadius: 34,
              spreadRadius: -4,
              offset: const Offset(0, 22),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Precision-painted hinge, speaker grilles, QWERTY keyboard, trackpad & thumb notch
            Positioned.fill(
              child: CustomPaint(
                painter: _MacbookKeyboardDeckPainter(
                  isDark: isDark,
                  chassisBase: chassisBase,
                  chassisShadow: chassisShadow,
                ),
              ),
            ),
            if (badge != null)
              Positioned(
                left: 16,
                bottom: 14,
                child: badge!,
              ),
          ],
        ),
      ),
    );
  }
}

class _MacbookKeyboardDeckPainter extends CustomPainter {
  const _MacbookKeyboardDeckPainter({
    required this.isDark,
    required this.chassisBase,
    required this.chassisShadow,
  });

  final bool isDark;
  final Color chassisBase;
  final Color chassisShadow;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Dark brushed aluminum hinge bar at top center
    final hingeRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, 0, w * 0.72, 9.0),
      const Radius.circular(2.5),
    );
    canvas.drawRRect(
      hingeRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF09090B), Color(0xFF27272A), Color(0xFF09090B)],
        ).createShader(hingeRect.outerRect),
    );

    // 2. Left & right speaker grilles (dot matrix)
    final speakerDotPaint = Paint()
      ..color = Colors.black.withValues(alpha: isDark ? 0.48 : 0.28);
    final speakerTop = h * 0.09;
    final speakerHeight = h * 0.44;
    final speakerWidth = w * 0.055;
    _drawSpeakerGrille(
      canvas,
      Rect.fromLTWH(w * 0.032, speakerTop, speakerWidth, speakerHeight),
      speakerDotPaint,
    );
    _drawSpeakerGrille(
      canvas,
      Rect.fromLTWH(
        w - w * 0.032 - speakerWidth,
        speakerTop,
        speakerWidth,
        speakerHeight,
      ),
      speakerDotPaint,
    );

    // 3. Recessed keyboard well
    final wellRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.105, h * 0.08, w * 0.79, h * 0.47),
      const Radius.circular(6.0),
    );
    canvas.drawRRect(
      wellRect,
      Paint()..color = const Color(0xFF0A0A0D),
    );

    // 4. Precision 6-row MacBook Pro keyboard
    final inner = wellRect.outerRect.deflate(4.0);
    const rowWeights = [
      [1.3, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.1],
      [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.6],
      [1.5, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.1],
      [1.8, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.8],
      [2.2, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 2.4],
      [1.0, 1.0, 1.0, 1.3, 5.2, 1.3, 1.0, 1.0, 1.0, 1.0],
    ];

    const gap = 2.6;
    final rowH = (inner.height - gap * (rowWeights.length - 1)) /
        rowWeights.length;

    final keyFill = Paint()..color = const Color(0xFF1A1B1F);
    final keyRim = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;
    final touchIdRim = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    for (var r = 0; r < rowWeights.length; r++) {
      final weights = rowWeights[r];
      final totalWeight = weights.fold<double>(0, (a, b) => a + b);
      final usableW = inner.width - gap * (weights.length - 1);
      var x = inner.left;
      final y = inner.top + r * (rowH + gap);

      for (var c = 0; c < weights.length; c++) {
        final kw = (weights[c] / totalWeight) * usableW;
        final keyRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, kw, rowH),
          const Radius.circular(2.5),
        );
        canvas.drawRRect(keyRect, keyFill);
        canvas.drawRRect(keyRect, keyRim);

        // Touch ID ring on top-right key
        if (r == 0 && c == weights.length - 1) {
          canvas.drawCircle(
            keyRect.center,
            math.min(kw, rowH) * 0.28,
            touchIdRim,
          );
        }
        x += kw + gap;
      }
    }

    // 5. Force Touch Trackpad
    final trackpadRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.31, h * 0.59, w * 0.38, h * 0.33),
      const Radius.circular(8.0),
    );
    canvas.drawRRect(
      trackpadRect,
      Paint()
        ..color = isDark
            ? Colors.black.withValues(alpha: 0.24)
            : Colors.white.withValues(alpha: 0.28),
    );
    canvas.drawRRect(
      trackpadRect,
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.45 : 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // 6. Front lip thumb-notch cutout
    final notchRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.43, h - 6.0, w * 0.14, 6.0),
      topLeft: const Radius.circular(4.0),
      topRight: const Radius.circular(4.0),
    );
    canvas.drawRRect(
      notchRect,
      Paint()..color = chassisShadow.withValues(alpha: 0.85),
    );
  }

  void _drawSpeakerGrille(Canvas canvas, Rect rect, Paint paint) {
    const cols = 4;
    const rows = 16;
    final dx = rect.width / (cols - 1);
    final dy = rect.height / (rows - 1);
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        canvas.drawCircle(
          Offset(rect.left + c * dx, rect.top + r * dy),
          0.9,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_MacbookKeyboardDeckPainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.chassisBase != chassisBase ||
        oldDelegate.chassisShadow != chassisShadow;
  }
}

/// Built-in Linear/Fey-inspired dark precision dashboard displayed on the
/// MacBook screen when [MacbookScroll.screenChild] is omitted.
class _DefaultMacbookDashboard extends StatelessWidget {
  const _DefaultMacbookDashboard({required this.bits});

  final BitsThemeData bits;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0C0E14), Color(0xFF07080C)],
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top window bar
          Row(
            children: [
              _TrafficDot(const Color(0xFFFF5F57)),
              const SizedBox(width: 5),
              _TrafficDot(const Color(0xFFFEBC2E)),
              const SizedBox(width: 5),
              _TrafficDot(const Color(0xFF28C840)),
              const SizedBox(width: 12),
              Text(
                'Pulse Analytics · Live',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.65),
                  letterSpacing: 0.2,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: const Color(0xFF10B981).withValues(alpha: 0.35),
                  ),
                ),
                child: const Text(
                  '+18.4%',
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF34D399),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Metric cards row
          Row(
            children: const [
              Expanded(
                child: _MiniMetricTile(
                  label: 'MRR',
                  value: r'$142.8K',
                  accent: Color(0xFF6366F1),
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: _MiniMetricTile(
                  label: 'Latency',
                  value: '11.4 ms',
                  accent: Color(0xFF38BDF8),
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: _MiniMetricTile(
                  label: 'Uptime',
                  value: '99.99%',
                  accent: Color(0xFF34D399),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Sparkline chart panel
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.03),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
              ),
              child: CustomPaint(
                painter: _DashboardSparklinePainter(
                  lineColor: bits.primary,
                  accentColor: bits.accent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrafficDot extends StatelessWidget {
  const _TrafficDot(this.color);
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6.5,
      height: 6.5,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _MiniMetricTile extends StatelessWidget {
  const _MiniMetricTile({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 8.5,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardSparklinePainter extends CustomPainter {
  const _DashboardSparklinePainter({
    required this.lineColor,
    required this.accentColor,
  });

  final Color lineColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle horizontal grid lines
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 0.7;
    for (var i = 1; i <= 3; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    const points = [
      0.78,
      0.72,
      0.75,
      0.62,
      0.58,
      0.64,
      0.46,
      0.42,
      0.48,
      0.32,
      0.26,
      0.18,
    ];

    final path = Path();
    final fillPath = Path();
    final dx = size.width / (points.length - 1);

    for (var i = 0; i < points.length; i++) {
      final x = i * dx;
      final y = size.height * points[i];
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        final prevX = (i - 1) * dx;
        final prevY = size.height * points[i - 1];
        final midX = (prevX + x) * 0.5;
        path.cubicTo(midX, prevY, midX, y, x, y);
        fillPath.cubicTo(midX, prevY, midX, y, x, y);
      }
    }
    fillPath
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lineColor.withValues(alpha: 0.34),
            accentColor.withValues(alpha: 0.02),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [lineColor, accentColor],
        ).createShader(Offset.zero & size),
    );

    // Highlight active dot at end
    final lastOffset = Offset(size.width, size.height * points.last);
    canvas.drawCircle(
      lastOffset,
      5.0,
      Paint()..color = accentColor.withValues(alpha: 0.28),
    );
    canvas.drawCircle(lastOffset, 2.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_DashboardSparklinePainter oldDelegate) {
    return oldDelegate.lineColor != lineColor ||
        oldDelegate.accentColor != accentColor;
  }
}
