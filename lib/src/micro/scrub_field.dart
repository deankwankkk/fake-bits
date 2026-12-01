import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// A Figma / Blender-style horizontal numeric scrub pill. Drag horizontally
/// anywhere on the control to scrub smoothly, tap left/right edges to nudge by
/// [step], or double-click to reset to its initial value.
class ScrubField extends StatefulWidget {
  const ScrubField({
    super.key,
    this.label = 'Opacity',
    required this.value,
    this.min = 0.0,
    this.max = 100.0,
    this.step = 1.0,
    this.unit = '',
    this.decimals = 0,
    this.sensitivity = 1.0,
    this.onChanged,
    this.defaultValue,
    this.width = 220,
    this.height = 40,
    this.accentColor,
  });

  /// Compact field label shown on the left.
  final String label;

  /// Current numeric value.
  final double value;

  /// Minimum allowed value.
  final double min;

  /// Maximum allowed value.
  final double max;

  /// Quantization increment for scrubbing and tap nudges.
  final double step;

  /// Optional unit suffix (e.g., `'%'`, `'px'`, `'ms'`).
  final String unit;

  /// Number of decimal digits displayed.
  final int decimals;

  /// Horizontal drag sensitivity multiplier (`0.2..3.0`).
  final double sensitivity;

  /// Fired whenever the scrubbed value changes.
  final ValueChanged<double>? onChanged;

  /// Optional reset target for double-tap. Defaults to the initial [value].
  final double? defaultValue;

  /// Width of the pill control.
  final double width;

  /// Height of the pill control.
  final double height;

  /// Optional fill bar & active highlight accent color.
  final Color? accentColor;

  @override
  State<ScrubField> createState() => _ScrubFieldState();
}

