import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/bits_theme.dart';

/// A tactile press-and-hold confirmation button with a smooth background fill
/// sweep, dual-contrast text masking, subtle press compression, and a spring
/// checkmark completion pop.
class HoldButton extends StatefulWidget {
  const HoldButton({
    super.key,
    this.label = 'Hold to confirm',
    this.holdingLabel,
    this.completedLabel = 'Confirmed',
    this.holdDuration = const Duration(milliseconds: 1100),
    this.fillColor,
    this.destructive = false,
    this.onComplete,
    this.icon,
    this.width,
    this.height = 46,
    this.borderRadius,
    this.autoResetDuration = const Duration(milliseconds: 1800),
  });

  /// Label shown in the idle state.
  final String label;

  /// Optional label shown while actively holding. Defaults to [label].
  final String? holdingLabel;

  /// Label shown after hold confirmation completes.
  final String completedLabel;

  /// Required duration to hold the button before confirming.
  final Duration holdDuration;

  /// Color of the progress fill sweep. Defaults to theme primary or destructive.
  final Color? fillColor;

  /// Uses destructive theme tokens when true and [fillColor] is omitted.
  final bool destructive;

  /// Called once when the hold reaches 100%.
  final VoidCallback? onComplete;

  /// Optional leading icon displayed in the idle/holding state.
  final IconData? icon;

  /// Optional fixed width.
  final double? width;

  /// Height of the button pill.
  final double height;

  /// Corner radius override. Defaults to theme `borderRadiusMd`.
  final BorderRadius? borderRadius;

  /// Duration after completion before resetting back to idle. Set to `null`
  /// to stay completed until tapped again.
  final Duration? autoResetDuration;

