import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Direction from which [BlurText] animates into focus.
enum BlurTextDirection { top, bottom }

/// Staggered blur-to-sharp word/character reveal inspired by React Bits Blur Text.
class BlurText extends StatefulWidget {
  const BlurText(
    this.text, {
    super.key,
    this.style,
    this.animateByWords = true,
    this.direction = BlurTextDirection.top,
    this.staggerDelay = const Duration(milliseconds: 90),
    this.stepDuration = const Duration(milliseconds: 560),
    this.maxBlurSigma = 10.0,
    this.alignment = WrapAlignment.center,
  });

  final String text;
  final TextStyle? style;
  final bool animateByWords;
  final BlurTextDirection direction;
  final Duration staggerDelay;
  final Duration stepDuration;
  final double maxBlurSigma;
  final WrapAlignment alignment;

  @override
  State<BlurText> createState() => _BlurTextState();
}

class _BlurTextState extends State<BlurText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<String> _tokens;

  @override
  void initState() {
    super.initState();
    _tokens = _tokenize(widget.text, widget.animateByWords);
    _controller = AnimationController(
      vsync: this,
      duration: _totalDuration(),
    )..forward();
  }

  List<String> _tokenize(String text, bool byWords) {
    if (text.isEmpty) return const [];
    if (byWords) {
      final words = text.split(' ');
      return [
        for (int i = 0; i < words.length; i++)
          i == words.length - 1 ? words[i] : '${words[i]} ',
      ];
    }
    return text.characters.toList();
  }

  Duration _totalDuration() {
    if (_tokens.length <= 1) return widget.stepDuration;
    return widget.stepDuration + widget.staggerDelay * (_tokens.length - 1);
  }

  @override
  void didUpdateWidget(BlurText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.animateByWords != widget.animateByWords ||
        oldWidget.direction != widget.direction ||
        oldWidget.staggerDelay != widget.staggerDelay ||
        oldWidget.stepDuration != widget.stepDuration) {
      _tokens = _tokenize(widget.text, widget.animateByWords);
      _controller.duration = _totalDuration();
      _controller
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion || _tokens.isEmpty) {
      return Text(widget.text, style: widget.style);
    }

    final totalUs = _totalDuration().inMicroseconds.toDouble();
    final stepUs = widget.stepDuration.inMicroseconds.toDouble();
    final delayUs = widget.staggerDelay.inMicroseconds.toDouble();
    final ySign = widget.direction == BlurTextDirection.top ? -1.0 : 1.0;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Wrap(
          alignment: widget.alignment,
          children: [
            for (int i = 0; i < _tokens.length; i++)
              _buildToken(i, totalUs, stepUs, delayUs, ySign),
          ],
        );
      },
    );
  }

  Widget _buildToken(
    int index,
    double totalUs,
    double stepUs,
    double delayUs,
    double ySign,
  ) {
    final start = (index * delayUs) / totalUs;
    final end = ((index * delayUs) + stepUs) / totalUs;
    final raw = ((_controller.value - start) / (end - start)).clamp(0.0, 1.0);
    final eased = Curves.easeOutCubic.transform(raw);
    final sigma = widget.maxBlurSigma * (1.0 - eased);
    final dy = 22.0 * ySign * (1.0 - eased);

    Widget textWidget = Text(_tokens[index], style: widget.style);
    if (sigma > 0.15) {
      textWidget = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: textWidget,
      );
    }

    return Opacity(
      opacity: eased.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, dy),
        child: textWidget,
      ),
    );
  }
}
