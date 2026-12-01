import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Milestone data model for [AceternityTimeline].
@immutable
class TimelineEntry {
  const TimelineEntry({
    required this.title,
    required this.content,
    this.subtitle,
  });

  /// Bold left-column year, version, or milestone heading (e.g. `'2024'`).
  final String title;

  /// Rich content widget rendered in the right column for this milestone.
  final Widget content;

  /// Optional secondary caption displayed below [title].
  final String? subtitle;
}

/// Vertical scroll-reactive milestone timeline inspired by Aceternity UI's
/// Timeline component.
///
/// Pairs bold left-column year/version headings and circular milestone nodes
/// with right-column rich content cards, united by a glowing vertical gradient
/// beam that smoothly fills down the track based on scroll position or an
/// explicit [progress] value (`0.0..1.0`).
class AceternityTimeline extends StatefulWidget {
  const AceternityTimeline({
    super.key,
    required this.entries,
    this.beamColors = const [
      Color(0xFFA855F7),
      Color(0xFF3B82F6),
      Color(0xFF06B6D4),
    ],
    this.progress,
    this.controller,
    this.scrollable = true,
    this.heading,
    this.subheading,
    this.trackColor,
    this.nodeColor,
    this.beamWidth = 2.5,
    this.leftColumnWidth = 190.0,
    this.entrySpacing = 48.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
  });

  /// Ordered vertical list of timeline milestones.
  final List<TimelineEntry> entries;

  /// Multi-stop gradient colors for the luminous vertical beam.
  final List<Color> beamColors;

  /// Optional manual normalized beam fill in `[0.0, 1.0]` (ideal for
  /// interactive Playground scrubbing or external scroll drivers).
  final double? progress;

  /// Optional external [ScrollController] used when [scrollable] is true.
  final ScrollController? controller;

  /// Whether the timeline wraps itself in an internal [SingleChildScrollView].
  final bool scrollable;

  /// Optional editorial title displayed above the timeline track.
  final String? heading;

  /// Optional editorial subtitle displayed below [heading].
  final String? subheading;

  /// Base vertical rail track color override.
  final Color? trackColor;

  /// Circular milestone node fill override.
  final Color? nodeColor;

  /// Core thickness of the vertical gradient beam.
  final double beamWidth;

  /// Width reserved for the left node + year heading column on wide layouts.
  final double leftColumnWidth;

  /// Vertical gap between consecutive timeline entries.
  final double entrySpacing;

  /// Outer padding around the timeline content.
  final EdgeInsetsGeometry padding;

  @override
  State<AceternityTimeline> createState() => _AceternityTimelineState();
}

