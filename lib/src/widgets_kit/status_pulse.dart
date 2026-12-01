import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Health status states rendered by [BitsStatusPulse].
enum BitsServiceStatus { operational, degraded, incident }

/// Live service health badge & mini uptime-history bar widget with an animated
/// concentric radar pulse ring.
class BitsStatusPulse extends StatefulWidget {
  const BitsStatusPulse({
    super.key,
    this.serviceName = 'API Gateway',
    this.status = BitsServiceStatus.operational,
    this.statusLabel,
    this.uptimePercent = '99.98%',
    this.latencyMs = 28,
    this.history,
    this.compact = false,
    this.width,
  });

  final String serviceName;
  final BitsServiceStatus status;
  final String? statusLabel;
  final String uptimePercent;
  final int? latencyMs;
  final List<BitsServiceStatus>? history;

  /// When true, renders only the compact live status pill with radar pulse.
  final bool compact;

  final double? width;

  @override
  State<BitsStatusPulse> createState() => _BitsStatusPulseState();
}

class _BitsStatusPulseState extends State<BitsStatusPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  int? _hoveredBar;
  bool _disableAnimations = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _disableAnimations = disable;
    if (disable) {
      _pulseController.stop();
      _pulseController.value = 0.0;
    } else if (!_pulseController.isAnimating) {
      _pulseController.repeat();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Color _statusColor(BitsServiceStatus s, BitsThemeData theme) => switch (s) {
        BitsServiceStatus.operational => theme.success,
        BitsServiceStatus.degraded => theme.warning,
        BitsServiceStatus.incident => theme.destructive,
      };

  String _defaultLabel(BitsServiceStatus s) => switch (s) {
        BitsServiceStatus.operational => 'Operational',
        BitsServiceStatus.degraded => 'Degraded',
        BitsServiceStatus.incident => 'Incident',
      };

  List<BitsServiceStatus> _resolvedHistory() {
    if (widget.history != null && widget.history!.isNotEmpty) {
      return widget.history!;
    }
    return List<BitsServiceStatus>.generate(30, (i) {
      if (i == 29) return widget.status;
      if (i == 11) return BitsServiceStatus.degraded;
      if (i == 23 && widget.status == BitsServiceStatus.incident) {
        return BitsServiceStatus.incident;
      }
      if (i == 21 && widget.status != BitsServiceStatus.operational) {
        return BitsServiceStatus.degraded;
      }
      return BitsServiceStatus.operational;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final activeColor = _statusColor(widget.status, theme);
    final label = widget.statusLabel ?? _defaultLabel(widget.status);

    final pulseBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: activeColor.withValues(alpha: 0.10),
        borderRadius: theme.borderRadiusSm,
        border: Border.all(
          color: activeColor.withValues(alpha: 0.26),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) {
              return SizedBox(
                width: 14,
                height: 14,
                child: CustomPaint(
                  painter: _RadarPulsePainter(
                    phase: _pulseController.value,
                    color: activeColor,
                    reducedMotion: _disableAnimations,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: activeColor,
            ),
          ),
        ],
      ),
    );

    if (widget.compact) {
      return pulseBadge;
    }

    final bars = _resolvedHistory();
    final hovered = _hoveredBar;
    final footerLeft = hovered != null
        ? 'Day ${hovered + 1} · ${_defaultLabel(bars[hovered])}'
        : '${bars.length}d uptime';

    return LayoutBuilder(
      builder: (context, constraints) {
        final resolvedWidth = widget.width ??
            (constraints.maxWidth.isFinite ? null : 280.0);
        return Container(
          width: resolvedWidth,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: theme.borderRadiusLg,
            border: Border.all(color: theme.border, width: 1),
          ),
          child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.serviceName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                        color: theme.foreground,
                      ),
                    ),
                    if (widget.latencyMs != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${widget.latencyMs} ms avg latency',
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.mutedForeground,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              pulseBadge,
            ],
          ),
          const SizedBox(height: 16),
          // 30-day mini uptime bar strip.
          SizedBox(
            height: 24,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < bars.length; i++) ...[
                  if (i > 0) const SizedBox(width: 2.5),
                  Expanded(
                    child: MouseRegion(
                      onEnter: (_) => setState(() => _hoveredBar = i),
                      onExit: (_) => setState(() {
                        if (_hoveredBar == i) _hoveredBar = null;
                      }),
                      child: AnimatedContainer(
                        duration: _disableAnimations
                            ? Duration.zero
                            : const Duration(milliseconds: 120),
                        margin: EdgeInsets.symmetric(
                          vertical: hovered == i ? 0 : 2,
                        ),
                        decoration: BoxDecoration(
                          color: _statusColor(bars[i], theme).withValues(
                            alpha: hovered == i ? 1.0 : 0.78,
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                footerLeft,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight:
                      hovered != null ? FontWeight.w600 : FontWeight.w500,
                  color: hovered != null
                      ? theme.foreground
                      : theme.mutedForeground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                widget.uptimePercent,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: theme.foreground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
        );
      },
    );
  }
}

class _RadarPulsePainter extends CustomPainter {
  const _RadarPulsePainter({
    required this.phase,
    required this.color,
    required this.reducedMotion,
  });

  final double phase;
  final Color color;
  final bool reducedMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.shortestSide / 2;

    if (reducedMotion) {
      canvas.drawCircle(
        center,
        maxR * 0.78,
        Paint()..color = color.withValues(alpha: 0.22),
      );
    } else {
      for (final offset in const [0.0, 0.5]) {
        final t = (phase + offset) % 1.0;
        final radius = 2.5 + (maxR - 2.5) * Curves.easeOut.transform(t);
        final alpha = (1.0 - t) * 0.55;
        canvas.drawCircle(
          center,
          radius,
          Paint()
            ..color = color.withValues(alpha: alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }
    }

    canvas.drawCircle(center, 3.0, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_RadarPulsePainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.color != color ||
        oldDelegate.reducedMotion != reducedMotion;
  }
}
