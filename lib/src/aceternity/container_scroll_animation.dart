import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Perspective tablet scroll reveal inspired by Aceternity UI's
/// Container Scroll Animation.
///
/// Displays a bold centered [titleComponent] above a dark metallic tablet bezel
/// housing [child]. As scroll progress advances from `0.0` to `1.0`, the tablet
/// rotates smoothly from a backward `20°` 3D tilt (`rotateX`) down to `0°` flat
/// while gently scaling and lifting the headline.
///
/// Supply [progress] (`0.0..1.0`) for direct live scrubbing in Playgrounds, or
/// leave [progress] null to drive the animation via an internal scroll track.
class ContainerScrollAnimation extends StatefulWidget {
  const ContainerScrollAnimation({
    super.key,
    this.titleComponent,
    required this.child,
    this.progress,
    this.height = 560.0,
    this.maxTiltDegrees = 20.0,
    this.titleLiftDistance = 54.0,
    this.bezelColor,
    this.borderColor,
  });

  /// Centered header displayed above the 3D tablet frame. When null, a default
  /// bold editorial headline is shown.
  final Widget? titleComponent;

  /// Content rendered inside the tablet's recessed inner display screen.
  final Widget child;

  /// Optional manual progress in `[0.0, 1.0]`. When null, an internal
  /// scrollable container drives the animation smoothly.
  final double? progress;

  /// Viewport height when vertically unconstrained or in internal-scroll mode.
  final double height;

  /// Initial backward 3D tilt angle in degrees (default `20.0`).
  final double maxTiltDegrees;

  /// Vertical distance in logical pixels that [titleComponent] lifts as
  /// progress moves from `0.0` to `1.0`.
  final double titleLiftDistance;

  /// Override color for the outer metallic tablet chassis.
  final Color? bezelColor;

  /// Override color for the metallic outer frame border.
  final Color? borderColor;

  @override
  State<ContainerScrollAnimation> createState() =>
      _ContainerScrollAnimationState();
}

class _ContainerScrollAnimationState extends State<ContainerScrollAnimation> {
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
  void didUpdateWidget(ContainerScrollAnimation oldWidget) {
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
    if (disableAnimations) return 1.0;
    return _scrollProgress.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final bits = BitsTheme.of(context);
    final t = _effectiveProgress(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 820.0;
        final viewportHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : widget.height;
        final isCompact = viewportWidth < 540.0;

        final stage = _TabletScrollStage(
          width: viewportWidth,
          height: viewportHeight,
          isCompact: isCompact,
          progress: t,
          titleComponent: widget.titleComponent,
          maxTiltDegrees: widget.maxTiltDegrees,
          titleLiftDistance: widget.titleLiftDistance,
          bezelColor: widget.bezelColor,
          borderColor: widget.borderColor,
          bits: bits,
          showScrollHint: widget.progress == null && t < 0.06,
          child: widget.child,
        );

        if (widget.progress != null) {
          return SizedBox(
            width: viewportWidth,
            height: viewportHeight,
            child: ClipRect(child: stage),
          );
        }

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
                        height: viewportHeight * 2.1,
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

class _TabletScrollStage extends StatelessWidget {
  const _TabletScrollStage({
    required this.width,
    required this.height,
    required this.isCompact,
    required this.progress,
    required this.titleComponent,
    required this.child,
    required this.maxTiltDegrees,
    required this.titleLiftDistance,
    required this.bezelColor,
    required this.borderColor,
    required this.bits,
    required this.showScrollHint,
  });

  final double width;
  final double height;
  final bool isCompact;
  final double progress;
  final Widget? titleComponent;
  final Widget child;
  final double maxTiltDegrees;
  final double titleLiftDistance;
  final Color? bezelColor;
  final Color? borderColor;
  final BitsThemeData bits;
  final bool showScrollHint;

  @override
  Widget build(BuildContext context) {
    final eased = Curves.easeOutCubic.transform(progress);

    // 20° -> 0° backward tilt matching Aceternity UI's exact rotateX range.
    final rotateXDeg = maxTiltDegrees * (1.0 - eased);
    final rotateXRad = rotateXDeg * math.pi / 180.0;

    // Desktop starts at 1.05 -> 1.0; compact gently grows 0.88 -> 0.98.
    final scaleStart = isCompact ? 0.88 : 1.05;
    final scaleEnd = isCompact ? 0.98 : 1.0;
    final scale = scaleStart + (scaleEnd - scaleStart) * eased;

    // Title lifts gracefully upward as the tablet flattens.
    final titleOffsetY = -titleLiftDistance * eased;

    final frameWidth = math.min(width * 0.88, 720.0);
    final frameHeight = math.min(height * 0.62, frameWidth * 0.62);

    final effectiveBezel = bezelColor ?? const Color(0xFF222224);
    final effectiveBorder = borderColor ?? const Color(0xFF6C6C72);

    final tabletMatrix = Matrix4.identity()
      ..setEntry(3, 2, 0.00105)
      ..rotateX(rotateXRad)
      ..scaleByDouble(scale, scale, 1.0, 1.0);

    final header = titleComponent ??
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Unleash the power of',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: isCompact ? 18 : 22,
                fontWeight: FontWeight.w500,
                color: bits.mutedForeground,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Scroll Animations',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: isCompact ? 30 : 42,
                fontWeight: FontWeight.w800,
                height: 1.06,
                letterSpacing: -1.1,
                color: bits.foreground,
              ),
            ),
          ],
        );

    return Stack(
      alignment: Alignment.center,
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Centered lifting headline
            Transform.translate(
              offset: Offset(0, titleOffsetY),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: header,
              ),
            ),
            SizedBox(height: isCompact ? 16 : 22),

            // 3D Metallic Tablet Bezel
            Transform(
              alignment: Alignment.center,
              transform: tabletMatrix,
              child: Container(
                width: frameWidth,
                height: frameHeight,
                padding: EdgeInsets.all(isCompact ? 8.0 : 12.0),
                decoration: BoxDecoration(
                  color: effectiveBezel,
                  borderRadius: BorderRadius.circular(28.0),
                  border: Border.all(
                    color: effectiveBorder,
                    width: 3.5,
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color.lerp(effectiveBezel, Colors.white, 0.08)!,
                      effectiveBezel,
                      Color.lerp(effectiveBezel, Colors.black, 0.25)!,
                    ],
                  ),
                  boxShadow: [
                    // Signature Aceternity multi-stop deep tablet shadow
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: (bits.isDark ? 0.55 : 0.28) *
                            (0.75 + 0.25 * (1.0 - eased)),
                      ),
                      blurRadius: 36.0 + 18.0 * (1.0 - eased),
                      spreadRadius: -4.0,
                      offset: Offset(0, 22.0 + 18.0 * (1.0 - eased)),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: bits.isDark ? 0.35 : 0.12,
                      ),
                      blurRadius: 12.0,
                      offset: const Offset(0, 6.0),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // Inner screen well
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: bits.isDark
                              ? const Color(0xFF0E0F13)
                              : bits.surface,
                          borderRadius: BorderRadius.circular(18.0),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                            width: 1.0,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: child,
                      ),
                    ),
                    // Subtle top specular sheen fading as tablet flattens
                    Positioned.fill(
                      child: IgnorePointer(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18.0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withValues(
                                    alpha: 0.09 * (1.0 - eased * 0.65),
                                  ),
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 0.42],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Tiny top-bezel camera dot
                    Positioned(
                      top: 3,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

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
                      Icons.swap_vert_rounded,
                      size: 14,
                      color: bits.mutedForeground,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Scroll to flatten',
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
