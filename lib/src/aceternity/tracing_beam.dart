import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Scroll-linked luminous SVG-style beam rail inspired by Aceternity UI's
/// Tracing Beam.
///
/// Renders a scrollable content container paired with a left-side vector track
/// whose spring-damped multi-stop gradient beam smoothly elongates and trails
/// scroll progress (or an explicit [progress] override in `[0.0, 1.0]`).
class TracingBeam extends StatefulWidget {
  const TracingBeam({
    super.key,
    required this.child,
    this.beamColors = const [
      Color(0xFF18CCFC),
      Color(0xFF6344F5),
      Color(0xFFAE48FF),
    ],
    this.strokeWidth = 2.0,
    this.progress,
    this.controller,
    this.trackColor,
    this.trackWidth = 42.0,
    this.padding = const EdgeInsets.only(
      left: 12,
      right: 16,
      top: 12,
      bottom: 24,
    ),
    this.scrollable = true,
  });

  /// Scrollable content displayed alongside the left luminous tracing rail.
  final Widget child;

  /// Multi-stop gradient colors for the glowing active beam.
  final List<Color> beamColors;

  /// Thickness of the vector track and glowing beam stroke.
  final double strokeWidth;

  /// Optional external normalized progress override in `[0.0, 1.0]`.
  /// When provided, drives the beam directly (ideal for playground scrubbing).
  final double? progress;

  /// Optional external [ScrollController] when [scrollable] is true.
  final ScrollController? controller;

  /// Base muted track color override.
  final Color? trackColor;

  /// Horizontal space reserved on the left for the tracing beam rail.
  final double trackWidth;

  /// Padding around [child].
  final EdgeInsetsGeometry padding;

  /// Whether [TracingBeam] wraps [child] in an internal [SingleChildScrollView].
  final bool scrollable;

  @override
  State<TracingBeam> createState() => _TracingBeamState();
}

class _TracingBeamState extends State<TracingBeam>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  ScrollController? _internalController;
  Duration _lastElapsed = Duration.zero;

  double _targetProgress = 0.0;
  // Two springs with different responsiveness create Aceternity's elastic
  // leading head (y1) and trailing tail (y2) comet stretch.
  double _headProgress = 0.0;
  double _tailProgress = 0.0;

  ScrollController get _effectiveController =>
      widget.controller ?? (_internalController ??= ScrollController());

  @override
  void initState() {
    super.initState();
    _targetProgress = (widget.progress ?? 0.0).clamp(0.0, 1.0);
    _headProgress = _targetProgress;
    _tailProgress = (_targetProgress - 0.18).clamp(0.0, 1.0);
    _ticker = createTicker(_onTick);

    if (widget.scrollable) {
      _effectiveController.addListener(_onScroll);
    }
  }

  @override
  void didUpdateWidget(TracingBeam oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        oldWidget.scrollable != widget.scrollable) {
      if (oldWidget.scrollable) {
        (oldWidget.controller ?? _internalController)
            ?.removeListener(_onScroll);
      }
      if (widget.scrollable) {
        _effectiveController.addListener(_onScroll);
      }
    }

    if (widget.progress != null) {
      final next = widget.progress!.clamp(0.0, 1.0);
      if ((next - _targetProgress).abs() > 0.0005) {
        _targetProgress = next;
        _ensureTicking();
      }
    }
  }

  @override
  void dispose() {
    if (widget.scrollable) {
      (widget.controller ?? _internalController)?.removeListener(_onScroll);
    }
    _internalController?.dispose();
    _ticker.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (widget.progress != null || !_effectiveController.hasClients) return;
    final position = _effectiveController.position;
    final maxExtent = position.maxScrollExtent;
    final next = maxExtent <= 0
        ? 0.0
        : (position.pixels / maxExtent).clamp(0.0, 1.0);
    if ((next - _targetProgress).abs() > 0.0005) {
      _targetProgress = next;
      _ensureTicking();
    }
  }

  void _ensureTicking() {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      setState(() {
        _headProgress = _targetProgress;
        _tailProgress = (_targetProgress - 0.22).clamp(0.0, 1.0);
      });
      return;
    }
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

    // Fast spring for beam head, slower trailing spring for beam tail.
    final headAlpha = 1.0 - math.exp(-10.5 * dt);
    final tailAlpha = 1.0 - math.exp(-4.2 * dt);

    final targetHead = _targetProgress;
    final targetTail = math.max(0.0, _targetProgress - 0.24);

    final nextHead = _headProgress + (targetHead - _headProgress) * headAlpha;
    final nextTail = _tailProgress + (targetTail - _tailProgress) * tailAlpha;

    final settled = (nextHead - targetHead).abs() < 0.0005 &&
        (nextTail - targetTail).abs() < 0.0005;

    setState(() {
      if (settled) {
        _headProgress = targetHead;
        _tailProgress = targetTail;
      } else {
        _headProgress = nextHead;
        _tailProgress = nextTail;
      }
    });

    if (settled) {
      _ticker.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final colors = widget.beamColors.length >= 2
        ? widget.beamColors
        : const [Color(0xFF18CCFC), Color(0xFF6344F5), Color(0xFFAE48FF)];
    final baseTrack = widget.trackColor ??
        theme.border.withValues(alpha: theme.isDark ? 0.85 : 1.0);

    final contentBody = Padding(
      padding: widget.padding,
      child: widget.child,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final hasFiniteHeight = constraints.maxHeight.isFinite;
        final rail = SizedBox(
          width: widget.trackWidth,
          child: CustomPaint(
            painter: _TracingBeamPainter(
              headProgress: _headProgress,
              tailProgress: _tailProgress,
              activeProgress: _targetProgress,
              beamColors: colors,
              trackColor: baseTrack,
              strokeWidth: widget.strokeWidth,
              isDark: theme.isDark,
            ),
          ),
        );

        final mainColumn = Expanded(
          child: (widget.scrollable && hasFiniteHeight)
              ? SingleChildScrollView(
                  controller: _effectiveController,
                  child: contentBody,
                )
              : contentBody,
        );

        final row = Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [rail, mainColumn],
        );

        return hasFiniteHeight ? row : IntrinsicHeight(child: row);
      },
    );
  }
}

