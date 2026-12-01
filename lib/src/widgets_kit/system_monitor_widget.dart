import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Live CPU / Memory / GPU telemetry micro-widget with custom-painted minimal
/// segmented bar gauges, tabular percentages, and an interactive live
/// fluctuation toggle.
class BitsSystemMonitorWidget extends StatefulWidget {
  const BitsSystemMonitorWidget({
    super.key,
    this.title = 'System Telemetry',
    this.cpuUsage = 0.38,
    this.memoryUsage = 0.62,
    this.gpuUsage = 0.26,
    this.memoryDetail = '19.8 / 32 GB',
    this.cpuDetail = '10-core',
    this.gpuDetail = 'Integrated',
    this.initialLive = true,
    this.showLiveToggle = true,
    this.width,
  });

  final String title;
  final double cpuUsage;
  final double memoryUsage;
  final double gpuUsage;
  final String memoryDetail;
  final String cpuDetail;
  final String gpuDetail;
  final bool initialLive;
  final bool showLiveToggle;
  final double? width;

  @override
  State<BitsSystemMonitorWidget> createState() =>
      _BitsSystemMonitorWidgetState();
}

class _BitsSystemMonitorWidgetState extends State<BitsSystemMonitorWidget> {
  final math.Random _rng = math.Random(42);
  Timer? _sampleTimer;
  late bool _live;
  late double _cpu;
  late double _mem;
  late double _gpu;
  bool _disableAnimations = false;

  @override
  void initState() {
    super.initState();
    _live = widget.initialLive;
    _cpu = widget.cpuUsage.clamp(0.0, 1.0);
    _mem = widget.memoryUsage.clamp(0.0, 1.0);
    _gpu = widget.gpuUsage.clamp(0.0, 1.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_disableAnimations != disable || (_live && _sampleTimer == null)) {
      _disableAnimations = disable;
      _syncTimer();
    }
  }

  @override
  void didUpdateWidget(BitsSystemMonitorWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cpuUsage != widget.cpuUsage) {
      _cpu = widget.cpuUsage.clamp(0.0, 1.0);
    }
    if (oldWidget.memoryUsage != widget.memoryUsage) {
      _mem = widget.memoryUsage.clamp(0.0, 1.0);
    }
    if (oldWidget.gpuUsage != widget.gpuUsage) {
      _gpu = widget.gpuUsage.clamp(0.0, 1.0);
    }
  }

  void _syncTimer() {
    _sampleTimer?.cancel();
    _sampleTimer = null;
    if (!_live || _disableAnimations) return;
    _sampleTimer = Timer.periodic(const Duration(milliseconds: 1400), (_) {
      if (!mounted) return;
      setState(() {
        _cpu = _drift(_cpu, widget.cpuUsage, 0.08);
        _mem = _drift(_mem, widget.memoryUsage, 0.03);
        _gpu = _drift(_gpu, widget.gpuUsage, 0.09);
      });
    });
  }

  double _drift(double current, double anchor, double spread) {
    final step = (_rng.nextDouble() - 0.5) * spread;
    final pull = (anchor - current) * 0.25;
    return (current + step + pull).clamp(0.05, 0.96);
  }

  void _toggleLive() {
    setState(() => _live = !_live);
    _syncTimer();
  }

  Color _metricColor(double value, BitsThemeData theme) {
    if (value >= 0.88) return theme.destructive;
    if (value >= 0.72) return theme.warning;
    return theme.preset == BitsColorPreset.industrial
        ? theme.primary
        : theme.foreground;
  }

  @override
  void dispose() {
    _sampleTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final animDuration = _disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 420);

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
                child: Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                    color: theme.foreground,
                  ),
                ),
              ),
              if (widget.showLiveToggle)
                _LiveToggleChip(
                  live: _live,
                  theme: theme,
                  onTap: _toggleLive,
                ),
            ],
          ),
          const SizedBox(height: 16),
          _TelemetryRow(
            label: 'CPU',
            detail: widget.cpuDetail,
            value: _cpu,
            fillColor: _metricColor(_cpu, theme),
            duration: animDuration,
            theme: theme,
          ),
          const SizedBox(height: 14),
          _TelemetryRow(
            label: 'MEM',
            detail: widget.memoryDetail,
            value: _mem,
            fillColor: _metricColor(_mem, theme),
            duration: animDuration,
            theme: theme,
          ),
          const SizedBox(height: 14),
          _TelemetryRow(
            label: 'GPU',
            detail: widget.gpuDetail,
            value: _gpu,
            fillColor: _metricColor(_gpu, theme),
            duration: animDuration,
            theme: theme,
          ),
        ],
      ),
        );
      },
    );
  }
}

class _LiveToggleChip extends StatefulWidget {
  const _LiveToggleChip({
    required this.live,
    required this.theme,
    required this.onTap,
  });

  final bool live;
  final BitsThemeData theme;
  final VoidCallback onTap;

  @override
  State<_LiveToggleChip> createState() => _LiveToggleChipState();
}

class _LiveToggleChipState extends State<_LiveToggleChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final dotColor =
        widget.live ? widget.theme.success : widget.theme.mutedForeground;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: _hovered
                ? widget.theme.surfaceHover
                : widget.theme.surfaceElevated,
            borderRadius: widget.theme.borderRadiusSm,
            border: Border.all(
              color: _hovered ? widget.theme.borderStrong : widget.theme.border,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                widget.live ? 'LIVE' : 'PAUSED',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: widget.live
                      ? widget.theme.foreground
                      : widget.theme.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TelemetryRow extends StatelessWidget {
  const _TelemetryRow({
    required this.label,
    required this.detail,
    required this.value,
    required this.fillColor,
    required this.duration,
    required this.theme,
  });

  final String label;
  final String detail;
  final double value;
  final Color fillColor;
  final Duration duration;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, animatedVal, _) {
        final pct = (animatedVal * 100).round();

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    color: theme.foreground,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.mutedForeground,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Text(
                  '$pct%',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.foreground,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            SizedBox(
              height: 10,
              child: CustomPaint(
                painter: _SegmentedGaugePainter(
                  value: animatedVal,
                  activeColor: fillColor,
                  inactiveColor: theme.surfaceElevated,
                  borderColor: theme.border,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SegmentedGaugePainter extends CustomPainter {
  const _SegmentedGaugePainter({
    required this.value,
    required this.activeColor,
    required this.inactiveColor,
    required this.borderColor,
  });

  final double value;
  final Color activeColor;
  final Color inactiveColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    const segments = 24;
    const gap = 2.5;
    final segW = (size.width - gap * (segments - 1)) / segments;
    if (segW <= 0) return;

    final filledFloat = value.clamp(0.0, 1.0) * segments;
    final fullCount = filledFloat.floor();
    final partial = filledFloat - fullCount;

    final inactivePaint = Paint()..color = inactiveColor;
    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;

    for (int i = 0; i < segments; i++) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(i * (segW + gap), 0, segW, size.height),
        const Radius.circular(1.5),
      );
      if (i < fullCount) {
        canvas.drawRRect(rect, Paint()..color = activeColor);
      } else if (i == fullCount && partial > 0.15) {
        canvas.drawRRect(
          rect,
          Paint()..color = activeColor.withValues(alpha: partial.clamp(0.25, 0.9)),
        );
      } else {
        canvas.drawRRect(rect, inactivePaint);
        canvas.drawRRect(rect, borderPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_SegmentedGaugePainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor;
  }
}
