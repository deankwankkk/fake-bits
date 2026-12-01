import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/bits_theme.dart';

/// An interactive perforated boarding / event ticket with semicircular side
/// notches and a tearable stub that bends, detaches cleanly with spring
/// physics, and can optionally reattach.
class TearTicket extends StatefulWidget {
  const TearTicket({
    super.key,
    this.title = 'FAKE BITS LIVE',
    this.subtitle = 'TOKYO · SHIBUYA STUDIO',
    this.code = 'GATE A-04',
    this.meta = 'SEAT 12B · 19:30',
    this.accentColor,
    this.width = 320,
    this.onTorn,
    this.resettable = true,
  });

  /// Primary event or ticket title.
  final String title;

  /// Secondary venue or subtitle line.
  final String subtitle;

  /// Boarding gate or stub code.
  final String code;

  /// Additional metadata line (e.g., seat and time).
  final String meta;

  /// Accent color for the ticket strip and status badge.
  final Color? accentColor;

  /// Overall ticket width.
  final double width;

  /// Fired once the stub tears free past the threshold.
  final VoidCallback? onTorn;

  /// Displays a crisp reattach control after tearing so the user can reset.
  final bool resettable;

  @override
  State<TearTicket> createState() => _TearTicketState();
}

class _TearTicketState extends State<TearTicket>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tearController;

  bool _isDragging = false;
  bool _isTorn = false;
  bool _resetHovered = false;
  Offset _dragOffset = Offset.zero;

  static const double _ticketHeight = 128.0;
  static const double _notchRadius = 9.0;
  static const double _tearThreshold = 0.44;

  static const _springDesc = SpringDescription(
    mass: 1.0,
    stiffness: 260.0,
    damping: 20.0,
  );

  @override
  void initState() {
    super.initState();
    _tearController = AnimationController(
      vsync: this,
      value: 0.0,
      lowerBound: 0.0,
      upperBound: 1.4,
    );
  }

  @override
  void dispose() {
    _tearController.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _animateTearTo(double target, {double velocity = 0.0}) {
    if (_reduceMotion) {
      _tearController.value = target;
      return;
    }
    _tearController.animateWith(
      SpringSimulation(_springDesc, _tearController.value, target, velocity),
    );
  }

  void _onPanStart(DragStartDetails details) {
    if (_isTorn) return;
    _tearController.stop();
    setState(() {
      _isDragging = true;
      _dragOffset = Offset.zero;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_isTorn || !_isDragging) return;
    _dragOffset += details.delta;
    final dx = math.max(0.0, _dragOffset.dx);
    final dy = math.max(0.0, _dragOffset.dy);
    final pullDistance = math.sqrt(dx * dx + dy * dy);
    final norm = (pullDistance / 92.0).clamp(0.0, 1.0);
    _tearController.value = norm;
  }

  void _onPanEnd(DragEndDetails details) {
    if (_isTorn || !_isDragging) return;
    setState(() => _isDragging = false);
    final speed = details.velocity.pixelsPerSecond.distance / 180.0;
    if (_tearController.value >= _tearThreshold ||
        (details.velocity.pixelsPerSecond.dx > 280 &&
            _tearController.value > 0.16)) {
      setState(() => _isTorn = true);
      _animateTearTo(1.0, velocity: speed.clamp(1.2, 4.5));
      widget.onTorn?.call();
    } else {
      _dragOffset = Offset.zero;
      _animateTearTo(0.0);
    }
  }

  void _reattach() {
    setState(() {
      _isTorn = false;
      _isDragging = false;
      _dragOffset = Offset.zero;
    });
    _animateTearTo(0.0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final accent = widget.accentColor ?? theme.primary;
    final mainWidth = widget.width * 0.69;
    final stubWidth = widget.width - mainWidth;
    final radius = theme.radiusMd;

    return AnimatedBuilder(
      animation: _tearController,
      builder: (context, _) {
        final t = _tearController.value.clamp(0.0, 1.2);
        final visualT = t.clamp(0.0, 1.0);

        // Stub detaches rightward & drops slightly while tilting organically
        final stubDx = visualT * 26.0 + (_isTorn ? 10.0 * visualT : 0.0);
        final stubDy = visualT * 18.0 + (visualT * visualT) * 14.0;
        final stubAngle = visualT * 0.24;
        final stubOpacity = _isTorn ? (1.0 - visualT * 0.22).clamp(0.72, 1.0) : 1.0;

        return SizedBox(
          width: widget.width + 36,
          height: _ticketHeight + 40,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Main left ticket body
              Positioned(
                left: 0,
                top: 8,
                width: mainWidth,
                height: _ticketHeight,
                child: PhysicalShape(
                  clipper: _TicketHalfClipper(
                    isLeft: true,
                    cornerRadius: radius,
                    notchRadius: _notchRadius,
                  ),
                  color: theme.surface,
                  elevation: 0,
                  child: CustomPaint(
                    foregroundPainter: _TicketBorderPainter(
                      isLeft: true,
                      cornerRadius: radius,
                      notchRadius: _notchRadius,
                      borderColor: theme.borderStrong.withValues(alpha: 0.7),
                      perforationColor: _isTorn
                          ? accent.withValues(alpha: 0.65)
                          : theme.borderStrong,
                      tearProgress: visualT,
                    ),
                    child: Row(
                      children: [
                        // Accent vertical spine
                        Container(width: 5, color: accent),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: accent.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        _isTorn ? 'ADMITTED' : 'PASS',
                                        style: TextStyle(
                                          color: accent,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.9,
                                        ),
                                      ),
                                    ),
                                    if (_isTorn && widget.resettable)
                                      MouseRegion(
                                        cursor: SystemMouseCursors.click,
                                        onEnter: (_) => setState(
                                          () => _resetHovered = true,
                                        ),
                                        onExit: (_) => setState(
                                          () => _resetHovered = false,
                                        ),
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: _reattach,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _resetHovered
                                                  ? theme.surfaceHover
                                                  : theme.surfaceElevated,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              border: Border.all(
                                                color: theme.border,
                                                width: 1.0,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.undo_rounded,
                                                  size: 11,
                                                  color: theme.foreground,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Reset',
                                                  style: TextStyle(
                                                    color: theme.foreground,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: theme.foreground,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      widget.subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: theme.mutedForeground,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        widget.meta,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: theme.mutedForeground,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.4,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (!_isTorn)
                                      Text(
                                        'DRAG STUB →',
                                        style: TextStyle(
                                          color: accent.withValues(
                                            alpha: 0.7 + visualT * 0.3,
                                          ),
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Draggable tearable right stub
              Positioned(
                left: mainWidth,
                top: 8,
                width: stubWidth,
                height: _ticketHeight,
                child: Transform.translate(
                  offset: Offset(stubDx, stubDy),
                  child: Transform.rotate(
                    angle: stubAngle,
                    alignment: Alignment.topLeft,
                    child: Opacity(
                      opacity: stubOpacity,
                      child: MouseRegion(
                        cursor: _isTorn
                            ? SystemMouseCursors.basic
                            : (_isDragging
                                ? SystemMouseCursors.grabbing
                                : SystemMouseCursors.grab),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanStart: _onPanStart,
                          onPanUpdate: _onPanUpdate,
                          onPanEnd: _onPanEnd,
                          child: PhysicalShape(
                            clipper: _TicketHalfClipper(
                              isLeft: false,
                              cornerRadius: radius,
                              notchRadius: _notchRadius,
                            ),
                            color: theme.surfaceElevated,
                            elevation: 0,
                            child: CustomPaint(
                              foregroundPainter: _TicketBorderPainter(
                                isLeft: false,
                                cornerRadius: radius,
                                notchRadius: _notchRadius,
                                borderColor: _isDragging
                                    ? accent.withValues(alpha: 0.75)
                                    : theme.borderStrong.withValues(alpha: 0.7),
                                perforationColor: theme.borderStrong,
                                tearProgress: visualT,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  14,
                                  12,
                                  14,
                                ),
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      widget.code,
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: theme.foreground,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.6,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    // Crisp micro barcode graphic
                                    SizedBox(
                                      height: 44,
                                      width: double.infinity,
                                      child: CustomPaint(
                                        painter: _MicroBarcodePainter(
                                          color: theme.foreground.withValues(
                                            alpha: 0.78,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          _isTorn
                                              ? Icons.check_circle_rounded
                                              : Icons.drag_indicator_rounded,
                                          size: 13,
                                          color: _isTorn
                                              ? accent
                                              : theme.mutedForeground,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          _isTorn ? 'TORN' : 'TEAR',
                                          style: TextStyle(
                                            color: _isTorn
                                                ? accent
                                                : theme.mutedForeground,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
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
        );
      },
    );
  }
}

class _TicketHalfClipper extends CustomClipper<Path> {
  const _TicketHalfClipper({
    required this.isLeft,
    required this.cornerRadius,
    required this.notchRadius,
  });

  final bool isLeft;
  final double cornerRadius;
  final double notchRadius;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final r = cornerRadius;
    final n = notchRadius;
    final path = Path();

    if (isLeft) {
      path
        ..moveTo(r, 0)
        ..lineTo(w - n, 0)
        ..arcToPoint(
          Offset(w, n),
          radius: Radius.circular(n),
          clockwise: false,
        )
        ..lineTo(w, h - n)
        ..arcToPoint(
          Offset(w - n, h),
          radius: Radius.circular(n),
          clockwise: false,
        )
        ..lineTo(r, h)
        ..quadraticBezierTo(0, h, 0, h - r)
        ..lineTo(0, r)
        ..quadraticBezierTo(0, 0, r, 0)
        ..close();
    } else {
      path
        ..moveTo(n, 0)
        ..lineTo(w - r, 0)
        ..quadraticBezierTo(w, 0, w, r)
        ..lineTo(w, h - r)
        ..quadraticBezierTo(w, h, w - r, h)
        ..lineTo(n, h)
        ..arcToPoint(
          Offset(0, h - n),
          radius: Radius.circular(n),
          clockwise: false,
        )
        ..lineTo(0, n)
        ..arcToPoint(
          Offset(n, 0),
          radius: Radius.circular(n),
          clockwise: false,
        )
        ..close();
    }
    return path;
  }

  @override
  bool shouldReclip(_TicketHalfClipper oldClipper) =>
      oldClipper.isLeft != isLeft ||
      oldClipper.cornerRadius != cornerRadius ||
      oldClipper.notchRadius != notchRadius;
}

class _TicketBorderPainter extends CustomPainter {
  const _TicketBorderPainter({
    required this.isLeft,
    required this.cornerRadius,
    required this.notchRadius,
    required this.borderColor,
    required this.perforationColor,
    required this.tearProgress,
  });

  final bool isLeft;
  final double cornerRadius;
  final double notchRadius;
  final Color borderColor;
  final Color perforationColor;
  final double tearProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final clipper = _TicketHalfClipper(
      isLeft: isLeft,
      cornerRadius: cornerRadius,
      notchRadius: notchRadius,
    );
    final outline = clipper.getClip(size);

    canvas.drawPath(
      outline,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // Dashed perforation teeth along the seam
    final seamX = isLeft ? size.width - 0.8 : 0.8;
    final perfPaint = Paint()
      ..color = perforationColor.withValues(
        alpha: (0.85 - tearProgress * 0.25).clamp(0.4, 0.9),
      )
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    const dash = 4.0;
    const gap = 4.5;
    double y = notchRadius + 4.0;
    final maxY = size.height - notchRadius - 4.0;
    while (y < maxY) {
      final endY = math.min(y + dash, maxY);
      canvas.drawLine(Offset(seamX, y), Offset(seamX, endY), perfPaint);
      y += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_TicketBorderPainter oldDelegate) =>
      oldDelegate.borderColor != borderColor ||
      oldDelegate.perforationColor != perforationColor ||
      oldDelegate.tearProgress != tearProgress;
}

class _MicroBarcodePainter extends CustomPainter {
  const _MicroBarcodePainter({required this.color});

  final Color color;

  static const List<double> _weights = [
    1.2, 0.6, 2.0, 0.7, 1.0, 1.8, 0.6, 1.4, 0.8, 2.2, 0.7, 1.1, 1.6, 0.6, 1.3,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final totalUnits = _weights.fold<double>(0.0, (a, b) => a + b + 0.7);
    final unitW = size.width / totalUnits;
    double x = 0;

    for (final w in _weights) {
      final barW = w * unitW;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 0, barW, size.height),
          const Radius.circular(0.8),
        ),
        paint,
      );
      x += (w + 0.7) * unitW;
    }
  }

  @override
  bool shouldRepaint(_MicroBarcodePainter oldDelegate) =>
      oldDelegate.color != color;
}
