import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Display mode for [BitsClockWidget].
enum BitsClockMode { analog, digital }

/// Swiss/Braun-inspired live analog + digital studio clock micro-widget.
///
/// Features crisp dial ticks, a contrasting sweep or step second hand,
/// city/timezone metadata, and an interactive analog/digital mode toggle.
class BitsClockWidget extends StatefulWidget {
  const BitsClockWidget({
    super.key,
    this.city = 'Zurich',
    this.utcOffset,
    this.timezoneLabel,
    this.initialMode = BitsClockMode.analog,
    this.smoothSweep = true,
    this.use24Hour = true,
    this.showModeToggle = true,
    this.secondHandColor,
    this.dialSize = 148,
    this.width,
  });

  /// City or studio label displayed in the widget header.
  final String city;

  /// Optional UTC offset. When null, uses the local system timezone.
  final Duration? utcOffset;

  /// Optional short timezone tag (e.g. `'CET'`, `'UTC+1'`).
  final String? timezoneLabel;

  /// Initial display presentation (analog dial or digital readout).
  final BitsClockMode initialMode;

  /// Whether the analog second hand sweeps continuously via a [Ticker].
  /// Automatically falls back to 1-second steps when reduced motion is active.
  final bool smoothSweep;

  /// Formats digital hours in 24-hour (`14:05`) or 12-hour (`02:05 PM`) style.
  final bool use24Hour;

  /// Shows the compact analog/digital switcher in the header.
  final bool showModeToggle;

  /// Optional override for the contrasting second hand color.
  final Color? secondHandColor;

  /// Diameter of the analog clock face.
  final double dialSize;

  /// Optional explicit outer card width.
  final double? width;

  @override
  State<BitsClockWidget> createState() => _BitsClockWidgetState();
}

