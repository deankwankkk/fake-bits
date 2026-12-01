import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Trigger mode for [DecryptedText].
enum DecryptTrigger { onHover, onMount }

/// Sequential reveal ordering for [DecryptedText].
enum RevealDirection { start, end, center }

/// Cipher scramble-to-reveal text animation inspired by React Bits Decrypted Text.
class DecryptedText extends StatefulWidget {
  const DecryptedText(
    this.text, {
    super.key,
    this.style,
    this.encryptedStyle,
    this.characters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!@#\$%^&*',
    this.speed = const Duration(milliseconds: 42),
    this.maxIterations = 12,
    this.sequential = true,
    this.revealDirection = RevealDirection.start,
    this.trigger = DecryptTrigger.onHover,
  });

  final String text;
  final TextStyle? style;
  final TextStyle? encryptedStyle;
  final String characters;
  final Duration speed;
  final int maxIterations;
  final bool sequential;
  final RevealDirection revealDirection;
  final DecryptTrigger trigger;

  @override
  State<DecryptedText> createState() => _DecryptedTextState();
}

class _DecryptedTextState extends State<DecryptedText> {
  final math.Random _rng = math.Random();
  Timer? _timer;
  final Set<int> _revealed = {};
  late List<String> _display;
  int _iteration = 0;
  bool _isScrambling = false;

  @override
  void initState() {
    super.initState();
    _display = widget.text.characters.toList();
    if (widget.trigger == DecryptTrigger.onMount) {
      _startScramble();
    }
  }

  @override
  void didUpdateWidget(DecryptedText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.trigger != widget.trigger ||
        oldWidget.sequential != widget.sequential ||
        oldWidget.revealDirection != widget.revealDirection) {
      _stopScramble();
      _display = widget.text.characters.toList();
      if (widget.trigger == DecryptTrigger.onMount) {
        _startScramble();
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _stopScramble() {
    _timer?.cancel();
    _timer = null;
    _isScrambling = false;
    _revealed.clear();
    _iteration = 0;
  }

  int _nextRevealIndex(int length) {
    switch (widget.revealDirection) {
      case RevealDirection.start:
        return _revealed.length;
      case RevealDirection.end:
        return length - 1 - _revealed.length;
      case RevealDirection.center:
        final middle = length ~/ 2;
        final offset = (_revealed.length + 1) ~/ 2;
        final candidate =
            _revealed.length.isEven ? middle + offset : middle - offset;
        if (candidate >= 0 && candidate < length && !_revealed.contains(candidate)) {
          return candidate;
        }
        for (int i = 0; i < length; i++) {
          if (!_revealed.contains(i)) return i;
        }
        return 0;
    }
  }

  String _randomChar() {
    if (widget.characters.isEmpty) return '*';
    return widget.characters[_rng.nextInt(widget.characters.length)];
  }

  void _startScramble() {
    final chars = widget.text.characters.toList();
    if (chars.isEmpty) return;

    _stopScramble();
    _isScrambling = true;

    _timer = Timer.periodic(widget.speed, (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (widget.sequential) {
        if (_revealed.length < chars.length) {
          final next = _nextRevealIndex(chars.length);
          _revealed.add(next);
          _display = [
            for (int i = 0; i < chars.length; i++)
              chars[i] == ' ' || _revealed.contains(i)
                  ? chars[i]
                  : _randomChar(),
          ];
        } else {
          _display = chars;
          _isScrambling = false;
          timer.cancel();
        }
      } else {
        _iteration++;
        if (_iteration >= widget.maxIterations) {
          _display = chars;
          _isScrambling = false;
          timer.cancel();
        } else {
          _display = [
            for (int i = 0; i < chars.length; i++)
              chars[i] == ' ' ? ' ' : _randomChar(),
          ];
        }
      }

      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = widget.style ??
        const TextStyle(
          color: Colors.white,
          fontSize: 28,
          fontWeight: FontWeight.w600,
        );
    final cipherStyle = widget.encryptedStyle ??
        baseStyle.copyWith(color: const Color(0xFF9F7AEA));

    final original = widget.text.characters.toList();

    return MouseRegion(
      cursor: widget.trigger == DecryptTrigger.onHover
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) {
        if (widget.trigger == DecryptTrigger.onHover) {
          _startScramble();
        }
      },
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          children: [
            for (int i = 0; i < _display.length; i++)
              TextSpan(
                text: _display[i],
                style: _isScrambling &&
                        i < original.length &&
                        !_revealed.contains(i) &&
                        original[i] != ' '
                    ? cipherStyle
                    : baseStyle,
              ),
          ],
        ),
      ),
    );
  }
}
