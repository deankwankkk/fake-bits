import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Displays a sentence where one word is sharply focused while the remaining
/// words are blurred, framed by a glowing 4-corner bracket that glides smoothly
/// between words. Inspired by React Bits True Focus.
class TrueFocus extends StatefulWidget {
  const TrueFocus(
    this.sentence, {
    super.key,
    this.style,
    this.manualMode = false,
    this.blurAmount = 5.0,
    this.borderColor,
    this.glowColor,
    this.animationDuration = const Duration(milliseconds: 450),
    this.pauseBetweenAnimations = const Duration(milliseconds: 1400),
    this.wordSpacing = 16.0,
    this.runSpacing = 12.0,
    this.bracketSize = 14.0,
    this.bracketStrokeWidth = 2.6,
    this.bracketPadding = const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    this.alignment = WrapAlignment.center,
  });

  final String sentence;
  final TextStyle? style;

  /// When `true`, hovering or tapping a word focuses it; when `false`,
  /// focus cycles automatically through every word.
  final bool manualMode;

  /// Maximum blur sigma applied to unfocused words.
  final double blurAmount;

  /// Color of the 4-corner focus bracket. Defaults to `BitsTheme.of(context).primary`.
  final Color? borderColor;

  /// Soft glow color behind the bracket. Defaults to [borderColor] with 60% alpha.
  final Color? glowColor;

  /// Duration of the bracket slide & blur transition.
  final Duration animationDuration;

  /// Hold duration before auto-cycling to the next word.
  final Duration pauseBetweenAnimations;

  final double wordSpacing;
  final double runSpacing;
  final double bracketSize;
  final double bracketStrokeWidth;
  final EdgeInsets bracketPadding;
  final WrapAlignment alignment;

  @override
  State<TrueFocus> createState() => _TrueFocusState();
}

