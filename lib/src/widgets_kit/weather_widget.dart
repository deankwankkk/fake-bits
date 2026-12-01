import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Weather condition states rendered by [BitsWeatherWidget].
enum WeatherCondition { sunny, cloudy, rainy, snowy }

/// Single hourly forecast slot used inside [BitsWeatherWidget].
@immutable
class BitsHourlyForecast {
  const BitsHourlyForecast({
    required this.time,
    required this.temperature,
    required this.condition,
  });

  final String time;
  final int temperature;
  final WeatherCondition condition;
}

/// Refined compact weather micro-widget with a custom-painted minimal glyph,
/// large tabular temperature, high/low readout, location, and a 4-slot hourly
/// mini forecast strip.
class BitsWeatherWidget extends StatefulWidget {
  const BitsWeatherWidget({
    super.key,
    this.location = 'San Francisco',
    this.temperature = 19,
    this.high = 22,
    this.low = 13,
    this.condition = WeatherCondition.sunny,
    this.conditionLabel,
    this.unit = '°',
    this.hourly,
    this.width,
  });

  final String location;
  final int temperature;
  final int high;
  final int low;
  final WeatherCondition condition;
  final String? conditionLabel;
  final String unit;
  final List<BitsHourlyForecast>? hourly;
  final double? width;

  @override
  State<BitsWeatherWidget> createState() => _BitsWeatherWidgetState();
}

