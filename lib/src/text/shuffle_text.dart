import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Trigger mode for [ShuffleText].
enum ShuffleTrigger { onMount, onHover, both }

/// Vertical rolling direction for the character slot reels in [ShuffleText].
enum ShuffleDirection { up, down }

/// Per-character vertical slot-machine shuffle reveal triggered on mount,
/// hover, or both. Inspired by React Bits Shuffle.
class ShuffleText extends StatefulWidget {
  const ShuffleText(
    this.text, {
    super.key,
    this.style,
    this.duration = const Duration(milliseconds: 680),
    this.staggerDelay = const Duration(milliseconds: 42),
    this.shuffleTimes = 3,
    this.direction = ShuffleDirection.up,
    this.trigger = ShuffleTrigger.both,
    this.charset = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789',
    this.curve = Curves.easeOutCubic,
    this.alignment = WrapAlignment.center,
  });

  final String text;
  final TextStyle? style;

  /// Duration of each character's vertical slot roll.
  final Duration duration;

  /// Delay between consecutive character reels starting.
  final Duration staggerDelay;

  /// Number of random intermediate glyphs scrolled before landing on the final glyph.
  final int shuffleTimes;
  final ShuffleDirection direction;
  final ShuffleTrigger trigger;
  final String charset;
  final Curve curve;
  final WrapAlignment alignment;

  @override
  State<ShuffleText> createState() => _ShuffleTextState();
}

class _ShuffleTextState extends State<ShuffleText>
    with SingleTickerProviderStateMixin {
  final math.Random _rng = math.Random();
  late AnimationController _controller;
  late List<String> _chars;
  late List<List<String>> _reels;

  @override
  void initState() {
    super.initState();
    _chars = widget.text.characters.toList();
    _reels = _generateReels();
    _controller = AnimationController(
      vsync: this,
      duration: _totalDuration(),
      value: widget.trigger == ShuffleTrigger.onHover ? 1.0 : 0.0,
    );
    if (widget.trigger == ShuffleTrigger.onMount ||
        widget.trigger == ShuffleTrigger.both) {
      _controller.forward();
    }
  }

  Duration _totalDuration() {
    if (_chars.length <= 1) return widget.duration;
    return widget.duration + widget.staggerDelay * (_chars.length - 1);
  }

  String _randomChar(String target) {
    final pool = widget.charset;
    if (pool.isEmpty) return target;
    final useLower = target == target.toLowerCase() && target != target.toUpperCase();
    final picked = pool[_rng.nextInt(pool.length)];
    return useLower ? picked.toLowerCase() : picked;
  }

  List<List<String>> _generateReels() {
    final steps = widget.shuffleTimes.clamp(1, 10);
    return [
      for (final ch in _chars)
        if (ch.trim().isEmpty)
          [ch]
        else
          [
            for (int k = 0; k < steps; k++) _randomChar(ch),
            ch,
          ],
    ];
  }

  void _playShuffle() {
    if (_chars.isEmpty) return;
    _reels = _generateReels();
    _controller.duration = _totalDuration();
    _controller
      ..reset()
      ..forward();
    setState(() {});
  }

  @override
  void didUpdateWidget(ShuffleText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.shuffleTimes != widget.shuffleTimes ||
        oldWidget.duration != widget.duration ||
        oldWidget.staggerDelay != widget.staggerDelay) {
      _chars = widget.text.characters.toList();
      _reels = _generateReels();
      _controller.duration = _totalDuration();
      if (widget.trigger == ShuffleTrigger.onMount ||
          widget.trigger == ShuffleTrigger.both) {
        _controller
          ..reset()
          ..forward();
      } else {
        _controller.value = 1.0;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_chars.isEmpty) return const SizedBox.shrink();

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final effectiveStyle = widget.style ??
        TextStyle(
          color: theme.foreground,
          fontSize: 38,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
          height: 1.15,
        );

    if (reduceMotion) {
      return Text(
        widget.text,
        style: effectiveStyle,
        textAlign: TextAlign.center,
      );
    }

    final textDirection = Directionality.of(context);
    final sampleTp = TextPainter(
      text: TextSpan(text: 'M', style: effectiveStyle),
      textDirection: textDirection,
    )..layout();
    final cellHeight = sampleTp.height;

    final totalUs = _totalDuration().inMicroseconds.toDouble().clamp(1.0, double.infinity);
    final itemUs = widget.duration.inMicroseconds.toDouble();
    final stepUs = widget.staggerDelay.inMicroseconds.toDouble();

    // Group indices by words so Wrap breaks on spaces cleanly.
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

    final hoverEnabled = widget.trigger == ShuffleTrigger.onHover ||
        widget.trigger == ShuffleTrigger.both;

    return MouseRegion(
      cursor: hoverEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) {
        if (hoverEnabled) _playShuffle();
      },
      child: GestureDetector(
        onTap: hoverEnabled ? _playShuffle : null,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Wrap(
              alignment: widget.alignment,
              runSpacing: 4.0,
              children: [
                for (final group in wordGroups)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final idx in group)
                        _buildSlot(
                          index: idx,
                          style: effectiveStyle,
                          cellHeight: cellHeight,
                          totalUs: totalUs,
                          itemUs: itemUs,
                          stepUs: stepUs,
                        ),
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSlot({
    required int index,
    required TextStyle style,
    required double cellHeight,
    required double totalUs,
    required double itemUs,
    required double stepUs,
  }) {
    final reel = _reels[index];
    if (reel.length <= 1) {
      return Text(_chars[index], style: style);
    }

    final start = (index * stepUs) / totalUs;
    final end = ((index * stepUs) + itemUs) / totalUs;
    final raw = end > start
        ? ((_controller.value - start) / (end - start)).clamp(0.0, 1.0)
        : 1.0;
    final curved = widget.curve.transform(raw);

    final steps = reel.length - 1;
    final orderedReel = widget.direction == ShuffleDirection.up
        ? reel
        : reel.reversed.toList();
    final offsetY = widget.direction == ShuffleDirection.up
        ? -curved * steps * cellHeight
        : -(1.0 - curved) * steps * cellHeight;

    // Measure widest glyph in this reel or target glyph width for clean slot alignment.
    final tp = TextPainter(
      text: TextSpan(text: _chars[index], style: style),
      textDirection: Directionality.of(context),
    )..layout();

    return ClipRect(
      child: SizedBox(
        width: tp.width,
        height: cellHeight,
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: cellHeight * orderedReel.length,
          maxHeight: cellHeight * orderedReel.length,
          minWidth: tp.width,
          maxWidth: tp.width + 8.0,
          child: Transform.translate(
            offset: Offset(0, offsetY),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final glyph in orderedReel)
                  SizedBox(
                    height: cellHeight,
                    child: Center(
                      child: Text(
                        glyph,
                        style: style,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