class _TrueFocusState extends State<TrueFocus>
    with SingleTickerProviderStateMixin {
  final GlobalKey _stackKey = GlobalKey();
  late List<String> _words;
  late List<GlobalKey> _wordKeys;
  late AnimationController _rectController;

  Rect? _fromRect;
  Rect? _toRect;
  int _activeIndex = 0;
  Timer? _autoTimer;

  @override
  void initState() {
    super.initState();
    _words = _splitWords(widget.sentence);
    _wordKeys = List.generate(_words.length, (_) => GlobalKey());
    _rectController = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
      value: 1.0,
    );
    _scheduleMeasure(animate: false);
    _restartAutoCycle();
  }

  List<String> _splitWords(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const [];
    return trimmed.split(RegExp(r'\s+'));
  }

  @override
  void didUpdateWidget(TrueFocus oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sentence != widget.sentence) {
      _words = _splitWords(widget.sentence);
      _wordKeys = List.generate(_words.length, (_) => GlobalKey());
      _activeIndex = 0;
      _fromRect = null;
      _toRect = null;
      _scheduleMeasure(animate: false);
    }
    if (oldWidget.animationDuration != widget.animationDuration) {
      _rectController.duration = widget.animationDuration;
    }
    if (oldWidget.manualMode != widget.manualMode ||
        oldWidget.pauseBetweenAnimations != widget.pauseBetweenAnimations ||
        oldWidget.animationDuration != widget.animationDuration ||
        oldWidget.sentence != widget.sentence) {
      _restartAutoCycle();
    }
  }

  void _restartAutoCycle() {
    _autoTimer?.cancel();
    _autoTimer = null;
    if (widget.manualMode || _words.length <= 1) return;

    final interval = widget.animationDuration + widget.pauseBetweenAnimations;
    _autoTimer = Timer.periodic(interval, (_) {
      if (!mounted || _words.isEmpty) return;
      _focusWord((_activeIndex + 1) % _words.length);
    });
  }

  void _focusWord(int index) {
    if (index < 0 || index >= _words.length) return;
    if (index == _activeIndex && _toRect != null) return;
    setState(() {
      _activeIndex = index;
    });
    _scheduleMeasure(animate: true);
  }

  void _scheduleMeasure({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final measured = _measureWordRect(_activeIndex);
      if (measured == null) return;

      final current = _currentInterpolatedRect ?? measured;
      if (!animate || _toRect == null) {
        setState(() {
          _fromRect = measured;
          _toRect = measured;
          _rectController.value = 1.0;
        });
      } else {
        setState(() {
          _fromRect = current;
          _toRect = measured;
        });
        _rectController
          ..reset()
          ..forward();
      }
    });
  }

  Rect? _measureWordRect(int index) {
    if (index < 0 || index >= _wordKeys.length) return null;
    final stackBox =
        _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final wordBox =
        _wordKeys[index].currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null || wordBox == null || !stackBox.hasSize || !wordBox.hasSize) {
      return null;
    }
    final topLeft = wordBox.localToGlobal(Offset.zero, ancestor: stackBox);
    return Rect.fromLTWH(
      topLeft.dx - widget.bracketPadding.left,
      topLeft.dy - widget.bracketPadding.top,
      wordBox.size.width + widget.bracketPadding.horizontal,
      wordBox.size.height + widget.bracketPadding.vertical,
    );
  }

  Rect? get _currentInterpolatedRect {
    if (_fromRect == null || _toRect == null) return _toRect;
    final t = Curves.easeOutCubic.transform(_rectController.value);
    return Rect.lerp(_fromRect, _toRect, t);
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _rectController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final theme = BitsTheme.of(context);
    final effectiveStyle = widget.style ??
        TextStyle(
          color: theme.foreground,
          fontSize: 38,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        );

    if (_words.isEmpty) {
      return const SizedBox.shrink();
    }

    if (reduceMotion) {
      return Text(
        widget.sentence,
        style: effectiveStyle,
        textAlign: TextAlign.center,
      );
    }

    final effectiveBorder = widget.borderColor ?? theme.primary;
    final effectiveGlow =
        widget.glowColor ?? effectiveBorder.withValues(alpha: 0.65);

    return LayoutBuilder(
      builder: (context, _) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _rectController.isAnimating) return;
          final measured = _measureWordRect(_activeIndex);
          if (measured != null &&
              (_toRect == null ||
                  (measured.topLeft - _toRect!.topLeft).distance > 1.0 ||
                  (measured.size.width - _toRect!.size.width).abs() > 1.0)) {
            setState(() {
              _fromRect = measured;
              _toRect = measured;
              _rectController.value = 1.0;
            });
          }
        });

        return Stack(
          key: _stackKey,
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: widget.bracketPadding,
              child: Wrap(
                alignment: widget.alignment,
                spacing: widget.wordSpacing,
                runSpacing: widget.runSpacing,
                children: [
                  for (int i = 0; i < _words.length; i++)
                    _buildWord(i, effectiveStyle),
                ],
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _rectController,
                  builder: (context, _) {
                    final rect = _currentInterpolatedRect;
                    if (rect == null) return const SizedBox.shrink();
                    return CustomPaint(
                      painter: _FocusBracketPainter(
                        rect: rect,
                        color: effectiveBorder,
                        glowColor: effectiveGlow,
                        bracketSize: widget.bracketSize,
                        strokeWidth: widget.bracketStrokeWidth,
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildWord(int index, TextStyle effectiveStyle) {
    final isFocused = index == _activeIndex;
    final targetSigma = isFocused ? 0.0 : widget.blurAmount;

    return MouseRegion(
      cursor: widget.manualMode
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) {
        if (widget.manualMode) {
          _focusWord(index);
        }
      },
      child: GestureDetector(
        onTap: () => _focusWord(index),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: targetSigma),
          duration: widget.animationDuration,
          curve: Curves.easeOutCubic,
          builder: (context, sigma, child) {
            Widget result = child!;
            if (sigma > 0.12) {
              result = ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                child: result,
              );
            }
            return AnimatedOpacity(
              duration: widget.animationDuration,
              opacity: isFocused ? 1.0 : 0.72,
              child: result,
            );
          },
          child: Text(
            _words[index],
            key: _wordKeys[index],
            style: effectiveStyle,
          ),
        ),
      ),
    );
  }
}

class _FocusBracketPainter extends CustomPainter {
  _FocusBracketPainter({
    required this.rect,
    required this.color,
    required this.glowColor,
    required this.bracketSize,
    required this.strokeWidth,
  });

  final Rect rect;
  final Color color;
  final Color glowColor;
  final double bracketSize;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final cornerLen = bracketSize
        .clamp(4.0, rect.width * 0.4)
        .clamp(4.0, rect.height * 0.45);
    final path = _buildBracketPath(rect, cornerLen);

    final glowPaint = Paint()
      ..color = glowColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7.0);

    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, linePaint);
  }

  Path _buildBracketPath(Rect r, double len) {
    final path = Path();
    // Top-left
    path.moveTo(r.left, r.top + len);
    path.lineTo(r.left, r.top);
    path.lineTo(r.left + len, r.top);
    // Top-right
    path.moveTo(r.right - len, r.top);
    path.lineTo(r.right, r.top);
    path.lineTo(r.right, r.top + len);
    // Bottom-right
    path.moveTo(r.right, r.bottom - len);
    path.lineTo(r.right, r.bottom);
    path.lineTo(r.right - len, r.bottom);
    // Bottom-left
    path.moveTo(r.left + len, r.bottom);
    path.lineTo(r.left, r.bottom);
    path.lineTo(r.left, r.bottom - len);
    return path;
  }

  @override
  bool shouldRepaint(_FocusBracketPainter oldDelegate) {
    return oldDelegate.rect != rect ||
        oldDelegate.color != color ||
        oldDelegate.glowColor != glowColor ||
        oldDelegate.bracketSize != bracketSize ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