class _BitsWeatherWidgetState extends State<BitsWeatherWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientController;
  int? _hoveredSlot;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _ambientController.stop();
      _ambientController.value = 0;
    } else if (!_ambientController.isAnimating) {
      _ambientController.repeat();
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
    super.dispose();
  }

  String _defaultConditionLabel(WeatherCondition c) => switch (c) {
        WeatherCondition.sunny => 'Clear Sky',
        WeatherCondition.cloudy => 'Partly Cloudy',
        WeatherCondition.rainy => 'Light Rain',
        WeatherCondition.snowy => 'Snowfall',
      };

  List<BitsHourlyForecast> _resolvedHourly() {
    if (widget.hourly != null && widget.hourly!.isNotEmpty) {
      return widget.hourly!.take(4).toList(growable: false);
    }
    return [
      BitsHourlyForecast(
        time: '13:00',
        temperature: widget.temperature,
        condition: widget.condition,
      ),
      BitsHourlyForecast(
        time: '15:00',
        temperature: widget.temperature + 2,
        condition: widget.condition == WeatherCondition.rainy
            ? WeatherCondition.cloudy
            : widget.condition,
      ),
      BitsHourlyForecast(
        time: '17:00',
        temperature: widget.temperature - 1,
        condition: WeatherCondition.cloudy,
      ),
      BitsHourlyForecast(
        time: '19:00',
        temperature: widget.low + 2,
        condition: widget.condition == WeatherCondition.snowy
            ? WeatherCondition.snowy
            : WeatherCondition.cloudy,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final slots = _resolvedHourly();
    final label =
        widget.conditionLabel ?? _defaultConditionLabel(widget.condition);

    return LayoutBuilder(
      builder: (context, constraints) {
        final resolvedWidth = widget.width ??
            (constraints.maxWidth.isFinite ? null : 264.0);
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                        color: theme.foreground,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.mutedForeground,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AnimatedBuilder(
                animation: _ambientController,
                builder: (context, _) {
                  return SizedBox(
                    width: 40,
                    height: 40,
                    child: CustomPaint(
                      painter: _WeatherGlyphPainter(
                        condition: widget.condition,
                        phase: _ambientController.value,
                        foreground: theme.foreground,
                        muted: theme.mutedForeground,
                        sunColor: theme.warning,
                        rainColor: theme.info,
                        snowColor: theme.foreground,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    '${widget.temperature}${widget.unit}',
                    style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w400,
                      letterSpacing: -2.2,
                      height: 1.0,
                      color: theme.foreground,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _RangeBadge(
                      prefix: 'H',
                      value: '${widget.high}${widget.unit}',
                      theme: theme,
                    ),
                    const SizedBox(width: 8),
                    _RangeBadge(
                      prefix: 'L',
                      value: '${widget.low}${widget.unit}',
                      theme: theme,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(height: 1, thickness: 1, color: theme.border),
          const SizedBox(height: 12),
          Row(
            children: [
              for (int i = 0; i < slots.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: MouseRegion(
                    onEnter: (_) => setState(() => _hoveredSlot = i),
                    onExit: (_) => setState(() {
                      if (_hoveredSlot == i) _hoveredSlot = null;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _hoveredSlot == i
                            ? theme.surfaceHover
                            : theme.surfaceElevated.withValues(alpha: 0.6),
                        borderRadius: theme.borderRadiusSm,
                        border: Border.all(
                          color: _hoveredSlot == i
                              ? theme.borderStrong
                              : theme.border,
                          width: 1,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            slots[i].time,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: theme.mutedForeground,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CustomPaint(
                              painter: _WeatherGlyphPainter(
                                condition: slots[i].condition,
                                phase: 0,
                                foreground: theme.foreground,
                                muted: theme.mutedForeground,
                                sunColor: theme.warning,
                                rainColor: theme.info,
                                snowColor: theme.foreground,
                                compact: true,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${slots[i].temperature}${widget.unit}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: theme.foreground,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
        );
      },
    );
  }
}

class _RangeBadge extends StatelessWidget {
  const _RangeBadge({
    required this.prefix,
    required this.value,
    required this.theme,
  });

  final String prefix;
  final String value;
  final BitsThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          prefix,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: theme.mutedForeground,
          ),
        ),
        const SizedBox(width: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: theme.foreground,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _WeatherGlyphPainter extends CustomPainter {
  const _WeatherGlyphPainter({
    required this.condition,
    required this.phase,
    required this.foreground,
    required this.muted,
    required this.sunColor,
    required this.rainColor,
    required this.snowColor,
    this.compact = false,
  });

  final WeatherCondition condition;
  final double phase;
  final Color foreground;
  final Color muted;
  final Color sunColor;
  final Color rainColor;
  final Color snowColor;
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final c = Offset(size.width / 2, size.height / 2);
    final strokeW = compact ? 1.3 : 1.7;

    switch (condition) {
      case WeatherCondition.sunny:
        _paintSun(canvas, c, s, strokeW);
      case WeatherCondition.cloudy:
        _paintCloud(canvas, c, s, strokeW, yOffset: 0);
      case WeatherCondition.rainy:
        _paintCloud(canvas, c, s, strokeW, yOffset: -s * 0.10);
        _paintRain(canvas, c, s, strokeW);
      case WeatherCondition.snowy:
        _paintSnow(canvas, c, s, strokeW);
    }
  }

  void _paintSun(Canvas canvas, Offset c, double s, double strokeW) {
    final coreR = s * 0.22;
    canvas.drawCircle(
      c,
      coreR,
      Paint()..color = sunColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      c,
      coreR,
      Paint()
        ..color = sunColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW,
    );

    final rayPaint = Paint()
      ..color = sunColor
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round;
    final rot = phase * math.pi * 2;
    final inner = s * 0.32;
    final outer = s * 0.43;
    for (int i = 0; i < 8; i++) {
      final a = rot + (i / 8.0) * math.pi * 2;
      canvas.drawLine(
        Offset(c.dx + math.cos(a) * inner, c.dy + math.sin(a) * inner),
        Offset(c.dx + math.cos(a) * outer, c.dy + math.sin(a) * outer),
        rayPaint,
      );
    }
  }

  void _paintCloud(
    Canvas canvas,
    Offset c,
    double s,
    double strokeW, {
    required double yOffset,
  }) {
    final cy = c.dy + yOffset;
    final path = Path();
    final left = c.dx - s * 0.34;
    final right = c.dx + s * 0.34;
    final bottom = cy + s * 0.16;

    path.moveTo(left + s * 0.12, bottom);
    path.lineTo(right - s * 0.10, bottom);
    path.arcToPoint(
      Offset(right - s * 0.12, bottom - s * 0.22),
      radius: Radius.circular(s * 0.12),
      clockwise: false,
    );
    path.arcToPoint(
      Offset(c.dx - s * 0.14, bottom - s * 0.26),
      radius: Radius.circular(s * 0.19),
      clockwise: false,
    );
    path.arcToPoint(
      Offset(left + s * 0.12, bottom),
      radius: Radius.circular(s * 0.13),
      clockwise: false,
    );
    path.close();

    canvas.drawPath(
      path,
      Paint()..color = foreground.withValues(alpha: 0.08),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = foreground.withValues(alpha: 0.88)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _paintRain(Canvas canvas, Offset c, double s, double strokeW) {
    final paint = Paint()
      ..color = rainColor
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round;

    final topY = c.dy + s * 0.14;
    final dropLen = s * 0.17;
    final dx = -s * 0.05;
    for (int i = -1; i <= 1; i++) {
      final drift = ((phase * 3 + (i + 1) * 0.33) % 1.0) * s * 0.08;
      final x = c.dx + i * s * 0.16;
      final y = topY + drift;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + dx, y + dropLen),
        paint,
      );
    }
  }

  void _paintSnow(Canvas canvas, Offset c, double s, double strokeW) {
    final paint = Paint()
      ..color = snowColor.withValues(alpha: 0.88)
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round;

    final r = s * 0.34;
    final rot = phase * math.pi * 0.5;
    for (int i = 0; i < 3; i++) {
      final a = rot + (i / 3.0) * math.pi;
      canvas.drawLine(
        Offset(c.dx - math.cos(a) * r, c.dy - math.sin(a) * r),
        Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r),
        paint,
      );
    }
    if (!compact) {
      for (int i = 0; i < 6; i++) {
        final a = rot + (i / 6.0) * math.pi * 2;
        final tip = Offset(
          c.dx + math.cos(a) * (r * 0.68),
          c.dy + math.sin(a) * (r * 0.68),
        );
        final branchLen = s * 0.10;
        for (final sign in const [-1.0, 1.0]) {
          final ba = a + sign * 0.72;
          canvas.drawLine(
            tip,
            Offset(
              tip.dx + math.cos(ba) * branchLen,
              tip.dy + math.sin(ba) * branchLen,
            ),
            paint,
          );
        }
      }
    }
    canvas.drawCircle(c, compact ? 1.4 : 2.2, Paint()..color = rainColor);
  }

  @override
  bool shouldRepaint(_WeatherGlyphPainter oldDelegate) {
    return oldDelegate.condition != condition ||
        oldDelegate.phase != phase ||
        oldDelegate.foreground != foreground ||
        oldDelegate.sunColor != sunColor ||
        oldDelegate.rainColor != rainColor;
  }
}