  @override
  State<HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<HoldButton> with TickerProviderStateMixin {
  late final AnimationController _holdController;
  late final AnimationController _scaleController;
  late final AnimationController _checkController;

  bool _isHolding = false;
  bool _isHovered = false;
  bool _isCompleted = false;
  Timer? _resetTimer;

  static const _springDesc = SpringDescription(
    mass: 1.0,
    stiffness: 420.0,
    damping: 22.0,
  );

  @override
  void initState() {
    super.initState();
    _holdController = AnimationController(
      vsync: this,
      duration: widget.holdDuration,
    )..addStatusListener(_handleHoldStatus);

    _scaleController = AnimationController.unbounded(
      vsync: this,
      value: 1.0,
    );

    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
  }

  @override
  void didUpdateWidget(HoldButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.holdDuration != widget.holdDuration) {
      _holdController.duration = widget.holdDuration;
    }
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    _holdController.removeStatusListener(_handleHoldStatus);
    _holdController.dispose();
    _scaleController.dispose();
    _checkController.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _animateScaleTo(double target, {double velocity = 0.0}) {
    if (_reduceMotion) {
      _scaleController.value = target;
      return;
    }
    _scaleController.animateWith(
      SpringSimulation(_springDesc, _scaleController.value, target, velocity),
    );
  }

  void _handleHoldStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_isCompleted) {
      setState(() {
        _isCompleted = true;
        _isHolding = false;
      });
      _animateScaleTo(1.0, velocity: 3.2);
      if (_reduceMotion) {
        _checkController.value = 1.0;
      } else {
        _checkController.forward(from: 0.0);
      }
      widget.onComplete?.call();

      _resetTimer?.cancel();
      if (widget.autoResetDuration != null) {
        _resetTimer = Timer(widget.autoResetDuration!, _reset);
      }
    }
  }

  void _reset() {
    if (!mounted) return;
    _resetTimer?.cancel();
    setState(() {
      _isCompleted = false;
      _isHolding = false;
    });
    _checkController.reset();
    _holdController.animateBack(
      0.0,
      duration: _reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _onPointerDown() {
    if (_isCompleted) {
      _reset();
      return;
    }
    _resetTimer?.cancel();
    setState(() => _isHolding = true);
    _animateScaleTo(0.965);
    _holdController.forward();
  }

  void _onPointerUpOrCancel() {
    if (_isCompleted) return;
    if (!_isHolding) return;
    setState(() => _isHolding = false);
    _animateScaleTo(1.0);
    if (_holdController.value < 1.0) {
      _holdController.animateBack(
        0.0,
        duration: _reduceMotion
            ? Duration.zero
            : Duration(
                milliseconds: (240 * _holdController.value).round().clamp(
                  90,
                  260,
                ),
              ),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final effectiveFill =
        widget.fillColor ??
        (widget.destructive ? theme.destructive : theme.primary);
    final onFill =
        ThemeData.estimateBrightnessForColor(effectiveFill) == Brightness.dark
            ? const Color(0xFFFFFFFF)
            : const Color(0xFF0A0A0A);
    final radius = widget.borderRadius ?? theme.borderRadiusMd;

    final baseBg = _isHovered && !_isHolding && !_isCompleted
        ? theme.surfaceHover
        : theme.surfaceElevated;
    final borderColor = _isCompleted
        ? effectiveFill
        : _isHolding
            ? effectiveFill.withValues(alpha: 0.75)
            : _isHovered
                ? theme.borderStrong
                : theme.border;

    final activeLabel = _isCompleted
        ? widget.completedLabel
        : _isHolding
            ? (widget.holdingLabel ?? widget.label)
            : widget.label;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _onPointerDown(),
        onTapUp: (_) => _onPointerUpOrCancel(),
        onTapCancel: _onPointerUpOrCancel,
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _holdController,
            _scaleController,
            _checkController,
          ]),
          builder: (context, _) {
            final progress = _holdController.value.clamp(0.0, 1.0);
            final scale = _scaleController.value.clamp(0.9, 1.12);

            return Transform.scale(
              scale: scale,
              child: Container(
                width: widget.width,
                height: widget.height,
                constraints: const BoxConstraints(minWidth: 168),
                decoration: BoxDecoration(
                  color: baseBg,
                  borderRadius: radius,
                  border: Border.all(color: borderColor, width: 1.0),
                  boxShadow: _isCompleted
                      ? [
                          BoxShadow(
                            color: effectiveFill.withValues(alpha: 0.24),
                            blurRadius: 16,
                            spreadRadius: -2,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Sweeping fill background
                      Positioned.fill(
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: _isCompleted ? 1.0 : progress,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: effectiveFill,
                              boxShadow: progress > 0.01 && progress < 0.99
                                  ? [
                                      BoxShadow(
                                        color: effectiveFill.withValues(
                                          alpha: 0.45,
                                        ),
                                        blurRadius: 12,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                        ),
                      ),
                      // Crisp leading-edge sheen line while sweeping
                      if (progress > 0.01 && progress < 0.995 && !_isCompleted)
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _LeadingEdgePainter(
                              progress: progress,
                              color: onFill.withValues(alpha: 0.35),
                            ),
                          ),
                        ),
                      // Base foreground label (visible on unfilled region)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: _ButtonLabelRow(
                          label: activeLabel,
                          color: widget.destructive && !_isCompleted
                              ? effectiveFill
                              : theme.foreground,
                          icon: widget.icon,
                          isCompleted: _isCompleted,
                          checkProgress: _checkController.value,
                        ),
                      ),
                      // Clipped inverted-contrast label over the filled region
                      if (progress > 0.0 || _isCompleted)
                        Positioned.fill(
                          child: ClipRect(
                            clipper: _HorizontalProgressClipper(
                              _isCompleted ? 1.0 : progress,
                            ),
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                child: _ButtonLabelRow(
                                  label: activeLabel,
                                  color: onFill,
                                  icon: widget.icon,
                                  isCompleted: _isCompleted,
                                  checkProgress: _checkController.value,
                                ),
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
    );
  }
}

class _ButtonLabelRow extends StatelessWidget {
  const _ButtonLabelRow({
    required this.label,
    required this.color,
    required this.icon,
    required this.isCompleted,
    required this.checkProgress,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool isCompleted;
  final double checkProgress;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isCompleted) ...[
          SizedBox(
            width: 16,
            height: 16,
            child: CustomPaint(
              painter: _CheckStrokePainter(
                progress: checkProgress,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ] else if (icon != null) ...[
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.15,
              height: 1.0,
            ),
          ),
        ),
      ],
    );
  }
}

class _HorizontalProgressClipper extends CustomClipper<Rect> {
  const _HorizontalProgressClipper(this.progress);

  final double progress;

  @override
  Rect getClip(Size size) {
    return Rect.fromLTWH(0, 0, size.width * progress.clamp(0.0, 1.0), size.height);
  }

  @override
  bool shouldReclip(_HorizontalProgressClipper oldClipper) =>
      oldClipper.progress != progress;
}

class _LeadingEdgePainter extends CustomPainter {
  const _LeadingEdgePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width * progress;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
  }

  @override
  bool shouldRepaint(_LeadingEdgePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _CheckStrokePainter extends CustomPainter {
  const _CheckStrokePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final path = Path()
      ..moveTo(size.width * 0.16, size.height * 0.54)
      ..lineTo(size.width * 0.41, size.height * 0.78)
      ..lineTo(size.width * 0.86, size.height * 0.24);

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final eased = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    final extracted = metric.extractPath(0, metric.length * eased);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.8, size.width * 0.14)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(extracted, paint);
  }

  @override
  bool shouldRepaint(_CheckStrokePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
