import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/bits_theme.dart';

/// A slide-to-confirm action track with a shimmering cue label, tactile thumb
/// handle, spring snap-back if released before 85%, and celebratory lock state.
class SlideCommit extends StatefulWidget {
  const SlideCommit({
    super.key,
    this.label = 'Slide to deploy',
    this.completedLabel = 'Deployed',
    this.width = 280,
    this.height = 52,
    this.accentColor,
    this.onCommit,
    this.resettable = true,
    this.threshold = 0.85,
  });

  /// Prompt label shown inside the track before commit.
  final String label;

  /// Label displayed once committed.
  final String completedLabel;

  /// Total width of the slide track.
  final double width;

  /// Total height of the slide track.
  final double height;

  /// Accent color for the trailing fill and committed state.
  final Color? accentColor;

  /// Called when the user slides past [threshold] and commits.
  final VoidCallback? onCommit;

  /// Shows a compact reset button when committed so the control can be reused.
  final bool resettable;

  /// Fraction of track travel required to commit (`0.5..0.98`, default `0.85`).
  final double threshold;

  @override
  State<SlideCommit> createState() => _SlideCommitState();
}

class _SlideCommitState extends State<SlideCommit>
    with TickerProviderStateMixin {
  late final AnimationController _slideController;
  late final AnimationController _shimmerController;
  late final AnimationController _celebrateController;

  bool _isDragging = false;
  bool _isCommitted = false;
  bool _resetHovered = false;

  static const _springDesc = SpringDescription(
    mass: 1.0,
    stiffness: 360.0,
    damping: 25.0,
  );

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      value: 0.0,
      lowerBound: 0.0,
      upperBound: 1.0,
    );
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
    _celebrateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _slideController.dispose();
    _shimmerController.dispose();
    _celebrateController.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  double get _padding => 4.0;
  double get _thumbSize => (widget.height - _padding * 2).clamp(28.0, 64.0);
  double get _maxTravel =>
      (widget.width - _padding * 2 - _thumbSize).clamp(1.0, double.infinity);

  void _animateSlideTo(double target, {double velocity = 0.0}) {
    if (_reduceMotion) {
      _slideController.value = target;
      return;
    }
    _slideController.animateWith(
      SpringSimulation(_springDesc, _slideController.value, target, velocity),
    );
  }

  void _commit() {
    setState(() {
      _isCommitted = true;
      _isDragging = false;
    });
    _animateSlideTo(1.0, velocity: 2.5);
    if (_reduceMotion) {
      _celebrateController.value = 1.0;
    } else {
      _celebrateController.forward(from: 0.0);
    }
    widget.onCommit?.call();
  }

  void _reset() {
    setState(() {
      _isCommitted = false;
      _isDragging = false;
    });
    _celebrateController.reset();
    _animateSlideTo(0.0);
  }

  void _onDragStart(DragStartDetails details) {
    if (_isCommitted) return;
    _slideController.stop();
    setState(() => _isDragging = true);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_isCommitted || !_isDragging) return;
    final next =
        (_slideController.value + details.delta.dx / _maxTravel).clamp(0.0, 1.0);
    _slideController.value = next;
  }

  void _onDragEnd(DragEndDetails details) {
    if (_isCommitted || !_isDragging) return;
    setState(() => _isDragging = false);
    final normVel = details.velocity.pixelsPerSecond.dx / _maxTravel;
    if (_slideController.value >= widget.threshold.clamp(0.5, 0.98)) {
      _commit();
    } else {
      _animateSlideTo(0.0, velocity: normVel.clamp(-4.0, 2.0));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final accent = widget.accentColor ?? theme.primary;
    final onAccent =
        ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
            ? const Color(0xFFFFFFFF)
            : const Color(0xFF0A0A0A);
    final radius = BorderRadius.circular(widget.height / 2);

    return AnimatedBuilder(
      animation: Listenable.merge([
        _slideController,
        _shimmerController,
        _celebrateController,
      ]),
      builder: (context, _) {
        final progress = _slideController.value.clamp(0.0, 1.0);
        final thumbLeft = _padding + progress * _maxTravel;
        final labelOpacity = (1.0 - progress * 2.1).clamp(0.0, 1.0);
        final celebrateT = Curves.easeOutBack.transform(
          _celebrateController.value.clamp(0.0, 1.0),
        );
        final popScale = _isCommitted
            ? 1.0 + math.sin(_celebrateController.value * math.pi) * 0.03
            : 1.0;

        return Transform.scale(
          scale: popScale,
          child: Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: theme.surfaceElevated,
              borderRadius: radius,
              border: Border.all(
                color: _isCommitted
                    ? accent
                    : _isDragging
                        ? accent.withValues(alpha: 0.65)
                        : theme.border,
                width: 1.0,
              ),
              boxShadow: _isCommitted
                  ? [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.24),
                        blurRadius: 18,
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
                  // Progress fill behind the thumb
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: _isCommitted
                        ? widget.width
                        : (thumbLeft + _thumbSize * 0.55)
                            .clamp(0.0, widget.width),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: accent.withValues(
                          alpha: _isCommitted ? 1.0 : (0.14 + progress * 0.78),
                        ),
                      ),
                    ),
                  ),

                  // Shimmering idle track cue label
                  if (!_isCommitted && labelOpacity > 0.01)
                    IgnorePointer(
                      child: Opacity(
                        opacity: labelOpacity,
                        child: Padding(
                          padding: EdgeInsets.only(left: _thumbSize * 0.55),
                          child: _ShimmerTrackLabel(
                            text: widget.label,
                            shimmerProgress:
                                _reduceMotion ? 0.5 : _shimmerController.value,
                            baseColor: theme.mutedForeground,
                            highlightColor: theme.foreground,
                          ),
                        ),
                      ),
                    ),

                  // Committed celebration label + optional reset button
                  if (_isCommitted)
                    Positioned.fill(
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: widget.resettable ? 12 : 16,
                          right: _thumbSize + 10,
                        ),
                        child: Row(
                          children: [
                            if (widget.resettable)
                              MouseRegion(
                                cursor: SystemMouseCursors.click,
                                onEnter: (_) =>
                                    setState(() => _resetHovered = true),
                                onExit: (_) =>
                                    setState(() => _resetHovered = false),
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: _reset,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 140),
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: onAccent.withValues(
                                        alpha: _resetHovered ? 0.24 : 0.14,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.refresh_rounded,
                                      size: 15,
                                      color: onAccent,
                                    ),
                                  ),
                                ),
                              ),
                            Expanded(
                              child: Opacity(
                                opacity: celebrateT.clamp(0.0, 1.0),
                                child: Text(
                                  widget.completedLabel,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: onAccent,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.15,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Draggable tactile thumb handle
                  Positioned(
                    left: thumbLeft,
                    top: _padding,
                    width: _thumbSize,
                    height: _thumbSize,
                    child: MouseRegion(
                      cursor: _isCommitted
                          ? SystemMouseCursors.basic
                          : (_isDragging
                              ? SystemMouseCursors.grabbing
                              : SystemMouseCursors.grab),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragStart: _onDragStart,
                        onHorizontalDragUpdate: _onDragUpdate,
                        onHorizontalDragEnd: _onDragEnd,
                        child: AnimatedScale(
                          scale: _isDragging ? 0.94 : 1.0,
                          duration: const Duration(milliseconds: 120),
                          child: Container(
                            decoration: BoxDecoration(
                              color: _isCommitted
                                  ? onAccent.withValues(alpha: 0.18)
                                  : (theme.isDark
                                      ? theme.surface
                                      : const Color(0xFFFFFFFF)),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _isCommitted
                                    ? onAccent.withValues(alpha: 0.35)
                                    : theme.borderStrong.withValues(alpha: 0.7),
                                width: 1.0,
                              ),
                              boxShadow: _isCommitted
                                  ? null
                                  : [
                                      BoxShadow(
                                        color: const Color(0xFF000000)
                                            .withValues(
                                              alpha: theme.isDark ? 0.42 : 0.12,
                                            ),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                            ),
                            child: Center(
                              child: _isCommitted
                                  ? SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CustomPaint(
                                        painter: _CommitCheckPainter(
                                          progress: _celebrateController.value,
                                          color: onAccent,
                                        ),
                                      ),
                                    )
                                  : Transform.translate(
                                      offset: Offset(
                                        math.sin(
                                              _shimmerController.value *
                                                  math.pi *
                                                  2,
                                            ) *
                                            (_isDragging || _reduceMotion
                                                ? 0.0
                                                : 1.4),
                                        0,
                                      ),
                                      child: Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 18,
                                        color: Color.lerp(
                                          theme.foreground,
                                          accent,
                                          progress,
                                        ),
                                      ),
                                    ),
                            ),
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
    );
  }
}

class _ShimmerTrackLabel extends StatelessWidget {
  const _ShimmerTrackLabel({
    required this.text,
    required this.shimmerProgress,
    required this.baseColor,
    required this.highlightColor,
  });

  final String text;
  final double shimmerProgress;
  final Color baseColor;
  final Color highlightColor;

  @override
  Widget build(BuildContext context) {
    final slide = -0.6 + shimmerProgress * 2.2;
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) {
        return LinearGradient(
          begin: Alignment(slide - 0.55, 0),
          end: Alignment(slide + 0.55, 0),
          colors: [baseColor, highlightColor, baseColor],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(bounds);
      },
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.1,
        ),
      ),
    );
  }
}

class _CommitCheckPainter extends CustomPainter {
  const _CommitCheckPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.01) return;
    final path = Path()
      ..moveTo(size.width * 0.16, size.height * 0.53)
      ..lineTo(size.width * 0.42, size.height * 0.77)
      ..lineTo(size.width * 0.85, size.height * 0.25);

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final eased = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    final extracted = metric.extractPath(0, metric.length * eased);

    canvas.drawPath(
      extracted,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CommitCheckPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
