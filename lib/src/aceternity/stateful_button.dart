import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Lifecycle phase of [StatefulButton].
enum StatefulButtonPhase {
  idle,
  loading,
  success,
}

/// Morphing async pill CTA button inspired by Aceternity UI's Stateful Button.
///
/// Smoothly animates its pill width, status icon, and label through
/// `idle` → `loading` (crisp rotating ring) → `success` (animated drawing
/// checkmark badge) → back to `idle` with zero unwanted Material hover shadows.
class StatefulButton extends StatefulWidget {
  const StatefulButton({
    super.key,
    this.onPressed,
    this.label = 'Send message',
    this.loadingLabel,
    this.successLabel,
    this.color,
    this.successColor,
    this.foregroundColor,
    this.borderRadius = 999.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
    this.textStyle,
    this.successDuration = const Duration(milliseconds: 1800),
    this.minWidth = 120.0,
    this.onError,
  });

  /// Async action executed on tap. While the returned [Future] is pending, the
  /// button enters the loading phase; upon completion it transitions to success.
  final Future<void> Function()? onPressed;

  /// Resting CTA label displayed in the idle state.
  final String label;

  /// Optional label shown during the loading phase (falls back to [label]).
  final String? loadingLabel;

  /// Optional label shown during the success phase (falls back to [label]).
  final String? successLabel;

  /// Primary pill fill color (defaults to Aceternity's emerald `#10B981`).
  final Color? color;

  /// Pill fill color during the success phase.
  final Color? successColor;

  /// Text and icon foreground color (defaults to crisp white).
  final Color? foregroundColor;

  /// Outer corner radius (defaults to full pill `999.0`).
  final double borderRadius;

  /// Inner content padding.
  final EdgeInsetsGeometry padding;

  /// Optional label text style override.
  final TextStyle? textStyle;

  /// How long the button remains in the success phase before returning to idle.
  final Duration successDuration;

  /// Minimum width of the pill button.
  final double minWidth;

  /// Optional callback invoked if [onPressed] throws an exception.
  final void Function(Object error, StackTrace stackTrace)? onError;

  @override
  State<StatefulButton> createState() => _StatefulButtonState();
}