class _TracingBeamPainter extends CustomPainter {
  const _TracingBeamPainter({
    required this.headProgress,
    required this.tailProgress,
    required this.activeProgress,
    required this.beamColors,
    required this.trackColor,
    required this.strokeWidth,
    required this.isDark,
  });

  final double headProgress;
  final double tailProgress;
  final double activeProgress;
  final List<Color> beamColors;
  final Color trackColor;
  final double strokeWidth;
  final bool isDark;

  Path _buildTrackPath(Size size) {
    final startX = size.width * 0.52;
    final jogX = (startX - 12.0).clamp(6.0, startX);
    final topY = 26.0;
    final bottomY = math.max(topY + 40.0, size.height - 14.0);
    final span = bottomY - topY;

    final path = Path()..moveTo(startX, topY);
    if (span > 120) {
      final bend1Top = topY + math.min(28.0, span * 0.1);
      final bend1End = bend1Top + 22.0;
      final bend2Top = topY + span * 0.78;
      final bend2End = math.min(bottomY - 12.0, bend2Top + 22.0);

      path
        ..lineTo(startX, bend1Top)
        ..cubicTo(
          startX,
          bend1Top + 10,
          jogX,
          bend1End - 10,
          jogX,
          bend1End,
        )
        ..lineTo(jogX, bend2Top)
        ..cubicTo(
          jogX,
          bend2Top + 10,
          startX,
          bend2End - 10,
          startX,
          bend2End,
        )
        ..lineTo(startX, bottomY);
    } else {
      path.lineTo(startX, bottomY);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final path = _buildTrackPath(size);
    final originCenter = Offset(size.width * 0.52, 16.0);

    // 1. Base muted track path.
    canvas.drawPath(
      path,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    // 2. Active luminous multi-stop beam extracted along the exact path metric.
    final metrics = path.computeMetrics().toList(growable: false);
    if (metrics.isNotEmpty) {
      final metric = metrics.first;
      final len = metric.length;
      final endDist = (len * (0.04 + headProgress * 0.96)).clamp(0.0, len);
      final startDist = (len * tailProgress * 0.85).clamp(0.0, endDist);

      if (endDist - startDist > 0.5) {
        final activeSegment = metric.extractPath(startDist, endDist);
        final bounds = Offset.zero & size;
        final shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            beamColors.first.withValues(alpha: 0.0),
            ...beamColors,
          ],
          stops: _buildStops(beamColors.length + 1),
        ).createShader(bounds);

        // Soft outer luminous bloom.
        canvas.drawPath(
          activeSegment,
          Paint()
            ..shader = shader
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth * 3.4
            ..strokeCap = StrokeCap.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
        );

        // Crisp core gradient beam.
        canvas.drawPath(
          activeSegment,
          Paint()
            ..shader = shader
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth * 1.15
            ..strokeCap = StrokeCap.round,
        );

        // Glowing comet head pinpoint at the leading tip.
        final tip = metric.getTangentForOffset(endDist);
        if (tip != null) {
          canvas.drawCircle(
            tip.position,
            5.0,
            Paint()
              ..color = beamColors.first.withValues(alpha: 0.55)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
          );
          canvas.drawCircle(
            tip.position,
            2.4,
            Paint()..color = Colors.white,
          );
        }
      }
    }

    // 3. Iconic top anchor node (outer ring + glowing inner indicator dot).
    final isActive = activeProgress > 0.01;
    final dotColor = isActive ? beamColors.first : const Color(0xFF10B981);

    canvas.drawCircle(
      originCenter,
      8.5,
      Paint()
        ..color = isDark ? const Color(0xFF0F1014) : Colors.white
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      originCenter,
      8.5,
      Paint()
        ..color = isActive
            ? dotColor.withValues(alpha: 0.45)
            : trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(
      originCenter,
      4.0,
      Paint()
        ..color = dotColor
        ..style = PaintingStyle.fill,
    );
  }

  List<double> _buildStops(int count) {
    if (count <= 1) return const [0.0];
    return List.generate(count, (i) => i / (count - 1));
  }

  @override
  bool shouldRepaint(_TracingBeamPainter oldDelegate) {
    return oldDelegate.headProgress != headProgress ||
        oldDelegate.tailProgress != tailProgress ||
        oldDelegate.activeProgress != activeProgress ||
        oldDelegate.beamColors != beamColors ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.isDark != isDark;
  }
}