class _ScrubFieldState extends State<ScrubField>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  late double _initialDefault;
  late double _displayFill;
  double _fillVel = 0.0;
  double _rawScrubValue = 0.0;

  bool _isHovered = false;
  bool _isScrubbing = false;
  double _resetFlash = 0.0;

  @override
  void initState() {
    super.initState();
    _initialDefault = widget.defaultValue ?? widget.value;
    _rawScrubValue = widget.value;
    _displayFill = _normalized(widget.value);
    _ticker = createTicker(_onTick);
  }

  @override
  void didUpdateWidget(ScrubField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.defaultValue != widget.defaultValue &&
        widget.defaultValue != null) {
      _initialDefault = widget.defaultValue!;
    }
    if (!_isScrubbing && oldWidget.value != widget.value) {
      _rawScrubValue = widget.value;
      if (_reduceMotion) {
        _displayFill = _normalized(widget.value);
      } else {
        _ensureTicking();
      }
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

  double get _range => math.max(1e-6, widget.max - widget.min);

  double _normalized(double v) => ((v - widget.min) / _range).clamp(0.0, 1.0);

  double _quantize(double raw) {
    final clamped = raw.clamp(widget.min, widget.max);
    final step = widget.step > 0 ? widget.step : 0.01;
    final steps = ((clamped - widget.min) / step).round();
    final snapped = (widget.min + steps * step).clamp(widget.min, widget.max);
    // Clean floating-point noise
    final factor = math.pow(10, math.max(widget.decimals, 4));
    return (snapped * factor).round() / factor;
  }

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

    final target = _normalized(widget.value);
    const stiffness = 420.0;
    const damping = 32.0;
    final force = (target - _displayFill) * stiffness;
    _fillVel = (_fillVel + force * dt) * (1.0 - (damping * dt).clamp(0.0, 0.9));
    _displayFill = (_displayFill + _fillVel * dt).clamp(0.0, 1.0);

    if (_resetFlash > 0.0) {
      _resetFlash = math.max(0.0, _resetFlash - dt * 3.2);
    }

    final settled = (_displayFill - target).abs() < 0.0005 &&
        _fillVel.abs() < 0.002 &&
        _resetFlash <= 0.001;
    if (settled) {
      _displayFill = target;
      _fillVel = 0.0;
      _resetFlash = 0.0;
      _ticker.stop();
    }

    setState(() {});
  }

  void _emit(double next) {
    final quantized = _quantize(next);
    if ((quantized - widget.value).abs() > 1e-9) {
      widget.onChanged?.call(quantized);
      if (_reduceMotion) {
        setState(() => _displayFill = _normalized(quantized));
      } else {
        _ensureTicking();
      }
    }
  }

  void _onDragStart(DragStartDetails details) {
    if (!_enabled) return;
    _rawScrubValue = widget.value;
    setState(() => _isScrubbing = true);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!_enabled || !_isScrubbing) return;
    final deltaFraction =
        (details.delta.dx / widget.width) * widget.sensitivity.clamp(0.1, 5.0);
    _rawScrubValue = (_rawScrubValue + deltaFraction * _range)
        .clamp(widget.min, widget.max);
    _emit(_rawScrubValue);
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_isScrubbing) return;
    setState(() => _isScrubbing = false);
  }

  void _onTapUp(TapUpDetails details) {
    if (!_enabled) return;
    final dx = details.localPosition.dx;
    if (dx < widget.width * 0.45) {
      _emit(widget.value - widget.step);
    } else if (dx > widget.width * 0.55) {
      _emit(widget.value + widget.step);
    }
  }

  void _onDoubleTap() {
    if (!_enabled) return;
    _rawScrubValue = _initialDefault;
    _resetFlash = 1.0;
    _ensureTicking();
    _emit(_initialDefault);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final accent = widget.accentColor ?? theme.primary;
    final radius = theme.borderRadiusMd;
    final formattedValue =
        '${widget.value.toStringAsFixed(widget.decimals.clamp(0, 4))}${widget.unit}';

    final borderColor = _isScrubbing || _resetFlash > 0.1
        ? accent.withValues(alpha: 0.85)
        : _isHovered
            ? theme.borderStrong
            : theme.border;

    return MouseRegion(
      cursor: _enabled
          ? SystemMouseCursors.resizeColumn
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: _onDragStart,
        onHorizontalDragUpdate: _onDragUpdate,
        onHorizontalDragEnd: _onDragEnd,
        onHorizontalDragCancel: () => setState(() => _isScrubbing = false),
        onTapUp: _onTapUp,
        onDoubleTap: _onDoubleTap,
        child: Opacity(
          opacity: _enabled ? 1.0 : 0.45,
          child: Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: theme.surfaceElevated,
              borderRadius: radius,
              border: Border.all(color: borderColor, width: 1.0),
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Proportional fill bar
                  Positioned.fill(
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: _displayFill,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: accent.withValues(
                            alpha: _isScrubbing
                                ? (theme.isDark ? 0.28 : 0.18)
                                : (theme.isDark ? 0.18 : 0.11),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Crisp leading edge accent hairline
                  if (_displayFill > 0.008 && _displayFill < 0.995)
                    Positioned(
                      left: (widget.width * _displayFill - 1.5)
                          .clamp(0.0, widget.width - 2.0),
                      top: 0,
                      bottom: 0,
                      width: 2.0,
                      child: ColoredBox(
                        color: accent.withValues(
                          alpha: _isScrubbing ? 0.95 : 0.55,
                        ),
                      ),
                    ),

                  // Double-click reset flash
                  if (_resetFlash > 0.01)
                    Positioned.fill(
                      child: ColoredBox(
                        color: accent.withValues(alpha: _resetFlash * 0.22),
                      ),
                    ),

                  // Label + tabular value readout
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.unfold_more_rounded,
                                size: 14,
                                color: _isScrubbing
                                    ? accent
                                    : theme.mutedForeground,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  widget.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: theme.mutedForeground,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: -0.1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          formattedValue,
                          style: TextStyle(
                            color: theme.foreground,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.15,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
