import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// An interactive star rating bar where gliding the pointer makes hovered and
/// neighboring stars spring-lift, tilt playfully, and reveal a floating
/// sentiment label.
class PeekRating extends StatefulWidget {
  const PeekRating({
    super.key,
    required this.rating,
    this.maxRating = 5,
    this.onChanged,
    this.starSize = 32,
    this.activeColor = const Color(0xFFF59E0B),
    this.labels,
  });

  /// Currently committed rating (`0..maxRating`).
  final int rating;

  /// Total number of stars.
  final int maxRating;

  /// Called when the user selects a star rating.
  final ValueChanged<int>? onChanged;

  /// Width and height of each star icon.
  final double starSize;

  /// Fill color of active / previewed stars.
  final Color activeColor;

  /// Optional list of sentiment labels (one per star). Defaults to a 5-step
  /// scale when omitted.
  final List<String>? labels;

  @override
  State<PeekRating> createState() => _PeekRatingState();
}

class _PeekRatingState extends State<PeekRating>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  // Per-star spring state for vertical lift & scale
  final List<double> _lifts = [];
  final List<double> _liftVels = [];
  final List<double> _tilts = [];
  final List<double> _tiltVels = [];

  int? _hoveredIndex; // 0-based index of star under pointer
  int? _clickedIndex;

  static const List<String> _defaultLabels = [
    'Poor',
    'Fair',
    'Good',
    'Great',
    'Exceptional',
  ];

  @override
  void initState() {
    super.initState();
    _syncStarBuffers(widget.maxRating);
    _ticker = createTicker(_onTick);
  }

  void _syncStarBuffers(int count) {
    final n = count.clamp(1, 10);
    while (_lifts.length < n) {
      _lifts.add(0.0);
      _liftVels.add(0.0);
      _tilts.add(0.0);
      _tiltVels.add(0.0);
    }
    if (_lifts.length > n) {
      _lifts.length = n;
      _liftVels.length = n;
      _tilts.length = n;
      _tiltVels.length = n;
    }
  }

  @override
  void didUpdateWidget(PeekRating oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.maxRating != widget.maxRating) {
      _syncStarBuffers(widget.maxRating);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  bool get _enabled => widget.onChanged != null;

  void _ensureTicking() {
    if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? (1.0 / 60.0)
        : ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;

    const stiffness = 420.0;
    const damping = 21.0;
    var allSettled = true;

    for (var i = 0; i < _lifts.length; i++) {
      double targetLift = 0.0;
      double targetTilt = 0.0;

      if (_hoveredIndex != null) {
        final dist = (i - _hoveredIndex!).abs();
        if (dist == 0) {
          targetLift = 1.0;
          targetTilt = (i.isEven ? 1.0 : -1.0) * 0.11;
        } else if (dist == 1) {
          targetLift = 0.42;
          targetTilt = (i < _hoveredIndex! ? -0.065 : 0.065);
        } else if (dist == 2) {
          targetLift = 0.14;
          targetTilt = 0.0;
        }
      }

      final fLift = (targetLift - _lifts[i]) * stiffness;
      _liftVels[i] =
          (_liftVels[i] + fLift * dt) * (1.0 - (damping * dt).clamp(0.0, 0.9));
      _lifts[i] += _liftVels[i] * dt;

      final fTilt = (targetTilt - _tilts[i]) * stiffness;
      _tiltVels[i] =
          (_tiltVels[i] + fTilt * dt) * (1.0 - (damping * dt).clamp(0.0, 0.9));
      _tilts[i] += _tiltVels[i] * dt;

      if ((_lifts[i] - targetLift).abs() > 0.001 ||
          _liftVels[i].abs() > 0.004 ||
          (_tilts[i] - targetTilt).abs() > 0.001 ||
          _tiltVels[i].abs() > 0.004) {
        allSettled = false;
      } else {
        _lifts[i] = targetLift;
        _liftVels[i] = 0.0;
        _tilts[i] = targetTilt;
        _tiltVels[i] = 0.0;
      }
    }

    if (allSettled) {
      _ticker.stop();
    }
    setState(() {});
  }

  void _setHover(int? index) {
    if (_hoveredIndex == index) return;
    _hoveredIndex = index;
    if (_reduceMotion) {
      setState(() {});
    } else {
      _ensureTicking();
    }
  }

  void _selectStar(int index) {
    if (!_enabled) return;
    _clickedIndex = index;
    if (!_reduceMotion && index >= 0 && index < _liftVels.length) {
      _liftVels[index] += 5.5;
      _tiltVels[index] += (index.isEven ? 1.6 : -1.6);
      _ensureTicking();
    }
    widget.onChanged?.call(index + 1);
  }

  String? _labelForRating(int activeRating) {
    if (activeRating <= 0) return null;
    final list = widget.labels ?? _defaultLabels;
    if (list.isEmpty) return null;
    final idx = (activeRating - 1).clamp(0, list.length - 1);
    return list[idx];
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final count = widget.maxRating.clamp(1, 10);
    final previewRating =
        _hoveredIndex != null ? (_hoveredIndex! + 1) : widget.rating;
    final activeLabel = _labelForRating(previewRating);
    final starSpacing = (widget.starSize * 0.22).clamp(4.0, 10.0);
    final slotWidth = widget.starSize + starSpacing;
    final barWidth = count * slotWidth;

    // Horizontal alignment of floating sentiment pill above the active star
    final focusIdx = (_hoveredIndex ?? (widget.rating - 1)).clamp(0, count - 1);
    final pillAlignX =
        count <= 1 ? 0.0 : ((focusIdx / (count - 1)) * 2.0 - 1.0);

    return Opacity(
      opacity: _enabled ? 1.0 : 0.45,
      child: SizedBox(
        width: barWidth + 16,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Floating sentiment label pill (fixed headroom prevents layout jump)
            SizedBox(
              height: 28,
              child: AnimatedAlign(
                duration: _reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                alignment: Alignment(pillAlignX * 0.65, 0.0),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 160),
                  opacity: activeLabel != null ? 1.0 : 0.0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.surfaceElevated,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: _hoveredIndex != null
                            ? widget.activeColor.withValues(alpha: 0.55)
                            : theme.border,
                        width: 1.0,
                      ),
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 140),
                      child: Text(
                        activeLabel ?? '',
                        key: ValueKey<String>(activeLabel ?? ''),
                        style: TextStyle(
                          color: _hoveredIndex != null
                              ? widget.activeColor
                              : theme.foreground,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.1,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            // Star bar with pointer glide + touch scrub support
            MouseRegion(
              cursor:
                  _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
              onExit: (_) => _setHover(null),
              onHover: (event) {
                if (!_enabled) return;
                final idx =
                    ((event.localPosition.dx - 8) / slotWidth).floor();
                if (idx >= 0 && idx < count) {
                  _setHover(idx);
                }
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (details) {
                  if (!_enabled) return;
                  final idx =
                      ((details.localPosition.dx - 8) / slotWidth)
                          .floor()
                          .clamp(0, count - 1);
                  _setHover(idx);
                },
                onHorizontalDragEnd: (_) {
                  if (!_enabled) return;
                  if (_hoveredIndex != null) {
                    _selectStar(_hoveredIndex!);
                  }
                  _setHover(null);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < count; i++)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _selectStar(i),
                          child: SizedBox(
                            width: slotWidth,
                            height: widget.starSize + 10,
                            child: Center(
                              child: Transform.translate(
                                offset: Offset(0, -_lifts[i] * 7.5),
                                child: Transform.rotate(
                                  angle: _tilts[i],
                                  child: Transform.scale(
                                    scale: (1.0 + _lifts[i] * 0.24)
                                        .clamp(0.85, 1.38),
                                    child: SizedBox(
                                      width: widget.starSize,
                                      height: widget.starSize,
                                      child: CustomPaint(
                                        painter: _StarGlyphPainter(
                                          filled: i < previewRating,
                                          isHovered: _hoveredIndex == i ||
                                              _clickedIndex == i,
                                          activeColor: widget.activeColor,
                                          inactiveStroke: theme.borderStrong,
                                          inactiveFill: theme.surfaceElevated,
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
            ),
          ],
        ),
      ),
    );
  }
}

class _StarGlyphPainter extends CustomPainter {
  const _StarGlyphPainter({
    required this.filled,
    required this.isHovered,
    required this.activeColor,
    required this.inactiveStroke,
    required this.inactiveFill,
  });

  final bool filled;
  final bool isHovered;
  final Color activeColor;
  final Color inactiveStroke;
  final Color inactiveFill;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width * 0.46;
    final innerR = outerR * 0.44;

    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = -math.pi / 2 + i * (math.pi / 5);
      final pt = center + Offset(math.cos(angle), math.sin(angle)) * r;
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();

    if (filled) {
      if (isHovered) {
        canvas.drawPath(
          path,
          Paint()
            ..color = activeColor.withValues(alpha: 0.32)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.0),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = activeColor
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = activeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeJoin = StrokeJoin.round,
      );
    } else {
      canvas.drawPath(
        path,
        Paint()
          ..color = inactiveFill
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = inactiveStroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_StarGlyphPainter oldDelegate) =>
      oldDelegate.filled != filled ||
      oldDelegate.isHovered != isHovered ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.inactiveStroke != inactiveStroke ||
      oldDelegate.inactiveFill != inactiveFill;
}