class _AceternityTimelineState extends State<AceternityTimeline>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  ScrollController? _internalController;
  Duration _lastElapsed = Duration.zero;

  double _targetProgress = 0.25;
  double _currentProgress = 0.25;

  ScrollController get _effectiveController =>
      widget.controller ?? (_internalController ??= ScrollController());

  @override
  void initState() {
    super.initState();
    _targetProgress = (widget.progress ?? 0.22).clamp(0.0, 1.0);
    _currentProgress = _targetProgress;
    _ticker = createTicker(_onTick);

    if (widget.scrollable) {
      _effectiveController.addListener(_onScroll);
    }
  }

  @override
  void didUpdateWidget(AceternityTimeline oldWidget) {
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
    } else if (oldWidget.progress != null && widget.scrollable) {
      _onScroll();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    if (widget.scrollable) {
      (widget.controller ?? _internalController)?.removeListener(_onScroll);
    }
    _internalController?.dispose();
    super.dispose();
  }

  void _ensureTicking() {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _currentProgress = _targetProgress;
      setState(() {});
      return;
    }
    if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  void _onScroll() {
    if (widget.progress != null) return;
    if (!_effectiveController.hasClients) return;
    final position = _effectiveController.position;
    final maxExtent = position.maxScrollExtent;
    final next = maxExtent <= 0.0
        ? 0.35
        : (0.12 + 0.88 * (position.pixels / maxExtent)).clamp(0.0, 1.0);
    if ((next - _targetProgress).abs() > 0.0008) {
      _targetProgress = next;
      _ensureTicking();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 1 / 60
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastElapsed = elapsed;

    final factor = 1.0 - math.exp(-12.0 * dt);
    _currentProgress += (_targetProgress - _currentProgress) * factor;

    if ((_targetProgress - _currentProgress).abs() < 0.0008) {
      _currentProgress = _targetProgress;
      _ticker.stop();
    }

    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final resolvedTrackColor = widget.trackColor ??
        (theme.isDark
            ? Colors.white.withValues(alpha: 0.12)
            : Colors.black.withValues(alpha: 0.10));
    final resolvedBeamColors = widget.beamColors.length >= 2
        ? widget.beamColors
        : [
            widget.beamColors.isNotEmpty
                ? widget.beamColors.first
                : const Color(0xFFA855F7),
            const Color(0xFF3B82F6),
          ];

    const nodeOuterSize = 36.0;
    const railX = nodeOuterSize * 0.5;

    Widget timelineBody = LayoutBuilder(
      builder: (context, constraints) {
        final isWide =
            !constraints.maxWidth.isFinite || constraints.maxWidth >= 560;
        final totalEntries = widget.entries.length;

        return Padding(
          padding: widget.padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if ((widget.heading != null && widget.heading!.isNotEmpty) ||
                  (widget.subheading != null &&
                      widget.subheading!.isNotEmpty)) ...[
                if (widget.heading != null && widget.heading!.isNotEmpty)
                  Text(
                    widget.heading!,
                    style: TextStyle(
                      color: theme.foreground,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.7,
                      height: 1.2,
                    ),
                  ),
                if (widget.subheading != null &&
                    widget.subheading!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Text(
                      widget.subheading!,
                      style: TextStyle(
                        color: theme.mutedForeground,
                        fontSize: 14.5,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 36),
              ],
              Stack(
                children: [
                  // Continuous vertical rail & glowing gradient beam
                  Positioned.fill(
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _TimelineBeamPainter(
                            railX: railX,
                            progress: _currentProgress,
                            trackColor: resolvedTrackColor,
                            beamColors: resolvedBeamColors,
                            beamWidth: widget.beamWidth,
                            isDark: theme.isDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < totalEntries; i++) ...[
                        _TimelineRow(
                          entry: widget.entries[i],
                          isWide: isWide,
                          leftColumnWidth: widget.leftColumnWidth,
                          nodeOuterSize: nodeOuterSize,
                          isReached: _currentProgress >=
                              (totalEntries <= 1
                                  ? 0.02
                                  : (i / (totalEntries - 1)) * 0.84 + 0.02),
                          beamAccent: resolvedBeamColors[
                              i % resolvedBeamColors.length],
                          nodeColor: widget.nodeColor,
                          theme: theme,
                        ),
                        if (i < totalEntries - 1)
                          SizedBox(height: widget.entrySpacing),
                      ],
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );

    if (!widget.scrollable) {
      return timelineBody;
    }

    return SingleChildScrollView(
      controller: _effectiveController,
      child: timelineBody,
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.entry,
    required this.isWide,
    required this.leftColumnWidth,
    required this.nodeOuterSize,
    required this.isReached,
    required this.beamAccent,
    required this.nodeColor,
    required this.theme,
  });

  final TimelineEntry entry;
  final bool isWide;
  final double leftColumnWidth;
  final double nodeOuterSize;
  final bool isReached;
  final Color beamAccent;
  final Color? nodeColor;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    final activeDotColor = nodeColor ??
        (isReached
            ? beamAccent
            : (theme.isDark
                ? const Color(0xFF3F3F46)
                : const Color(0xFFD4D4D8)));

    final node = AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      width: nodeOuterSize,
      height: nodeOuterSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: theme.background,
        border: Border.all(
          color: isReached
              ? beamAccent.withValues(alpha: 0.45)
              : theme.border,
          width: 1.0,
        ),
        boxShadow: isReached
            ? [
                BoxShadow(
                  color: beamAccent.withValues(
                    alpha: theme.isDark ? 0.35 : 0.22,
                  ),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          width: isReached ? 13 : 11,
          height: isReached ? 13 : 11,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: activeDotColor,
            border: Border.all(
              color: isReached
                  ? Colors.white.withValues(alpha: 0.65)
                  : theme.borderStrong,
              width: 1.2,
            ),
          ),
        ),
      ),
    );

    final titleColor = isReached
        ? theme.foreground
        : theme.mutedForeground.withValues(alpha: theme.isDark ? 0.85 : 0.9);

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          style: TextStyle(
            color: titleColor,
            fontSize: isWide ? 30 : 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.8,
            height: 1.15,
          ),
          child: Text(entry.title),
        ),
        if (entry.subtitle != null && entry.subtitle!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            entry.subtitle!,
            style: TextStyle(
              color: theme.mutedForeground,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: leftColumnWidth,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                node,
                const SizedBox(width: 18),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1, right: 12),
                    child: titleBlock,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: entry.content,
            ),
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        node,
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: titleBlock,
              ),
              const SizedBox(height: 14),
              entry.content,
            ],
          ),
        ),
      ],
    );
  }
}

