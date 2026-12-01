import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/bits_theme.dart';

/// Legacy segmentation mode for [SplitText] (kept for backward compatibility).
enum SplitMode { characters, words }

/// Entrance motion style for each animated unit in [SplitText].
enum SplitTextEffect { rise, fade, blur, flip, pop, skew }

/// How [SplitText] splits its input string into animated units.
enum SplitTextMode { chars, words, lines }

/// Order in which staggered units begin animating in [SplitText].
enum SplitStaggerFrom { start, center, end, random }

/// Staggered character-, word-, or line-based kinetic entrance animation,
/// inspired by React Bits Split Text.
class SplitText extends StatefulWidget {
  const SplitText(
    this.text, {
    super.key,
    this.style,
    this.splitMode = SplitMode.characters,
    this.splitType,
    this.effect = SplitTextEffect.rise,
    this.staggerFrom = SplitStaggerFrom.start,
    this.staggerDelay = const Duration(milliseconds: 36),
    this.itemDuration = const Duration(milliseconds: 520),
    this.slideOffset = const Offset(0, 26),
    this.curve = Curves.easeOutBack,
    this.alignment = WrapAlignment.center,
    this.hoverLift = false,
    this.mask = false,
    this.loop = false,
    this.loopDelay = const Duration(milliseconds: 1500),
    this.accentColor,
  });

  final String text;
  final TextStyle? style;

  /// Legacy split mode. Prefer [splitType] for new code.
  final SplitMode splitMode;

  /// Granularity of splitting: [SplitTextMode.chars], [SplitTextMode.words],
  /// or [SplitTextMode.lines]. When omitted, falls back to [splitMode].
  final SplitTextMode? splitType;

  /// Entrance animation style for each unit.
  final SplitTextEffect effect;

  /// Stagger origin across units.
  final SplitStaggerFrom staggerFrom;

  /// Delay between consecutive unit entrances.
  final Duration staggerDelay;

  /// Duration of each individual unit's entrance animation.
  final Duration itemDuration;

  /// Starting translation offset used by `rise`, `blur`, and `skew` effects.
  final Offset slideOffset;

  /// Easing curve applied to each unit's entrance progress.
  final Curve curve;

  /// Horizontal alignment of wrapped units.
  final WrapAlignment alignment;

  /// When true, hovering an individual unit smoothly lifts it upward with a
  /// springy hover feel.
  final bool hoverLift;

  /// When true, clips each unit tightly to its bounding box during entrance
  /// so glyphs emerge cleanly from behind an invisible mask line.
  final bool mask;

  /// When true, replays the entrance automatically after [loopDelay].
  final bool loop;

  /// Pause between completed entrance and the next loop replay.
  final Duration loopDelay;

  /// Optional accent color used to tint entering glyphs and hovered lift units.
  final Color? accentColor;

  SplitTextMode get effectiveSplitType {
    if (splitType != null) return splitType!;
    return splitMode == SplitMode.words
        ? SplitTextMode.words
        : SplitTextMode.chars;
  }

  @override
  State<SplitText> createState() => _SplitTextState();
}

