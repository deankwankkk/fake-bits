import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/bits_theme.dart';

/// Smooth spring or curve-eased animated number counter with formatting
/// support (`decimals`, `separator`, `prefix`, `suffix`), inspired by React Bits Count Up.
class CountUp extends StatefulWidget {
  const CountUp({
    super.key,
    required this.to,
    this.from = 0.0,
    this.duration = const Duration(milliseconds: 1800),
    this.delay = Duration.zero,
    this.decimals = 0,
    this.separator = ',',
    this.prefix = '',
    this.suffix = '',
    this.style,
    this.curve = Curves.easeOutExpo,
    this.useSpring = false,
    this.springDescription = const SpringDescription(
      mass: 1.0,
      stiffness: 65.0,
      damping: 16.0,
    ),
    this.textAlign,
    this.onCompleted,
  });

  final double from;
  final double to;
  final Duration duration;
  final Duration delay;
  final int decimals;
  final String separator;
  final String prefix;
  final String suffix;
  final TextStyle? style;
  final Curve curve;

  /// When `true`, drives the counter with a damped [SpringSimulation] instead
  /// of [duration] + [curve].
  final bool useSpring;
  final SpringDescription springDescription;
  final TextAlign? textAlign;
  final VoidCallback? onCompleted;

  @override
  State<CountUp> createState() => _CountUpState();
}

class _CountUpState extends State<CountUp> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Timer? _delayTimer;
  double _currentValue = 0.0;
  bool _completedNotified = false;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.from;
    _controller = AnimationController.unbounded(vsync: this)
      ..addListener(_onTick)
      ..addStatusListener(_onStatus);
    _scheduleStart();
  }

  @override
  void didUpdateWidget(CountUp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.from != widget.from ||
        oldWidget.to != widget.to ||
        oldWidget.duration != widget.duration ||
        oldWidget.useSpring != widget.useSpring ||
        oldWidget.curve != widget.curve) {
      _scheduleStart();
    }
  }

  void _scheduleStart() {
    _delayTimer?.cancel();
    _delayTimer = null;
    _controller.stop();
    _completedNotified = false;
    _currentValue = widget.from;

    if (widget.delay > Duration.zero) {
      _delayTimer = Timer(widget.delay, _runAnimation);
    } else {
      _runAnimation();
    }
  }

  void _runAnimation() {
    if (!mounted) return;
    if (widget.useSpring) {
      final simulation = SpringSimulation(
        widget.springDescription,
        0.0,
        1.0,
        0.0,
      );
      _controller.animateWith(simulation);
    } else {
      _controller.value = 0.0;
      _controller.animateTo(
        1.0,
        duration: widget.duration,
        curve: widget.curve,
      );
    }
  }

  void _onTick() {
    final t = _controller.value;
    final next = widget.from + (widget.to - widget.from) * t;
    if (next != _currentValue) {
      setState(() => _currentValue = next);
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_completedNotified) {
      _completedNotified = true;
      if (_currentValue != widget.to) {
        setState(() => _currentValue = widget.to);
      }
      widget.onCompleted?.call();
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  String _formatNumber(double value) {
    final isNegative = value < 0;
    final absValue = value.abs();
    final safeDecimals = widget.decimals.clamp(0, 10);
    final fixed = absValue.toStringAsFixed(safeDecimals);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final fracPart = parts.length > 1 ? parts[1] : null;

    final buffer = StringBuffer();
    if (widget.separator.isNotEmpty && intPart.length > 3) {
      final rem = intPart.length % 3;
      for (int i = 0; i < intPart.length; i++) {
        if (i > 0 && (i - rem) % 3 == 0) {
          buffer.write(widget.separator);
        }
        buffer.write(intPart[i]);
      }
    } else {
      buffer.write(intPart);
    }

    final sign = isNegative ? '-' : '';
    final formatted = fracPart != null ? '$buffer.$fracPart' : '$buffer';
    return '${widget.prefix}$sign$formatted${widget.suffix}';
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final baseStyle = widget.style ??
        TextStyle(
          color: theme.foreground,
          fontSize: 48,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.0,
        );

    final tabularStyle = baseStyle.copyWith(
      fontFeatures: [
        ...?baseStyle.fontFeatures,
        const FontFeature.tabularFigures(),
      ],
    );

    final displayValue = reduceMotion ? widget.to : _currentValue;

    return Text(
      _formatNumber(displayValue),
      style: tabularStyle,
      textAlign: widget.textAlign,
    );
  }
}
