import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Multi-sentence typewriter animation with customizable typing & deleting
/// speeds, pause duration, optional per-sentence colors, and blinking cursor.
/// Inspired by React Bits Text Type.
class TextType extends StatefulWidget {
  const TextType({
    super.key,
    required this.texts,
    this.style,
    this.typingSpeed = const Duration(milliseconds: 65),
    this.deletingSpeed = const Duration(milliseconds: 35),
    this.pauseDuration = const Duration(milliseconds: 1600),
    this.initialDelay = Duration.zero,
    this.loop = true,
    this.showCursor = true,
    this.cursorCharacter = '|',
    this.cursorStyle,
    this.cursorBlinkDuration = const Duration(milliseconds: 520),
    this.textColors,
    this.textAlign = TextAlign.center,
    this.onSentenceComplete,
  });

  final List<String> texts;
  final TextStyle? style;
  final Duration typingSpeed;
  final Duration deletingSpeed;
  final Duration pauseDuration;
  final Duration initialDelay;
  final bool loop;
  final bool showCursor;
  final String cursorCharacter;
  final TextStyle? cursorStyle;
  final Duration cursorBlinkDuration;
  final List<Color>? textColors;
  final TextAlign textAlign;
  final void Function(String sentence, int index)? onSentenceComplete;

  @override
  State<TextType> createState() => _TextTypeState();
}

enum _TypePhase { typing, pausing, deleting, finished }

class _TextTypeState extends State<TextType>
    with SingleTickerProviderStateMixin {
  late final AnimationController _cursorController;
  Timer? _stepTimer;
  int _sentenceIndex = 0;
  int _charCount = 0;
  _TypePhase _phase = _TypePhase.typing;

  @override
  void initState() {
    super.initState();
    _cursorController = AnimationController(
      vsync: this,
      duration: widget.cursorBlinkDuration,
    )..repeat(reverse: true);
    _startFromBeginning();
  }

  @override
  void didUpdateWidget(TextType oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cursorBlinkDuration != widget.cursorBlinkDuration) {
      _cursorController.duration = widget.cursorBlinkDuration;
      if (_cursorController.isAnimating) {
        _cursorController.repeat(reverse: true);
      }
    }
    if (oldWidget.texts != widget.texts || oldWidget.loop != widget.loop) {
      _startFromBeginning();
    }
  }

  void _startFromBeginning() {
    _stepTimer?.cancel();
    _sentenceIndex = 0;
    _charCount = 0;
    _phase = _TypePhase.typing;
    if (widget.texts.isEmpty) return;

    if (widget.initialDelay > Duration.zero) {
      _stepTimer = Timer(widget.initialDelay, _scheduleNextStep);
    } else {
      _scheduleNextStep();
    }
  }

  List<String> get _currentChars {
    if (widget.texts.isEmpty) return const [];
    return widget.texts[_sentenceIndex % widget.texts.length].characters.toList();
  }

  void _scheduleNextStep() {
    if (!mounted || widget.texts.isEmpty || _phase == _TypePhase.finished) {
      return;
    }

    Duration delay;
    switch (_phase) {
      case _TypePhase.typing:
        delay = widget.typingSpeed;
      case _TypePhase.pausing:
        delay = widget.pauseDuration;
      case _TypePhase.deleting:
        delay = widget.deletingSpeed;
      case _TypePhase.finished:
        return;
    }

    _stepTimer = Timer(delay, _tick);
  }

  void _tick() {
    if (!mounted || widget.texts.isEmpty) return;
    final chars = _currentChars;

    switch (_phase) {
      case _TypePhase.typing:
        if (_charCount < chars.length) {
          setState(() => _charCount++);
          _scheduleNextStep();
        } else {
          final completedText = widget.texts[_sentenceIndex];
          widget.onSentenceComplete?.call(completedText, _sentenceIndex);
          final isLast = _sentenceIndex == widget.texts.length - 1;
          if (!widget.loop && isLast) {
            _phase = _TypePhase.finished;
            return;
          }
          _phase = _TypePhase.pausing;
          _scheduleNextStep();
        }
      case _TypePhase.pausing:
        _phase = _TypePhase.deleting;
        _scheduleNextStep();
      case _TypePhase.deleting:
        if (_charCount > 0) {
          setState(() => _charCount--);
          _scheduleNextStep();
        } else {
          setState(() {
            _sentenceIndex = (_sentenceIndex + 1) % widget.texts.length;
            _phase = _TypePhase.typing;
          });
          _scheduleNextStep();
        }
      case _TypePhase.finished:
        break;
    }
  }

  @override
  void dispose() {
    _stepTimer?.cancel();
    _cursorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.texts.isEmpty) return const SizedBox.shrink();

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final baseStyle = widget.style ??
        TextStyle(
          color: theme.foreground,
          fontSize: 32,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        );

    final colorOverride = widget.textColors != null && widget.textColors!.isNotEmpty
        ? widget.textColors![_sentenceIndex % widget.textColors!.length]
        : null;
    final effectiveStyle = colorOverride != null
        ? baseStyle.copyWith(color: colorOverride)
        : baseStyle;

    if (reduceMotion) {
      return Text(
        widget.texts.first,
        style: effectiveStyle,
        textAlign: widget.textAlign,
      );
    }

    final chars = _currentChars;
    final safeCount = _charCount.clamp(0, chars.length);
    final visibleText = chars.take(safeCount).join();
    final cursorBaseStyle = widget.cursorStyle ??
        effectiveStyle.copyWith(color: theme.primary);

    return AnimatedBuilder(
      animation: _cursorController,
      builder: (context, _) {
        final cursorAlpha = _cursorController.value < 0.5 ? 1.0 : 0.0;
        return RichText(
          textAlign: widget.textAlign,
          text: TextSpan(
            style: effectiveStyle,
            children: [
              TextSpan(text: visibleText),
              if (widget.showCursor)
                TextSpan(
                  text: widget.cursorCharacter,
                  style: cursorBaseStyle.copyWith(
                    color: (cursorBaseStyle.color ?? theme.primary)
                        .withValues(alpha: cursorAlpha),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
