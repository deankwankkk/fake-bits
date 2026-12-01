import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../theme/bits_theme.dart';

/// A clean, modern slider with smooth hover/drag feedback and an animated
/// floating tooltip bubble above the thumb.
class BitsSlider extends StatefulWidget {
  const BitsSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0.0,
    this.max = 1.0,
    this.divisions,
    this.onChangeStart,
    this.onChangeEnd,
    this.labelBuilder,
    this.showTooltip = true,
    this.activeColor,
    this.trackHeight = 6.0,
  }) : assert(max > min, 'BitsSlider max must be greater than min.');

  final double value;
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double>? onChangeStart;
  final ValueChanged<double>? onChangeEnd;
  final String Function(double value)? labelBuilder;
  final bool showTooltip;
  final Color? activeColor;
  final double trackHeight;

  @override
  State<BitsSlider> createState() => _BitsSliderState();
}

class _BitsSliderState extends State<BitsSlider> {
  bool _hovered = false;
  bool _dragging = false;
  bool _focused = false;

  bool get _enabled => widget.onChanged != null;

  double get _normalized =>
      ((widget.value - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0);

  double _quantize(double raw) {
    final clamped = raw.clamp(widget.min, widget.max);
    if (widget.divisions == null || widget.divisions! <= 0) return clamped;
    final step = (widget.max - widget.min) / widget.divisions!;
    return (((clamped - widget.min) / step).round() * step + widget.min)
        .clamp(widget.min, widget.max);
  }

  void _updateFromLocalX(double localX, double width) {
    if (!_enabled || width <= 0) return;
    final t = (localX / width).clamp(0.0, 1.0);
    final next = _quantize(widget.min + t * (widget.max - widget.min));
    if (next != widget.value) {
      widget.onChanged?.call(next);
    }
  }

  void _stepBy(int delta) {
    if (!_enabled) return;
    final step = widget.divisions != null && widget.divisions! > 0
        ? (widget.max - widget.min) / widget.divisions!
        : (widget.max - widget.min) * 0.05;
    final next = _quantize(widget.value + step * delta);
    if (next != widget.value) {
      widget.onChanged?.call(next);
    }
  }

  String _formatLabel(double v) {
    if (widget.labelBuilder != null) return widget.labelBuilder!(v);
    if (widget.max - widget.min >= 10) return v.round().toString();
    return v.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 140);
    final accent = widget.activeColor ?? theme.primary;
    final showBubble = widget.showTooltip && (_hovered || _dragging || _focused) && _enabled;

    return FocusableActionDetector(
      enabled: _enabled,
      mouseCursor: _enabled
          ? (_dragging ? SystemMouseCursors.grabbing : SystemMouseCursors.grab)
          : SystemMouseCursors.basic,
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.arrowLeft): _SliderStepIntent(-1),
        SingleActivator(LogicalKeyboardKey.arrowDown): _SliderStepIntent(-1),
        SingleActivator(LogicalKeyboardKey.arrowRight): _SliderStepIntent(1),
        SingleActivator(LogicalKeyboardKey.arrowUp): _SliderStepIntent(1),
      },
      actions: <Type, Action<Intent>>{
        _SliderStepIntent: CallbackAction<_SliderStepIntent>(
          onInvoke: (intent) {
            _stepBy(intent.delta);
            return null;
          },
        ),
      },
      child: Semantics(
        slider: true,
        enabled: _enabled,
        value: _formatLabel(widget.value),
        child: AnimatedOpacity(
          opacity: _enabled ? 1.0 : 0.45,
          duration: duration,
          child: LayoutBuilder(
            builder: (context, constraints) {
              const thumbRadius = 9.0;
              final trackWidth = math.max(1.0, constraints.maxWidth - thumbRadius * 2);
              final thumbCenterX = thumbRadius + _normalized * trackWidth;

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: _enabled
                    ? (d) {
                        widget.onChangeStart?.call(widget.value);
                        _updateFromLocalX(d.localPosition.dx - thumbRadius, trackWidth);
                        widget.onChangeEnd?.call(widget.value);
                      }
                    : null,
                onHorizontalDragStart: _enabled
                    ? (d) {
                        setState(() => _dragging = true);
                        widget.onChangeStart?.call(widget.value);
                        _updateFromLocalX(d.localPosition.dx - thumbRadius, trackWidth);
                      }
                    : null,
                onHorizontalDragUpdate: _enabled
                    ? (d) => _updateFromLocalX(d.localPosition.dx - thumbRadius, trackWidth)
                    : null,
                onHorizontalDragEnd: _enabled
                    ? (_) {
                        setState(() => _dragging = false);
                        widget.onChangeEnd?.call(widget.value);
                      }
                    : null,
                onHorizontalDragCancel: _enabled
                    ? () {
                        setState(() => _dragging = false);
                        widget.onChangeEnd?.call(widget.value);
                      }
                    : null,
                child: SizedBox(
                  height: 36,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.centerLeft,
                    children: [
                      // Inactive & active track
                      Positioned(
                        left: thumbRadius,
                        right: thumbRadius,
                        child: Container(
                          height: widget.trackHeight,
                          decoration: BoxDecoration(
                            color: theme.isDark
                                ? theme.surfaceElevated
                                : theme.border,
                            borderRadius:
                                BorderRadius.circular(widget.trackHeight / 2),
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: _normalized,
                              child: Container(
                                height: widget.trackHeight,
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(
                                    widget.trackHeight / 2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Optional tick marks when divisions are modest
                      if (widget.divisions != null &&
                          widget.divisions! > 1 &&
                          widget.divisions! <= 20)
                        for (var i = 1; i < widget.divisions!; i++)
                          Positioned(
                            left: thumbRadius +
                                (i / widget.divisions!) * trackWidth -
                                1.5,
                            child: IgnorePointer(
                              child: Container(
                                width: 3,
                                height: 3,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: (i / widget.divisions!) <= _normalized
                                      ? theme.primaryForeground
                                          .withValues(alpha: 0.6)
                                      : theme.mutedForeground
                                          .withValues(alpha: 0.4),
                                ),
                              ),
                            ),
                          ),
                      // Thumb
                      Positioned(
                        left: thumbCenterX - thumbRadius,
                        child: AnimatedScale(
                          scale: _dragging
                              ? 1.15
                              : (_hovered || _focused)
                                  ? 1.07
                                  : 1.0,
                          duration: duration,
                          curve: Curves.easeOutCubic,
                          child: AnimatedContainer(
                            duration: duration,
                            width: thumbRadius * 2,
                            height: thumbRadius * 2,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(color: accent, width: 2.5),
                              boxShadow: [
                                if (_dragging || _hovered || _focused)
                                  BoxShadow(
                                    color: accent.withValues(
                                      alpha: _dragging ? 0.34 : 0.22,
                                    ),
                                    blurRadius: 0,
                                    spreadRadius: _dragging ? 5 : 3.5,
                                  ),
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.22),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Hover/drag tooltip bubble
                      Positioned(
                        left: (thumbCenterX - 28).clamp(
                          0.0,
                          math.max(0.0, constraints.maxWidth - 56),
                        ),
                        bottom: 32,
                        child: IgnorePointer(
                          child: AnimatedOpacity(
                            opacity: showBubble ? 1.0 : 0.0,
                            duration: duration,
                            child: AnimatedSlide(
                              offset: showBubble
                                  ? Offset.zero
                                  : const Offset(0, 0.22),
                              duration: duration,
                              curve: Curves.easeOutCubic,
                              child: Container(
                                constraints: const BoxConstraints(minWidth: 44),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: theme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: theme.borderStrong,
                                    width: 1,
                                  ),
                                  boxShadow: theme.floatingShadow,
                                ),
                                child: Text(
                                  _formatLabel(widget.value),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: theme.foreground,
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
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SliderStepIntent extends Intent {
  const _SliderStepIntent(this.delta);
  final int delta;
}

/// React Bits-inspired Elastic Slider.
///
/// Smoothly expands on hover/drag and stretches elastically with damped
/// rubber-band deformation when dragged past the minimum or maximum ends,
/// snapping back via spring physics upon release.
class ElasticSlider extends StatefulWidget {
  const ElasticSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0.0,
    this.max = 100.0,
    this.onChangeEnd,
    this.leadingIcon = Icons.volume_down_rounded,
    this.trailingIcon = Icons.volume_up_rounded,
    this.leading,
    this.trailing,
    this.activeColor,
    this.showValue = true,
    this.valueFormatter,
    this.maxOverdrag = 36.0,
  }) : assert(max > min, 'ElasticSlider max must be greater than min.');

  final double value;
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;
  final ValueChanged<double>? onChangeEnd;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final Widget? leading;
  final Widget? trailing;
  final Color? activeColor;
  final bool showValue;
  final String Function(double value)? valueFormatter;
  final double maxOverdrag;

  @override
  State<ElasticSlider> createState() => _ElasticSliderState();
}

class _ElasticSliderState extends State<ElasticSlider>
    with TickerProviderStateMixin {
  late final AnimationController _overflowController;
  late final AnimationController _activeController;
  bool _hovered = false;
  bool _dragging = false;

  static const _spring = SpringDescription(
    mass: 1.0,
    stiffness: 340.0,
    damping: 18.0,
  );

  bool get _enabled => widget.onChanged != null;

  double get _normalized =>
      ((widget.value - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0);

  @override
  void initState() {
    super.initState();
    _overflowController = AnimationController.unbounded(
      vsync: this,
      value: 0.0,
    );
    _activeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
  }

  @override
  void dispose() {
    _overflowController.dispose();
    _activeController.dispose();
    super.dispose();
  }

  void _syncActiveState() {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final active = (_hovered || _dragging) && _enabled;
    if (disableAnimations) {
      _activeController.value = active ? 1.0 : 0.0;
    } else if (active) {
      _activeController.forward();
    } else {
      _activeController.reverse();
    }
  }

  double _dampedOverflow(double rawExcess) {
    final maxD = widget.maxOverdrag;
    if (rawExcess == 0) return 0;
    final absE = rawExcess.abs();
    return rawExcess.sign * maxD * (1.0 - math.exp(-absE / (maxD * 1.45)));
  }

  void _handlePosition(double localX, double trackWidth) {
    if (!_enabled || trackWidth <= 0) return;

    double overflow = 0.0;
    if (localX < 0) {
      overflow = _dampedOverflow(localX);
    } else if (localX > trackWidth) {
      overflow = _dampedOverflow(localX - trackWidth);
    }

    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _overflowController.value = disableAnimations ? 0.0 : overflow;

    final t = (localX / trackWidth).clamp(0.0, 1.0);
    final next = widget.min + t * (widget.max - widget.min);
    if ((next - widget.value).abs() > 1e-6) {
      widget.onChanged?.call(next);
    }
  }

  void _releaseSpring() {
    setState(() => _dragging = false);
    _syncActiveState();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations || _overflowController.value.abs() < 0.05) {
      _overflowController.value = 0.0;
    } else {
      final sim = SpringSimulation(
        _spring,
        _overflowController.value,
        0.0,
        0.0,
      );
      _overflowController.animateWith(sim);
    }
    widget.onChangeEnd?.call(widget.value);
  }

  String _formatValue(double v) {
    if (widget.valueFormatter != null) return widget.valueFormatter!(v);
    return v.round().toString();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final accent = widget.activeColor ?? theme.primary;

    final leadingChild = widget.leading ??
        (widget.leadingIcon != null
            ? Icon(widget.leadingIcon, size: 20, color: theme.mutedForeground)
            : null);
    final trailingChild = widget.trailing ??
        (widget.trailingIcon != null
            ? Icon(widget.trailingIcon, size: 20, color: theme.mutedForeground)
            : null);

    return MouseRegion(
      cursor: _enabled
          ? (_dragging ? SystemMouseCursors.grabbing : SystemMouseCursors.grab)
          : SystemMouseCursors.basic,
      onEnter: (_) {
        setState(() => _hovered = true);
        _syncActiveState();
      },
      onExit: (_) {
        setState(() => _hovered = false);
        _syncActiveState();
      },
      child: AnimatedOpacity(
        opacity: _enabled ? 1.0 : 0.45,
        duration: const Duration(milliseconds: 150),
        child: AnimatedBuilder(
          animation: Listenable.merge([_overflowController, _activeController]),
          builder: (context, _) {
            final overflow = _overflowController.value;
            final activeT = Curves.easeOutCubic.transform(_activeController.value);
            final overflowRatio =
                (overflow.abs() / widget.maxOverdrag).clamp(0.0, 1.0);
            final isLeftStretch = overflow < 0;
            final isRightStretch = overflow > 0;

            final leftNudge = isLeftStretch ? overflow * 0.45 : 0.0;
            final rightNudge = isRightStretch ? overflow * 0.45 : 0.0;
            final leftScale = 1.0 + (isLeftStretch ? overflowRatio * 0.22 : 0.0);
            final rightScale = 1.0 + (isRightStretch ? overflowRatio * 0.22 : 0.0);

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    if (leadingChild != null) ...[
                      Transform.translate(
                        offset: Offset(leftNudge, 0),
                        child: Transform.scale(
                          scale: leftScale,
                          child: IconTheme(
                            data: IconThemeData(
                              color: isLeftStretch
                                  ? accent
                                  : Color.lerp(
                                      theme.mutedForeground,
                                      theme.foreground,
                                      activeT * 0.6,
                                    ),
                            ),
                            child: leadingChild,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                    ],
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final width = math.max(1.0, constraints.maxWidth);
                          final baseHeight = lerpDouble(7.0, 13.0, activeT)!;
                          final scaleX = 1.0 + (overflow.abs() / width);
                          final scaleY = 1.0 - overflowRatio * 0.26;
                          final anchor = isLeftStretch
                              ? Alignment.centerRight
                              : Alignment.centerLeft;

                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTapDown: _enabled
                                ? (d) {
                                    _handlePosition(d.localPosition.dx, width);
                                    widget.onChangeEnd?.call(widget.value);
                                  }
                                : null,
                            onHorizontalDragStart: _enabled
                                ? (d) {
                                    setState(() => _dragging = true);
                                    _syncActiveState();
                                    _handlePosition(d.localPosition.dx, width);
                                  }
                                : null,
                            onHorizontalDragUpdate: _enabled
                                ? (d) => _handlePosition(d.localPosition.dx, width)
                                : null,
                            onHorizontalDragEnd:
                                _enabled ? (_) => _releaseSpring() : null,
                            onHorizontalDragCancel:
                                _enabled ? _releaseSpring : null,
                            child: SizedBox(
                              height: 36,
                              child: Center(
                                child: Transform(
                                  alignment: anchor,
                                  transform: Matrix4.diagonal3Values(
                                    scaleX,
                                    scaleY,
                                    1.0,
                                  ),
                                  child: Container(
                                    width: width,
                                    height: baseHeight,
                                    clipBehavior: Clip.antiAlias,
                                    decoration: BoxDecoration(
                                      color: theme.isDark
                                          ? theme.surfaceElevated
                                          : theme.border,
                                      borderRadius: BorderRadius.circular(
                                        baseHeight / 2,
                                      ),
                                      border: Border.all(
                                        color: theme.border.withValues(
                                          alpha: 0.6,
                                        ),
                                        width: 0.75,
                                      ),
                                    ),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: FractionallySizedBox(
                                        widthFactor: _normalized,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                accent,
                                                Color.lerp(
                                                  accent,
                                                  theme.accent,
                                                  0.35,
                                                )!,
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              baseHeight / 2,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    if (trailingChild != null) ...[
                      const SizedBox(width: 14),
                      Transform.translate(
                        offset: Offset(rightNudge, 0),
                        child: Transform.scale(
                          scale: rightScale,
                          child: IconTheme(
                            data: IconThemeData(
                              color: isRightStretch
                                  ? accent
                                  : Color.lerp(
                                      theme.mutedForeground,
                                      theme.foreground,
                                      activeT * 0.6,
                                    ),
                            ),
                            child: trailingChild,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (widget.showValue) ...[
                  const SizedBox(height: 4),
                  Text(
                    _formatValue(widget.value),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: Color.lerp(
                        theme.mutedForeground,
                        theme.foreground,
                        activeT,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
