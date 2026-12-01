import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Distance falloff function for [VariableProximity].
enum ProximityFalloff { linear, exponential, gaussian }

/// Smooth mouse-proximity font weight & scale interpolation across characters
/// with configurable `linear`, `exponential`, or `gaussian` falloff.
/// Inspired by React Bits Variable Proximity.
class VariableProximity extends StatefulWidget {
  const VariableProximity(
    this.label, {
    super.key,
    this.style,
    this.fromWeight = 300.0,
    this.toWeight = 900.0,
    this.fromScale = 1.0,
    this.toScale = 1.22,
    this.radius = 120.0,
    this.falloff = ProximityFalloff.gaussian,
    this.highlightColor,
    this.alignment = WrapAlignment.center,
  });

  final String label;
  final TextStyle? style;

  /// Resting font weight (`100` to `900`).
  final double fromWeight;

  /// Peak font weight at cursor center (`100` to `900`).
  final double toWeight;

  /// Resting character scale.
  final double fromScale;

  /// Peak character scale at cursor center.
  final double toScale;

  /// Cursor proximity radius in logical pixels.
  final double radius;
  final ProximityFalloff falloff;

  /// Optional tint color blended in as cursor approaches each glyph.
  final Color? highlightColor;
  final WrapAlignment alignment;

  @override
  State<VariableProximity> createState() => _VariableProximityState();
}

class _VariableProximityState extends State<VariableProximity>
    with SingleTickerProviderStateMixin {
  final GlobalKey _rootKey = GlobalKey();
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  late List<String> _chars;
  late List<GlobalKey> _charKeys;
  late List<double> _currentProximity;
  late List<double> _targetProximity;
  Offset? _pointerLocal;

  @override
  void initState() {
    super.initState();
    _initStateForLabel();
    _ticker = createTicker(_onTick);
  }

  void _initStateForLabel() {
    _chars = widget.label.characters.toList();
    _charKeys = List.generate(_chars.length, (_) => GlobalKey());
    _currentProximity = List<double>.filled(_chars.length, 0.0);
    _targetProximity = List<double>.filled(_chars.length, 0.0);
  }

  @override
  void didUpdateWidget(VariableProximity oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.label != widget.label) {
      _ticker.stop();
      _initStateForLabel();
    }
  }

  double _computeFalloff(double dist, double radius) {
    if (dist >= radius) return 0.0;
    final norm = (1.0 - dist / radius).clamp(0.0, 1.0);
    switch (widget.falloff) {
      case ProximityFalloff.linear:
        return norm;
      case ProximityFalloff.exponential:
        return norm * norm;
      case ProximityFalloff.gaussian:
        final sigma = radius * 0.42;
        final g = math.exp(-math.pow(dist / sigma, 2.0));
        // Smooth fade to zero at radius edge.
        return (g * norm.clamp(0.0, 1.0)).clamp(0.0, 1.0);
    }
  }

  void _updateTargets(Offset? localPos) {
    _pointerLocal = localPos;
    final rootBox = _rootKey.currentContext?.findRenderObject() as RenderBox?;
    final r = widget.radius.clamp(16.0, 800.0);

    if (localPos == null || rootBox == null || !rootBox.hasSize) {
      for (int i = 0; i < _targetProximity.length; i++) {
        _targetProximity[i] = 0.0;
      }
    } else {
      for (int i = 0; i < _charKeys.length; i++) {
        final box = _charKeys[i].currentContext?.findRenderObject() as RenderBox?;
        if (box == null || !box.hasSize) {
          _targetProximity[i] = 0.0;
          continue;
        }
        final topLeft = box.localToGlobal(Offset.zero, ancestor: rootBox);
        final center = topLeft + Offset(box.size.width * 0.5, box.size.height * 0.5);
        final dist = (center - localPos).distance;
        _targetProximity[i] = _computeFalloff(dist, r);
      }
    }

    if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;

    final rate = (dt * 14.0).clamp(0.0, 1.0);
    bool moving = false;

    for (int i = 0; i < _currentProximity.length; i++) {
      final diff = _targetProximity[i] - _currentProximity[i];
      if (diff.abs() > 0.002) {
        _currentProximity[i] += diff * rate;
        moving = true;
      } else {
        _currentProximity[i] = _targetProximity[i];
      }
    }

    if (!moving && _pointerLocal == null) {
      _ticker.stop();
    }

    setState(() {});
  }

  FontWeight _nearestWeight(double value) {
    final idx = ((value - 100.0) / 100.0).round().clamp(0, 8);
    return FontWeight.values[idx];
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_chars.isEmpty) return const SizedBox.shrink();

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final baseStyle = widget.style ??
        TextStyle(
          color: theme.foreground,
          fontSize: 34,
          fontWeight: _nearestWeight(widget.fromWeight),
          height: 1.3,
        );

    if (reduceMotion) {
      return Text(
        widget.label,
        style: baseStyle,
        textAlign: TextAlign.center,
      );
    }

    // Group character indices into word chunks so Wrap breaks cleanly on spaces.
    final wordGroups = <List<int>>[];
    var currentWord = <int>[];
    for (int i = 0; i < _chars.length; i++) {
      currentWord.add(i);
      if (_chars[i] == ' ') {
        wordGroups.add(currentWord);
        currentWord = [];
      }
    }
    if (currentWord.isNotEmpty) {
      wordGroups.add(currentWord);
    }

    final baseColor = baseStyle.color ?? theme.foreground;

    return MouseRegion(
      onHover: (e) => _updateTargets(e.localPosition),
      onExit: (_) => _updateTargets(null),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => _updateTargets(e.localPosition),
        onPointerMove: (e) => _updateTargets(e.localPosition),
        onPointerUp: (_) => _updateTargets(null),
        onPointerCancel: (_) => _updateTargets(null),
        child: KeyedSubtree(
          key: _rootKey,
          child: Wrap(
            alignment: widget.alignment,
            runSpacing: 4.0,
            children: [
              for (final group in wordGroups)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final idx in group)
                      _buildChar(idx, baseStyle, baseColor),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChar(int index, TextStyle baseStyle, Color baseColor) {
    final p = _currentProximity[index].clamp(0.0, 1.0);
    final wght =
        (widget.fromWeight + (widget.toWeight - widget.fromWeight) * p)
            .clamp(100.0, 900.0);
    final scale = widget.fromScale + (widget.toScale - widget.fromScale) * p;
    final color = widget.highlightColor != null
        ? Color.lerp(baseColor, widget.highlightColor!, p)
        : baseColor;

    return KeyedSubtree(
      key: _charKeys[index],
      child: Transform.scale(
        scale: scale,
        child: Text(
          _chars[index],
          style: baseStyle.copyWith(
            color: color,
            fontWeight: _nearestWeight(wght),
            fontVariations: [FontVariation('wght', wght)],
          ),
        ),
      ),
    );
  }
}