class _StatefulButtonState extends State<StatefulButton>
    with TickerProviderStateMixin {
  StatefulButtonPhase _phase = StatefulButtonPhase.idle;
  bool _isHovered = false;
  bool _isPressed = false;
  Timer? _resetTimer;

  late final AnimationController _spinController;
  late final AnimationController _checkController;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    );
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 440),
    );
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    _spinController.dispose();
    _checkController.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (widget.onPressed == null || _phase != StatefulButtonPhase.idle) return;

    _resetTimer?.cancel();
    setState(() => _phase = StatefulButtonPhase.loading);
    _spinController.repeat();

    try {
      await widget.onPressed!.call();
      if (!mounted) return;

      _spinController.stop();
      setState(() => _phase = StatefulButtonPhase.success);
      _checkController.forward(from: 0.0);

      _resetTimer = Timer(widget.successDuration, () {
        if (!mounted) return;
        setState(() => _phase = StatefulButtonPhase.idle);
        _checkController.reset();
      });
    } catch (error, stackTrace) {
      _spinController.stop();
      if (mounted) {
        setState(() => _phase = StatefulButtonPhase.idle);
      }
      widget.onError?.call(error, stackTrace);
    }
  }

  String get _currentLabel => switch (_phase) {
        StatefulButtonPhase.idle => widget.label,
        StatefulButtonPhase.loading => widget.loadingLabel ?? widget.label,
        StatefulButtonPhase.success => widget.successLabel ?? widget.label,
      };

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final enabled = widget.onPressed != null;
    final baseColor = widget.color ?? const Color(0xFF10B981);
    final resolvedSuccessColor = widget.successColor ??
        (widget.color == null ? const Color(0xFF059669) : theme.success);
    final activeBg =
        _phase == StatefulButtonPhase.success ? resolvedSuccessColor : baseColor;
    final resolvedFg = widget.foregroundColor ?? Colors.white;

    final effectiveBg = enabled
        ? activeBg
        : activeBg.withValues(alpha: theme.isDark ? 0.42 : 0.48);

    final radius = BorderRadius.circular(widget.borderRadius);
    final outerRingRadius = BorderRadius.circular(widget.borderRadius + 4);
    final showRing = enabled && _isHovered;

    final effectiveTextStyle = TextStyle(
      color: resolvedFg.withValues(alpha: enabled ? 1.0 : 0.72),
      fontSize: 14,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.1,
      height: 1.2,
    ).merge(widget.textStyle);

    final animDuration =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 240);

    return MouseRegion(
      cursor: enabled
          ? (_phase == StatefulButtonPhase.loading
              ? SystemMouseCursors.progress
              : SystemMouseCursors.click)
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() {
        _isHovered = false;
        _isPressed = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled && _phase == StatefulButtonPhase.idle
            ? (_) => setState(() => _isPressed = true)
            : null,
        onTapUp: enabled && _phase == StatefulButtonPhase.idle
            ? (_) => setState(() => _isPressed = false)
            : null,
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: enabled ? _handleTap : null,
        child: AnimatedScale(
          scale: _isPressed ? 0.97 : 1.0,
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: animDuration,
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              borderRadius: outerRingRadius,
              border: Border.all(
                color: showRing
                    ? activeBg.withValues(alpha: 0.72)
                    : activeBg.withValues(alpha: 0.0),
                width: 2.0,
              ),
            ),
            child: AnimatedContainer(
              duration: animDuration,
              curve: Curves.easeOutCubic,
              constraints: BoxConstraints(minWidth: widget.minWidth),
              padding: widget.padding,
              decoration: BoxDecoration(
                color: effectiveBg,
                borderRadius: radius,
              ),
              child: AnimatedSize(
                duration: animDuration,
                curve: Curves.easeOutCubic,
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_phase != StatefulButtonPhase.idle) ...[
                      AnimatedSwitcher(
                        duration: animDuration,
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, animation) =>
                            FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.65, end: 1.0)
                                .animate(animation),
                            child: child,
                          ),
                        ),
                        child: _phase == StatefulButtonPhase.loading
                            ? SizedBox(
                                key: const ValueKey('loading'),
                                width: 17,
                                height: 17,
                                child: AnimatedBuilder(
                                  animation: _spinController,
                                  builder: (context, _) {
                                    return CustomPaint(
                                      painter: _SpinnerRingPainter(
                                        angle: disableAnimations
                                            ? 0.0
                                            : _spinController.value *
                                                math.pi *
                                                2,
                                        color: resolvedFg,
                                      ),
                                    );
                                  },
                                ),
                              )
                            : SizedBox(
                                key: const ValueKey('success'),
                                width: 18,
                                height: 18,
                                child: AnimatedBuilder(
                                  animation: _checkController,
                                  builder: (context, _) {
                                    return CustomPaint(
                                      painter: _CheckmarkBadgePainter(
                                        progress: disableAnimations
                                            ? 1.0
                                            : Curves.easeOutCubic.transform(
                                                _checkController.value,
                                              ),
                                        color: resolvedFg,
                                      ),
                                    );
                                  },
                                ),
                              ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    AnimatedSwitcher(
                      duration: animDuration,
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: Text(
                        _currentLabel,
                        key: ValueKey<String>(_currentLabel),
                        style: effectiveTextStyle,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpinnerRingPainter extends CustomPainter {
  const _SpinnerRingPainter({
    required this.angle,
    required this.color,
  });

  final double angle;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final radius = (math.min(size.width, size.height) - 2.4) * 0.5;

    final trackPaint = Paint()
      ..color = color.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      angle - math.pi * 0.5,
      math.pi * 1.35,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(_SpinnerRingPainter oldDelegate) {
    return oldDelegate.angle != angle || oldDelegate.color != color;
  }
}

class _CheckmarkBadgePainter extends CustomPainter {
  const _CheckmarkBadgePainter({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final radius = (math.min(size.width, size.height) - 2.0) * 0.5;

    // Draw circular badge outline in the first half of progress.
    final circleProgress = (progress / 0.55).clamp(0.0, 1.0);
    final circlePaint = Paint()
      ..color = color.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi * 0.5,
      math.pi * 2.0 * circleProgress,
      false,
      circlePaint,
    );

    // Draw crisp checkmark stroke smoothly via PathMetric.
    final checkProgress = ((progress - 0.25) / 0.75).clamp(0.0, 1.0);
    if (checkProgress <= 0.0) return;

    final checkPath = Path()
      ..moveTo(size.width * 0.27, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.68)
      ..lineTo(size.width * 0.74, size.height * 0.35);

    final metrics = checkPath.computeMetrics().toList();
    if (metrics.isEmpty) return;

    final extracted = metrics.first.extractPath(
      0.0,
      metrics.first.length * checkProgress,
    );

    final checkPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.05
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(extracted, checkPaint);
  }

  @override
  bool shouldRepaint(_CheckmarkBadgePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