class _BitsClockWidgetState extends State<BitsClockWidget>
    with SingleTickerProviderStateMixin {
  late BitsClockMode _mode;
  late DateTime _now;
  Ticker? _ticker;
  Timer? _timer;
  bool _disableAnimations = false;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _now = _currentTime();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_disableAnimations != disable || (_ticker == null && _timer == null)) {
      _disableAnimations = disable;
      _syncClockDriver();
    }
  }

  @override
  void didUpdateWidget(BitsClockWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.smoothSweep != widget.smoothSweep ||
        oldWidget.utcOffset != widget.utcOffset) {
      _now = _currentTime();
      _syncClockDriver();
    }
  }

  DateTime _currentTime() {
    final offset = widget.utcOffset;
    if (offset == null) return DateTime.now();
    return DateTime.now().toUtc().add(offset);
  }

  void _syncClockDriver() {
    _stopDrivers();
    final useSweep = widget.smoothSweep &&
        !_disableAnimations &&
        _mode == BitsClockMode.analog;

    if (useSweep) {
      _ticker = createTicker((_) {
        final next = _currentTime();
        if (mounted) {
          setState(() => _now = next);
        }
      })
        ..start();
    } else {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() => _now = _currentTime());
        }
      });
    }
  }

  void _stopDrivers() {
    _ticker?.stop();
    _ticker?.dispose();
    _ticker = null;
    _timer?.cancel();
    _timer = null;
  }

  void _setMode(BitsClockMode next) {
    if (_mode == next) return;
    setState(() {
      _mode = next;
      _now = _currentTime();
    });
    _syncClockDriver();
  }

  @override
  void dispose() {
    _stopDrivers();
    super.dispose();
  }

  String _resolvedTimezoneLabel() {
    if (widget.timezoneLabel != null && widget.timezoneLabel!.isNotEmpty) {
      return widget.timezoneLabel!;
    }
    final offset = widget.utcOffset ?? _now.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final absHours = offset.inHours.abs();
    final absMins = offset.inMinutes.abs() % 60;
    if (absMins == 0) return 'UTC$sign$absHours';
    return 'UTC$sign$absHours:${absMins.toString().padLeft(2, '0')}';
  }

  String _formattedDate(DateTime dt) {
    const weekdays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    return '${weekdays[dt.weekday - 1]} · ${months[dt.month - 1]} ${dt.day.toString().padLeft(2, '0')}';
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  Color _resolveSecondHandColor(BitsThemeData theme) {
    if (widget.secondHandColor != null) return widget.secondHandColor!;
    return switch (theme.preset) {
      BitsColorPreset.industrial => theme.primary,
      BitsColorPreset.swissPaper => theme.accent,
      BitsColorPreset.vercel => theme.destructive,
      BitsColorPreset.appleGlass => theme.warning,
      BitsColorPreset.linear => theme.accent,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final secondColor = _resolveSecondHandColor(theme);
    final tz = _resolvedTimezoneLabel();
    final switchDuration = _disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 220);

    final hour24 = _now.hour;
    final displayHour = widget.use24Hour
        ? hour24
        : (hour24 % 12 == 0 ? 12 : hour24 % 12);
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final digitalHm = '${_two(displayHour)}:${_two(_now.minute)}';
    final digitalSec = _two(_now.second);

    return LayoutBuilder(
      builder: (context, constraints) {
        final resolvedWidth = widget.width ??
            (constraints.maxWidth.isFinite ? null : 248.0);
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
                      widget.city,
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
                    const SizedBox(height: 2),
                    Text(
                      tz,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.4,
                        color: theme.mutedForeground,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.showModeToggle)
                _ClockModeToggle(
                  mode: _mode,
                  theme: theme,
                  onChanged: _setMode,
                ),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: switchDuration,
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: _mode == BitsClockMode.analog
                ? _buildAnalogView(theme, secondColor, digitalHm, digitalSec, period)
                : _buildDigitalView(theme, secondColor, digitalHm, digitalSec, period),
          ),
        ],
      ),
        );
      },
    );
  }

  Widget _buildAnalogView(
    BitsThemeData theme,
    Color secondColor,
    String digitalHm,
    String digitalSec,
    String period,
  ) {
    final secondsFraction = widget.smoothSweep && !_disableAnimations
        ? _now.second + _now.millisecond / 1000.0
        : _now.second.toDouble();

    return Column(
      key: const ValueKey(BitsClockMode.analog),
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: SizedBox(
            width: widget.dialSize,
            height: widget.dialSize,
            child: CustomPaint(
              painter: _StudioClockDialPainter(
                hour: _now.hour % 12 + _now.minute / 60.0,
                minute: _now.minute + secondsFraction / 60.0,
                second: secondsFraction,
                dialColor: theme.surfaceElevated,
                borderColor: theme.border,
                tickMinorColor: theme.mutedForeground.withValues(alpha: 0.35),
                tickMajorColor: theme.foreground.withValues(alpha: 0.85),
                handColor: theme.foreground,
                secondHandColor: secondColor,
                centerCapBg: theme.surface,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                _formattedDate(_now),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.5,
                  color: theme.mutedForeground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              widget.use24Hour
                  ? '$digitalHm:$digitalSec'
                  : '$digitalHm $period',
              maxLines: 1,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: theme.foreground,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDigitalView(
    BitsThemeData theme,
    Color secondColor,
    String digitalHm,
    String digitalSec,
    String period,
  ) {
    final secondProgress = (_now.second + 1) / 60.0;

    return Container(
      key: const ValueKey(BitsClockMode.digital),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      decoration: BoxDecoration(
        color: theme.surfaceElevated,
        borderRadius: theme.borderRadiusMd,
        border: Border.all(color: theme.border, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  digitalHm,
                  style: TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -2.0,
                    height: 1.0,
                    color: theme.foreground,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  digitalSec,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: secondColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (!widget.use24Hour) ...[
                  const SizedBox(width: 6),
                  Text(
                    period,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                      color: theme.mutedForeground,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: SizedBox(
              height: 2,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: theme.border),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: secondProgress.clamp(0.0, 1.0),
                    child: ColoredBox(color: secondColor),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  _formattedDate(_now),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5,
                    color: theme.mutedForeground,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.use24Hour ? '24H' : '12H',
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: theme.mutedForeground,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ClockModeToggle extends StatelessWidget {
  const _ClockModeToggle({
    required this.mode,
    required this.theme,
    required this.onChanged,
  });

  final BitsClockMode mode;
  final BitsThemeData theme;
  final ValueChanged<BitsClockMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: theme.surfaceElevated,
        borderRadius: theme.borderRadiusSm,
        border: Border.all(color: theme.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModeButton(
            icon: Icons.schedule_rounded,
            tooltip: 'Analog',
            active: mode == BitsClockMode.analog,
            theme: theme,
            onTap: () => onChanged(BitsClockMode.analog),
          ),
          _ModeButton(
            icon: Icons.onetwothree_rounded,
            tooltip: 'Digital',
            active: mode == BitsClockMode.digital,
            theme: theme,
            onTap: () => onChanged(BitsClockMode.digital),
          ),
        ],
      ),
    );
  }
}

class _ModeButton extends StatefulWidget {
  const _ModeButton({
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.theme,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool active;
  final BitsThemeData theme;
  final VoidCallback onTap;

  @override
  State<_ModeButton> createState() => _ModeButtonState();
}

class _ModeButtonState extends State<_ModeButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.active
        ? widget.theme.surface
        : widget.theme.surface.withValues(alpha: 0.0);
    final fg = widget.active || _hovered
        ? widget.theme.foreground
        : widget.theme.mutedForeground;

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            width: 26,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(
                math.max(2, widget.theme.radiusSm - 2),
              ),
              border: widget.active
                  ? Border.all(color: widget.theme.border, width: 1)
                  : null,
            ),
            child: Icon(widget.icon, size: 14, color: fg),
          ),
        ),
      ),
    );
  }
}

class _StudioClockDialPainter extends CustomPainter {
  const _StudioClockDialPainter({
    required this.hour,
    required this.minute,
    required this.second,
    required this.dialColor,
    required this.borderColor,
    required this.tickMinorColor,
    required this.tickMajorColor,
    required this.handColor,
    required this.secondHandColor,
    required this.centerCapBg,
  });

  final double hour;
  final double minute;
  final double second;
  final Color dialColor;
  final Color borderColor;
  final Color tickMinorColor;
  final Color tickMajorColor;
  final Color handColor;
  final Color secondHandColor;
  final Color centerCapBg;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 1;

    // Dial base & hairline bezel.
    canvas.drawCircle(center, radius, Paint()..color = dialColor);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // 60 minute / 12 hour Swiss indices.
    final outerTickR = radius - 6;
    for (int i = 0; i < 60; i++) {
      final angle = (i / 60.0) * math.pi * 2 - math.pi / 2;
      final isQuarter = i % 15 == 0;
      final isHour = i % 5 == 0;
      final tickLen = isQuarter ? 9.5 : (isHour ? 7.0 : 3.2);
      final strokeW = isQuarter ? 1.8 : (isHour ? 1.4 : 0.8);

      final p1 = Offset(
        center.dx + math.cos(angle) * (outerTickR - tickLen),
        center.dy + math.sin(angle) * (outerTickR - tickLen),
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * outerTickR,
        center.dy + math.sin(angle) * outerTickR,
      );
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = isHour ? tickMajorColor : tickMinorColor
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round,
      );
    }

    // Hour hand.
    final hourAngle = (hour / 12.0) * math.pi * 2 - math.pi / 2;
    _drawHand(
      canvas,
      center,
      hourAngle,
      length: radius * 0.50,
      tail: radius * 0.12,
      strokeWidth: 2.8,
      color: handColor,
    );

    // Minute hand.
    final minuteAngle = (minute / 60.0) * math.pi * 2 - math.pi / 2;
    _drawHand(
      canvas,
      center,
      minuteAngle,
      length: radius * 0.72,
      tail: radius * 0.14,
      strokeWidth: 2.0,
      color: handColor,
    );

    // Contrasting Braun/Swiss second hand with subtle counterbalance.
    final secondAngle = (second / 60.0) * math.pi * 2 - math.pi / 2;
    _drawHand(
      canvas,
      center,
      secondAngle,
      length: radius * 0.78,
      tail: radius * 0.20,
      strokeWidth: 1.2,
      color: secondHandColor,
    );

    // Precision center pin.
    canvas.drawCircle(center, 3.6, Paint()..color = secondHandColor);
    canvas.drawCircle(center, 1.5, Paint()..color = centerCapBg);
  }

  void _drawHand(
    Canvas canvas,
    Offset center,
    double angle, {
    required double length,
    required double tail,
    required double strokeWidth,
    required Color color,
  }) {
    final start = Offset(
      center.dx - math.cos(angle) * tail,
      center.dy - math.sin(angle) * tail,
    );
    final end = Offset(
      center.dx + math.cos(angle) * length,
      center.dy + math.sin(angle) * length,
    );
    canvas.drawLine(
      start,
      end,
      Paint()
        ..color = color
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_StudioClockDialPainter oldDelegate) {
    return oldDelegate.hour != hour ||
        oldDelegate.minute != minute ||
        oldDelegate.second != second ||
        oldDelegate.dialColor != dialColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.handColor != handColor ||
        oldDelegate.secondHandColor != secondHandColor;
  }
}