class _TimelineBeamPainter extends CustomPainter {
  const _TimelineBeamPainter({
    required this.railX,
    required this.progress,
    required this.trackColor,
    required this.beamColors,
    required this.beamWidth,
    required this.isDark,
  });

  final double railX;
  final double progress;
  final Color trackColor;
  final List<Color> beamColors;
  final double beamWidth;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.height <= 4) return;

    const topPad = 14.0;
    final bottomY = math.max(topPad + 1.0, size.height - 8.0);
    final trackHeight = bottomY - topPad;
    final trackRect = Rect.fromLTWH(railX - 4, topPad, 8, trackHeight);

    // Subtle vertical base track fading gracefully at top & bottom ends.
    final trackPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          trackColor.withValues(alpha: 0.0),
          trackColor,
          trackColor,
          trackColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.08, 0.92, 1.0],
      ).createShader(trackRect)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(railX, topPad),
      Offset(railX, bottomY),
      trackPaint,
    );

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0.002) return;

    final beamEndY = topPad + trackHeight * clamped;
    final beamRect =
        Rect.fromLTWH(railX - 10, topPad, 20, math.max(2.0, beamEndY - topPad));

    // Build Aceternity-style top-faded gradient stops.
    final gradientColors = <Color>[
      beamColors.first.withValues(alpha: 0.0),
      ...beamColors,
    ];
    final stops = <double>[
      0.0,
      for (int i = 0; i < beamColors.length; i++)
        0.12 + 0.88 * (i / math.max(1, beamColors.length - 1)),
    ];

    // Luminous outer glow aura
    final glowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: gradientColors
            .map((c) => c.withValues(alpha: (c.a * (isDark ? 0.55 : 0.36))))
            .toList(),
        stops: stops,
      ).createShader(beamRect)
      ..strokeWidth = beamWidth * 3.6
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);

    canvas.drawLine(
      Offset(railX, topPad),
      Offset(railX, beamEndY),
      glowPaint,
    );

    // Crisp luminous core stroke
    final corePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: gradientColors,
        stops: stops,
      ).createShader(beamRect)
      ..strokeWidth = beamWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(railX, topPad),
      Offset(railX, beamEndY),
      corePaint,
    );

    // Bright tip beacon right at the leading edge of the beam
    final tipColor = beamColors.last;
    final tipGlow = Paint()
      ..color = tipColor.withValues(alpha: isDark ? 0.65 : 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawCircle(Offset(railX, beamEndY), beamWidth * 1.9, tipGlow);

    final tipCore = Paint()
      ..color = Color.lerp(tipColor, Colors.white, 0.55)!;
    canvas.drawCircle(Offset(railX, beamEndY), beamWidth * 0.9, tipCore);
  }

  @override
  bool shouldRepaint(_TimelineBeamPainter oldDelegate) {
    return oldDelegate.railX != railX ||
        oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.beamColors != beamColors ||
        oldDelegate.beamWidth != beamWidth ||
        oldDelegate.isDark != isDark;
  }
}
