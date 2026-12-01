import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Ordering for per-character vertical slide stagger in [RotatingText].
enum RotatingTextStaggerFrom { first, last, center }

/// Cycles through a list of words or phrases with staggered per-character
/// vertical slide transitions and smooth width resizing, inspired by React Bits
/// Rotating Text.
class RotatingText extends StatefulWidget {
  const RotatingText({
    super.key,
    required this.texts,
    this.style,
    this.rotationInterval = const Duration(milliseconds: 2200),
    this.transitionDuration = const Duration(milliseconds: 480),
    this.staggerDuration = const Duration(milliseconds: 28),
    this.staggerFrom = RotatingTextStaggerFrom.first,
    this.autoPlay = true,
    this.loop = true,
    this.showBadge = true,
    this.badgeColor,
    this.badgePadding = const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    this.badgeBorderRadius = const BorderRadius.all(Radius.circular(10)),
    this.onChanged,
  });

  final List<String> texts;
  final TextStyle? style;
  final Duration rotationInterval;
  final Duration transitionDuration;
  final Duration staggerDuration;
  final RotatingTextStaggerFrom staggerFrom;
  final bool autoPlay;
  final bool loop;

  /// When `true`, renders the text inside a dynamically-sized colored pill badge.
  final bool showBadge;
  final Color? badgeColor;
  final EdgeInsetsGeometry badgePadding;
  final BorderRadius badgeBorderRadius;
  final ValueChanged<int>? onChanged;

  @override
  State<RotatingText> createState() => _RotatingTextState();
}

class _RotatingTextState extends State<RotatingText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Timer? _timer;
  int _currentIndex = 0;
  int? _previousIndex;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _computeTotalDuration(_currentText),
      value: 1.0,
    );
    _startTimer();
  }

  String get _currentText =>
      widget.texts.isEmpty ? '' : widget.texts[_currentIndex % widget.texts.length];

  String? get _previousText => _previousIndex == null || widget.texts.isEmpty
      ? null
      : widget.texts[_previousIndex! % widget.texts.length];

  Duration _computeTotalDuration(String text) {
    final len = text.characters.length;
    if (len <= 1) return widget.transitionDuration;
    return widget.transitionDuration + widget.staggerDuration * (len - 1);
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = null;
    if (!widget.autoPlay || widget.texts.length <= 1) return;

    _timer = Timer.periodic(widget.rotationInterval, (_) {
      if (!mounted) return;
      _advance();
    });
  }

  void _advance() {
    if (widget.texts.length <= 1) return;
    final next = _currentIndex + 1;
    if (next >= widget.texts.length && !widget.loop) {
      _timer?.cancel();
      return;
    }
    final wrappedNext = next % widget.texts.length;
    final prevLen = _currentText.characters.length;
    final nextLen = widget.texts[wrappedNext].characters.length;
    final maxLen = prevLen > nextLen ? prevLen : nextLen;
    final total = maxLen <= 1
        ? widget.transitionDuration
        : widget.transitionDuration + widget.staggerDuration * (maxLen - 1);

    setState(() {
      _previousIndex = _currentIndex;
      _currentIndex = wrappedNext;
    });

    _controller.duration = total;
    _controller
      ..reset()
      ..forward();
    widget.onChanged?.call(_currentIndex);
  }

  @override
  void didUpdateWidget(RotatingText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.texts != widget.texts) {
      if (_currentIndex >= widget.texts.length) {
        _currentIndex = 0;
      }
      _previousIndex = null;
      _controller.value = 1.0;
    }
    if (oldWidget.autoPlay != widget.autoPlay ||
        oldWidget.rotationInterval != widget.rotationInterval ||
        oldWidget.loop != widget.loop ||
        oldWidget.texts.length != widget.texts.length) {
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  int _staggerIndex(int index, int count) {
    switch (widget.staggerFrom) {
      case RotatingTextStaggerFrom.first:
        return index;
      case RotatingTextStaggerFrom.last:
        return (count - 1 - index).clamp(0, count);
      case RotatingTextStaggerFrom.center:
        final center = (count - 1) * 0.5;
        return (index - center).abs().round();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.texts.isEmpty) return const SizedBox.shrink();

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final effectiveBadgeColor = widget.badgeColor ?? theme.primary;
    final effectiveStyle = widget.style ??
        TextStyle(
          color: widget.showBadge ? theme.primaryForeground : theme.foreground,
          fontSize: 28,
          fontWeight: FontWeight.w800,
          height: 1.15,
        );

    Widget content;
    if (reduceMotion) {
      content = Text(_currentText, style: effectiveStyle);
    } else {
      final incomingChars = _currentText.characters.toList();
      final outgoingChars = _previousText?.characters.toList();
      final totalUs = (_controller.duration ?? widget.transitionDuration)
          .inMicroseconds
          .toDouble()
          .clamp(1.0, double.infinity);
      final itemUs = widget.transitionDuration.inMicroseconds.toDouble();
      final stepUs = widget.staggerDuration.inMicroseconds.toDouble();
      final lineHeight = (effectiveStyle.fontSize ?? 28.0) *
          (effectiveStyle.height ?? 1.2);

      content = ClipRect(
        child: AnimatedSize(
          duration: const Duration(milliseconds: 340),
          curve: Curves.easeOutBack,
          alignment: Alignment.centerLeft,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final showOutgoing =
                  outgoingChars != null && _controller.value < 1.0;

              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  // Outgoing characters slide upward and fade out.
                  if (showOutgoing)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (int i = 0; i < outgoingChars.length; i++)
                          _buildChar(
                            char: outgoingChars[i],
                            style: effectiveStyle,
                            progress: _charProgress(
                              _staggerIndex(i, outgoingChars.length),
                              totalUs,
                              itemUs,
                              stepUs,
                            ),
                            isIncoming: false,
                            lineHeight: lineHeight,
                          ),
                      ],
                    ),
                  // Incoming characters slide up from below into place.
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < incomingChars.length; i++)
                        _buildChar(
                          char: incomingChars[i],
                          style: effectiveStyle,
                          progress: _charProgress(
                            _staggerIndex(i, incomingChars.length),
                            totalUs,
                            itemUs,
                            stepUs,
                          ),
                          isIncoming: true,
                          lineHeight: lineHeight,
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

    if (widget.showBadge) {
      content = DecoratedBox(
        decoration: BoxDecoration(
          color: effectiveBadgeColor,
          borderRadius: widget.badgeBorderRadius,
        ),
        child: Padding(
          padding: widget.badgePadding,
          child: content,
        ),
      );
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          _advance();
          _startTimer();
        },
        child: content,
      ),
    );
  }

  double _charProgress(
    int orderIndex,
    double totalUs,
    double itemUs,
    double stepUs,
  ) {
    final start = (orderIndex * stepUs) / totalUs;
    final end = ((orderIndex * stepUs) + itemUs) / totalUs;
    if (end <= start) return 1.0;
    return ((_controller.value - start) / (end - start)).clamp(0.0, 1.0);
  }

  Widget _buildChar({
    required String char,
    required TextStyle style,
    required double progress,
    required bool isIncoming,
    required double lineHeight,
  }) {
    final eased = isIncoming
        ? Curves.easeOutBack.transform(progress)
        : Curves.easeInCubic.transform(progress);

    final dy = isIncoming
        ? lineHeight * 1.15 * (1.0 - eased)
        : -lineHeight * 1.15 * eased;
    final opacity = isIncoming
        ? progress.clamp(0.0, 1.0)
        : (1.0 - progress).clamp(0.0, 1.0);

    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(0, dy),
        child: Text(char, style: style),
      ),
    );
  }
}