class _SplitTextState extends State<SplitText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<String> _tokens;
  late List<double> _staggerOrder;
  double _maxOrder = 0.0;
  Timer? _loopTimer;
  int _replayGeneration = 0;

  @override
  void initState() {
    super.initState();
    _rebuildTokensAndStagger();
    _controller = AnimationController(
      vsync: this,
      duration: _totalDuration(),
    )..addStatusListener(_handleStatus);
    _controller.forward();
  }

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && widget.loop) {
      _scheduleLoopReplay();
    }
  }

  void _scheduleLoopReplay() {
    _loopTimer?.cancel();
    _loopTimer = Timer(widget.loopDelay, () {
      if (!mounted || !widget.loop) return;
      if (widget.staggerFrom == SplitStaggerFrom.random) {
        _replayGeneration++;
        _computeStaggerOrder();
      }
      _controller
        ..reset()
        ..forward();
    });
  }

  void _rebuildTokensAndStagger() {
    _tokens = _tokenize(widget.text, widget.effectiveSplitType);
    _computeStaggerOrder();
  }

  List<String> _tokenize(String text, SplitTextMode mode) {
    if (text.isEmpty) return const [];
    switch (mode) {
      case SplitTextMode.lines:
        if (text.contains('\n')) {
          return text.split('\n');
        }
        return [text];
      case SplitTextMode.words:
        final lines = text.split('\n');
        final result = <String>[];
        for (int li = 0; li < lines.length; li++) {
          final words = lines[li].split(' ');
          for (int i = 0; i < words.length; i++) {
            final isLastWordInLine = i == words.length - 1;
            result.add(isLastWordInLine ? words[i] : '${words[i]} ');
          }
          if (li < lines.length - 1) {
            result.add('\n');
          }
        }
        return result;
      case SplitTextMode.chars:
        return text.characters.toList();
    }
  }

  void _computeStaggerOrder() {
    final count = _tokens.length;
    if (count == 0) {
      _staggerOrder = const [];
      _maxOrder = 0.0;
      return;
    }

    switch (widget.staggerFrom) {
      case SplitStaggerFrom.start:
        _staggerOrder = List<double>.generate(count, (i) => i.toDouble());
      case SplitStaggerFrom.end:
        _staggerOrder =
            List<double>.generate(count, (i) => (count - 1 - i).toDouble());
      case SplitStaggerFrom.center:
        final mid = (count - 1) / 2.0;
        _staggerOrder = List<double>.generate(count, (i) => (i - mid).abs());
      case SplitStaggerFrom.random:
        final indices = List<int>.generate(count, (i) => i);
        final rng = math.Random(
          widget.text.hashCode ^ (count * 31) ^ (_replayGeneration * 7919),
        );
        for (int i = indices.length - 1; i > 0; i--) {
          final j = rng.nextInt(i + 1);
          final tmp = indices[i];
          indices[i] = indices[j];
          indices[j] = tmp;
        }
        _staggerOrder = List<double>.filled(count, 0.0);
        for (int rank = 0; rank < count; rank++) {
          _staggerOrder[indices[rank]] = rank.toDouble();
        }
    }

    _maxOrder = 0.0;
    for (final v in _staggerOrder) {
      if (v > _maxOrder) _maxOrder = v;
    }
  }

  Duration _totalDuration() {
    if (_tokens.length <= 1) return widget.itemDuration;
    final extraMicros =
        (widget.staggerDelay.inMicroseconds * _maxOrder).round();
    final totalMicros =
        math.max(1000, widget.itemDuration.inMicroseconds + extraMicros);
    return Duration(microseconds: totalMicros);
  }

  @override
  void didUpdateWidget(SplitText oldWidget) {
    super.didUpdateWidget(oldWidget);

    final structureChanged = oldWidget.text != widget.text ||
        oldWidget.effectiveSplitType != widget.effectiveSplitType ||
        oldWidget.staggerFrom != widget.staggerFrom ||
        oldWidget.staggerDelay != widget.staggerDelay ||
        oldWidget.itemDuration != widget.itemDuration;

    final visualReplayChanged = oldWidget.effect != widget.effect ||
        oldWidget.mask != widget.mask ||
        oldWidget.curve != widget.curve ||
        oldWidget.slideOffset != widget.slideOffset;

    if (structureChanged || visualReplayChanged) {
      _loopTimer?.cancel();
      if (structureChanged) {
        _rebuildTokensAndStagger();
        _controller.duration = _totalDuration();
      }
      _controller
        ..reset()
        ..forward();
    } else if (oldWidget.loop != widget.loop ||
        oldWidget.loopDelay != widget.loopDelay) {
      _loopTimer?.cancel();
      if (widget.loop && _controller.status == AnimationStatus.completed) {
        _scheduleLoopReplay();
      }
    }
  }

  @override
  void dispose() {
    _loopTimer?.cancel();
    _controller.removeStatusListener(_handleStatus);
    _controller.dispose();
    super.dispose();
  }

  CrossAxisAlignment _crossAxisFor(WrapAlignment align) {
    switch (align) {
      case WrapAlignment.start:
        return CrossAxisAlignment.start;
      case WrapAlignment.end:
        return CrossAxisAlignment.end;
      default:
        return CrossAxisAlignment.center;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BitsTheme.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final baseStyle = widget.style == null
        ? TextStyle(color: theme.foreground)
        : widget.style!.copyWith(
            color: widget.style!.color ?? theme.foreground,
          );

    if (reduceMotion || _tokens.isEmpty) {
      return Text(widget.text, style: baseStyle);
    }

    final totalUs = _totalDuration().inMicroseconds.toDouble();
    final itemUs =
        math.max(1.0, widget.itemDuration.inMicroseconds.toDouble());
    final stepUs = widget.staggerDelay.inMicroseconds.toDouble();
    final mode = widget.effectiveSplitType;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        if (mode == SplitTextMode.lines) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: _crossAxisFor(widget.alignment),
            children: [
              for (int i = 0; i < _tokens.length; i++)
                _buildAnimatedUnit(
                  i,
                  _tokens[i],
                  baseStyle,
                  theme,
                  totalUs,
                  itemUs,
                  stepUs,
                ),
            ],
          );
        }

        if (mode == SplitTextMode.chars) {
          return _buildCharLines(baseStyle, theme, totalUs, itemUs, stepUs);
        }

        // Words mode (preserving explicit line breaks if present)
        if (_tokens.contains('\n')) {
          final rows = <List<int>>[[]];
          for (int i = 0; i < _tokens.length; i++) {
            if (_tokens[i] == '\n') {
              rows.add([]);
            } else {
              rows.last.add(i);
            }
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: _crossAxisFor(widget.alignment),
            children: [
              for (final row in rows)
                Wrap(
                  alignment: widget.alignment,
                  children: [
                    for (final idx in row)
                      _buildAnimatedUnit(
                        idx,
                        _tokens[idx],
                        baseStyle,
                        theme,
                        totalUs,
                        itemUs,
                        stepUs,
                      ),
                  ],
                ),
            ],
          );
        }

        return Wrap(
          alignment: widget.alignment,
          children: [
            for (int i = 0; i < _tokens.length; i++)
              _buildAnimatedUnit(
                i,
                _tokens[i],
                baseStyle,
                theme,
                totalUs,
                itemUs,
                stepUs,
              ),
          ],
        );
      },
    );
  }

  /// Groups characters by word so wrapped lines break cleanly between words
  /// while every character keeps its individual staggered animation.
  Widget _buildCharLines(
    TextStyle baseStyle,
    BitsThemeData theme,
    double totalUs,
    double itemUs,
    double stepUs,
  ) {
    final lineGroups = <List<List<int>>>[[]];
    List<int> currentWord = [];

    void flushWord() {
      if (currentWord.isNotEmpty) {
        lineGroups.last.add(currentWord);
        currentWord = [];
      }
    }

    for (int i = 0; i < _tokens.length; i++) {
      final ch = _tokens[i];
      if (ch == '\n') {
        flushWord();
        lineGroups.add([]);
      } else if (ch == ' ') {
        flushWord();
        lineGroups.last.add([i]);
      } else {
        currentWord.add(i);
      }
    }
    flushWord();

    Widget buildLine(List<List<int>> wordGroups) {
      return Wrap(
        alignment: widget.alignment,
        children: [
          for (final group in wordGroups)
            if (group.length == 1)
              _buildAnimatedUnit(
                group.first,
                _tokens[group.first],
                baseStyle,
                theme,
                totalUs,
                itemUs,
                stepUs,
              )
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final idx in group)
                    _buildAnimatedUnit(
                      idx,
                      _tokens[idx],
                      baseStyle,
                      theme,
                      totalUs,
                      itemUs,
                      stepUs,
                    ),
                ],
              ),
        ],
      );
    }

    if (lineGroups.length == 1) {
      return buildLine(lineGroups.first);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: _crossAxisFor(widget.alignment),
      children: [
        for (final line in lineGroups) buildLine(line),
      ],
    );
  }

  Widget _buildAnimatedUnit(
    int index,
    String token,
    TextStyle baseStyle,
    BitsThemeData theme,
    double totalUs,
    double itemUs,
    double stepUs,
  ) {
    final order = _staggerOrder[index];
    final start = (order * stepUs) / totalUs;
    final end = ((order * stepUs) + itemUs) / totalUs;
    final span = math.max(0.0001, end - start);
    final raw = ((_controller.value - start) / span).clamp(0.0, 1.0);
    final curved = widget.curve.transform(raw);
    final opacity = raw.clamp(0.0, 1.0);

    final baseColor = baseStyle.color ?? theme.foreground;
    final animatedColor = widget.accentColor != null
        ? Color.lerp(
            widget.accentColor,
            baseColor,
            Curves.easeOut.transform(raw),
          )
        : baseColor;
    final unitStyle = baseStyle.copyWith(color: animatedColor);

    Widget glyph = Text(token, style: unitStyle);

    if (widget.hoverLift && token.trim().isNotEmpty) {
      glyph = _HoverLiftGlyph(
        key: ValueKey<String>('hl_${index}_$token'),
        text: token,
        style: unitStyle,
        hoverColor: widget.accentColor ?? theme.primary,
      );
    }

    Widget animated = _applyEffect(glyph, raw, curved, opacity);

    if (widget.mask) {
      animated = ClipRect(child: animated);
    }

    return animated;
  }

  Widget _applyEffect(
    Widget child,
    double raw,
    double curved,
    double opacity,
  ) {
    final inv = 1.0 - curved;
    switch (widget.effect) {
      case SplitTextEffect.rise:
        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(
              widget.slideOffset.dx * inv,
              widget.slideOffset.dy * inv,
            ),
            child: child,
          ),
        );

      case SplitTextEffect.fade:
        final scale = 0.96 + 0.04 * curved.clamp(0.0, 1.15);
        return Opacity(
          opacity: Curves.easeOut.transform(raw),
          child: Transform.scale(scale: scale, child: child),
        );

      case SplitTextEffect.blur:
        final sigma = ((1.0 - raw) * 10.0).clamp(0.0, 12.0);
        Widget content = Transform.translate(
          offset: Offset(
            widget.slideOffset.dx * 0.35 * inv,
            widget.slideOffset.dy * 0.35 * inv,
          ),
          child: child,
        );
        if (sigma > 0.08) {
          content = ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: content,
          );
        }
        return Opacity(opacity: opacity, child: content);

      case SplitTextEffect.flip:
        final angle = inv * (-math.pi * 0.55);
        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.0022)
          ..rotateX(angle);
        return Opacity(
          opacity: opacity,
          child: Transform(
            alignment: Alignment.bottomCenter,
            transform: matrix,
            child: child,
          ),
        );

      case SplitTextEffect.pop:
        final scale = (0.25 + 0.75 * curved).clamp(0.05, 1.4);
        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(0, 10.0 * inv),
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.center,
              child: child,
            ),
          ),
        );

      case SplitTextEffect.skew:
        final skew = inv * 0.42;
        final matrix = Matrix4.identity()..setEntry(0, 1, skew);
        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(
              (widget.slideOffset.dx + 14.0) * inv,
              widget.slideOffset.dy * inv,
            ),
            child: Transform(
              alignment: Alignment.bottomLeft,
              transform: matrix,
              child: child,
            ),
          ),
        );
    }
  }
}

class _HoverLiftGlyph extends StatefulWidget {
  const _HoverLiftGlyph({
    super.key,
    required this.text,
    required this.style,
    required this.hoverColor,
  });

  final String text;
  final TextStyle style;
  final Color hoverColor;

  @override
  State<_HoverLiftGlyph> createState() => _HoverLiftGlyphState();
}

class _HoverLiftGlyphState extends State<_HoverLiftGlyph> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final targetColor = _hovered ? widget.hoverColor : widget.style.color;
    return MouseRegion(
      cursor: SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        transformAlignment: Alignment.bottomCenter,
        transform: Matrix4.identity()
          ..multiply(
            Matrix4.translationValues(0.0, _hovered ? -8.0 : 0.0, 0.0),
          )
          ..multiply(
            Matrix4.diagonal3Values(
              _hovered ? 1.12 : 1.0,
              _hovered ? 1.12 : 1.0,
              1.0,
            ),
          ),
        child: Text(
          widget.text,
          style: widget.style.copyWith(color: targetColor),
        ),
      ),
    );
  }
}
