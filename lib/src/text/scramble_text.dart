import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/bits_theme.dart';

/// Hover-proximity text scrambler where characters within [radius] pixels of
/// the cursor scramble dynamically and resolve back smoothly to their original
/// glyphs. Inspired by React Bits Scramble Text.
class ScrambleText extends StatefulWidget {
  const ScrambleText(
    this.text, {
    super.key,
    this.style,
    this.scrambledStyle,
    this.radius = 96.0,
    this.duration = const Duration(milliseconds: 900),
    this.speed = 0.55,
    this.scrambleChars = '.:/*#@%&?!0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ',
    this.textAlign = TextAlign.center,
  });

  final String text;
  final TextStyle? style;
  final TextStyle? scrambledStyle;

  /// Proximity radius (logical pixels) around the pointer that disturbs glyphs.
  final double radius;

  /// How long a disturbed glyph takes to settle back to its original character.
  final Duration duration;

  /// Scramble flicker frequency (`0.1` slow to `1.0` rapid).
  final double speed;

  /// Pool of replacement characters displayed while scrambling.
  final String scrambleChars;
  final TextAlign textAlign;

  @override
  State<ScrambleText> createState() => _ScrambleTextState();
}

class _ScrambleTextState extends State<ScrambleText>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final math.Random _rng = math.Random();
  Duration _lastElapsed = Duration.zero;
  double _rollAccumulator = 0.0;

  late List<String> _originalChars;
  late List<String> _displayChars;
  late List<double> _remainingSec;
  List<Offset> _charCenters = const [];

  @override
  void initState() {
    super.initState();
    _initChars();
    _ticker = createTicker(_onTick);
  }

  void _initChars() {
    _originalChars = widget.text.characters.toList();
    _displayChars = List<String>.from(_originalChars);
    _remainingSec = List<double>.filled(_originalChars.length, 0.0);
  }

  @override
  void didUpdateWidget(ScrambleText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _ticker.stop();
      _initChars();
    }
  }

  String _randomScrambleChar() {
    if (widget.scrambleChars.isEmpty) return '*';
    return widget.scrambleChars[_rng.nextInt(widget.scrambleChars.length)];
  }

  void _disturbNear(Offset localPosition) {
    if (_charCenters.length != _originalChars.length) return;
    final r = widget.radius.clamp(8.0, 600.0);
    final baseSec = (widget.duration.inMilliseconds / 1000.0).clamp(0.1, 10.0);
    bool disturbed = false;

    for (int i = 0; i < _originalChars.length; i++) {
      final ch = _originalChars[i];
      if (ch.trim().isEmpty) continue;
      final dist = (_charCenters[i] - localPosition).distance;
      if (dist <= r) {
        final factor = 1.0 - (dist / r) * 0.45;
        final targetRemaining = baseSec * factor;
        if (targetRemaining > _remainingSec[i]) {
          _remainingSec[i] = targetRemaining;
          _displayChars[i] = _randomScrambleChar();
          disturbed = true;
        }
      }
    }

    if (disturbed) {
      if (!_ticker.isActive) {
        _lastElapsed = Duration.zero;
        _ticker.start();
      }
      setState(() {});
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;

    final rollInterval = (0.095 - widget.speed.clamp(0.05, 1.0) * 0.065)
        .clamp(0.025, 0.14);
    _rollAccumulator += dt;
    final shouldRoll = _rollAccumulator >= rollInterval;
    if (shouldRoll) {
      _rollAccumulator = 0.0;
    }

    bool anyActive = false;
    bool changed = false;

    for (int i = 0; i < _remainingSec.length; i++) {
      if (_remainingSec[i] > 0.0) {
        _remainingSec[i] = (_remainingSec[i] - dt).clamp(0.0, double.infinity);
        if (_remainingSec[i] <= 0.0) {
          _displayChars[i] = _originalChars[i];
          changed = true;
        } else {
          anyActive = true;
          if (shouldRoll) {
            _displayChars[i] = _randomScrambleChar();
            changed = true;
          }
        }
      }
    }

    if (!anyActive) {
      _ticker.stop();
    }
    if (changed) {
      setState(() {});
    }
  }

  void _computeCharCenters(
    TextStyle style,
    double maxWidth,
    TextDirection textDirection,
  ) {
    if (_originalChars.isEmpty) {
      _charCenters = const [];
      return;
    }

    final tp = TextPainter(
      text: TextSpan(text: widget.text, style: style),
      textAlign: widget.textAlign,
      textDirection: textDirection,
    )..layout(maxWidth: maxWidth);

    final centers = <Offset>[];
    int utf16Offset = 0;
    for (final ch in _originalChars) {
      final nextOffset = utf16Offset + ch.length;
      final boxes = tp.getBoxesForSelection(
        TextSelection(baseOffset: utf16Offset, extentOffset: nextOffset),
      );
      if (boxes.isNotEmpty) {
        final rect = boxes.first.toRect();
        centers.add(rect.center);
      } else {
        final caret = tp.getOffsetForCaret(
          TextPosition(offset: utf16Offset),
          Rect.zero,
        );
        centers.add(caret);
      }
      utf16Offset = nextOffset;
    }
    _charCenters = centers;
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final baseStyle = widget.style ??
        TextStyle(
          color: theme.foreground,
          fontSize: 22,
          fontWeight: FontWeight.w500,
          height: 1.5,
          fontFamily: 'monospace',
        );

    if (reduceMotion) {
      return Text(
        widget.text,
        style: baseStyle,
        textAlign: widget.textAlign,
      );
    }

    final activeStyle = widget.scrambledStyle ??
        baseStyle.copyWith(color: theme.primary);
    final textDirection = Directionality.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : double.infinity;
        _computeCharCenters(baseStyle, maxW, textDirection);

        return MouseRegion(
          onHover: (event) => _disturbNear(event.localPosition),
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (event) => _disturbNear(event.localPosition),
            onPointerMove: (event) => _disturbNear(event.localPosition),
            child: RichText(
              textAlign: widget.textAlign,
              text: TextSpan(
                children: [
                  for (int i = 0; i < _displayChars.length; i++)
                    TextSpan(
                      text: _displayChars[i],
                      style: _remainingSec[i] > 0.0 ? activeStyle : baseStyle,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
